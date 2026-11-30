package site.ycsb.db;

import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.time.format.DateTimeFormatterBuilder;
import java.time.temporal.ChronoField;
import java.time.temporal.ChronoUnit;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Properties;
import java.util.Set;
import java.util.Vector;
import java.util.concurrent.ExecutionException;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.TimeoutException;

import com.clickhouse.client.api.Client;
import com.clickhouse.client.api.data_formats.ClickHouseBinaryFormatReader;
import com.clickhouse.client.api.data_formats.RowBinaryWithNamesAndTypesFormatReader;
import com.clickhouse.client.api.data_formats.internal.BinaryStreamReader.ByteBufferAllocator;
import com.clickhouse.client.api.data_formats.internal.BinaryStreamReader.CachingByteBufferAllocator;
import com.clickhouse.client.api.metadata.TableSchema;
import com.clickhouse.client.api.query.QueryResponse;
import com.clickhouse.client.api.query.QuerySettings;
import com.clickhouse.data.ClickHouseColumn;
import com.clickhouse.data.ClickHouseDataType;

import site.ycsb.AnalyticsDb;
import site.ycsb.ByteIterator;
import site.ycsb.DB;
import site.ycsb.DBException;
import site.ycsb.NumericByteIterator;
import site.ycsb.QueryRegistry;
import site.ycsb.Status;
import site.ycsb.StringByteIterator;
import site.ycsb.workloads.AnalyticsQueryWorkload;

public final class ClickhouseClient extends DB implements AnalyticsDb {
    private static final String CLICKHOUSE_QUERY_TIMEOUT = "clickhouse.timeout";
    private static final String CLICKHOUSE_QUERY_TIMEOUT_DEFAULT = "3";

    private static final String CLICKHOUSE_ENDPOINT = "clickhouse.endpoint";
    private static final String CLICKHOUSE_USER = "clickhouse.user";
    private static final String CLICKHOUSE_PASSWORD = "clickhouse.password";
    private static final String CLICKHOUSE_DATABASE = "clickhouse.database";
    private static final String CLICKHOUSE_MAX_CONNECTIONS = "clickhouse.maxConnections";
    private static final String CLICKHOUSE_MAX_CONNECTIONS_DEFAULT = "200";
    // true/false sets the server setting use_query_condition_cache for all queries of the client; if not given, the server's setting applies
    private static final String CLICKHOUSE_USE_QUERY_CONDITION_CACHE = "clickhouse.useQueryConditionCache";
    // interval of the server's X-ClickHouse-Progress headers (server settings send_progress_in_http_headers and
    // http_headers_progress_interval_ms); 0 turns them off. They keep the HTTP connection busy during long queries,
    // so that a connection without traffic is not dropped between client and server before the answer arrives.
    // The headers change what the server sends, not how it runs the query.
    private static final String CLICKHOUSE_PROGRESS_HEADERS_INTERVAL_MS = "clickhouse.progressHeadersIntervalMs";
    private static final String CLICKHOUSE_PROGRESS_HEADERS_INTERVAL_MS_DEFAULT = "60000";

    // the queries of this client run are identified by the init timestamp in log_comment ("run"), not by time:
    // event_time has whole seconds only and comes from the server clock, so a time filter misses queries that end
    // in the second of the client's start; the event_date condition only narrows the search
    // the lines are sorted by query_start_time_microseconds: query_start_time has whole seconds only, so
    // executions that start within the same second would come out in arbitrary order
    private static final String METRICS_COLLECTION_QUERY = "SELECT \r\n" + //
                                " query_duration_ms, query_start_time, query_start_time_microseconds, event_time, log_comment, query_id, query " +
                                " FROM clusterAllReplicas('default', system.query_log) " +
                                " WHERE type = 'QueryFinish' AND current_database = {database:String} " +
                                " AND event_date >= toDate(fromUnixTimestamp64Milli({init_timestamp:Int64})) - 1 " +
                                " AND JSONExtractString(log_comment, 'run') = toString({init_timestamp:Int64}) " +
                                " AND JSONHas(log_comment, 'query') AND notEmpty(JSONExtractString(log_comment, 'query')) " +
                                " ORDER BY query_start_time_microseconds" ;
    private static final Map<String, Object> METRICS_COLLECTION_QUERY_PARAMETERS = new HashMap<>();

    // same text as java.sql.Timestamp.toString() in the Snowflake client, but without a time zone conversion
    private static final DateTimeFormatter TIMESTAMP_FORMAT = new DateTimeFormatterBuilder()
                                .appendPattern("uuuu-MM-dd HH:mm:ss")
                                .appendFraction(ChronoField.NANO_OF_SECOND, 1, 9, true)
                                .toFormatter();

    // for Java Clickhouse offers a regular JDBC driver. This, however, is based
    // on an outdated driver version (v1). Here, we build our binding directly
    // using version v2 of the driver 
    private static int activeThreads = 0;
    private static long initTimestamp = 0;
    private static Client client;
    private static boolean doDebug = false;
    private static long globalQueryCount = 0;

    private QuerySettings querySettings;
    private int queryTimeoutSeconds;
    private ByteBufferAllocator myAllocator = new CachingByteBufferAllocator();
    private long queryCount = 0;

    protected void debug(String ... data) {
        if(doDebug) {
            System.err.println(String.join(" ", data));
        }
    }

    protected void debug(String message) {
        if(doDebug) {
            System.err.println(message);
        }
    }

    @Override
    public void cleanup() throws DBException {
        synchronized(ClickhouseClient.class) {
            globalQueryCount = globalQueryCount + queryCount;
            if(--activeThreads > 0) {
                return;
            }
            System.err.println("waiting for metrics to show up in stats...");
            try {Thread.sleep(15000);} catch(Exception ex) {}
            System.err.println("querying client metrics: " + METRICS_COLLECTION_QUERY);
            // run query to get metrics for all queries executed by this client            
            List<HashMap<String, ByteIterator>> result = new Vector<>();
            // poll the query log until it holds all queries of this client: at most 10 attempts, 20 s x attempt in between
            int repetitions = 0;
            Status status = Status.SERVICE_UNAVAILABLE;
            while(result.size() < globalQueryCount && repetitions < 10) {
                if(repetitions > 0) {
                    // not really exponential backoff, but good enough
                    try {Thread.sleep(20000 * repetitions);} catch(Exception ex) {}
                }
                result.clear();
                status = doQuery(METRICS_COLLECTION_QUERY, null, METRICS_COLLECTION_QUERY_PARAMETERS, result);    
                repetitions++;
            }
            debug("\n\tmetrics per query");
            if(result.size() < globalQueryCount) {
                System.err.println("could not gather enough responses. Expected: " + globalQueryCount + ", got: " + result.size());
            }
            result.forEach((row) -> System.err.println("\t\t metric: " + row.toString()));
            // log_comment contains a JSON string with the query name and the number of clients that executed the query.
            // we need to parse this information and use it to add the information to the Measurements class
            System.err.println("query, start_time, duration_ms");
            for(HashMap<String, ByteIterator> row : result) {
                String logComment = row.get("log_comment").toString();
                String queryName = logComment.substring(logComment.indexOf("\"query\": \"") + 10, logComment.indexOf("\", \"clients\": \""));
                String clients = logComment.substring(logComment.indexOf("\", \"clients\": \"") + 15, logComment.indexOf("\" }"));
                String queryDurationMs = row.get("query_duration_ms").toString();
                String queryStartTime = row.get("query_start_time_microseconds").toString();
                System.err.println("ServerSide-" + queryName + "-" + clients + "clients," + queryStartTime + "," + Integer.parseInt(queryDurationMs));
            }

            if(status != Status.OK) {
                System.err.println("failed to collect metrics: " + status);
            } 
            System.err.println("closing clickhouse client.");
            client.close();
            System.err.println("closing clickhouse client: done");
        }
    }

    private String getClickhouseVersion() {
        String version = "unknown";
        try {
            List<HashMap<String, ByteIterator>> result = new Vector<>();
            Status status = doQuery("SELECT version() as version", null, null, result);
            if(status == Status.OK && result.size() > 0) {
                version = result.get(0).get("version").toString();
            }
        } catch(Exception ex) {
            System.err.println("failed to get clickhouse version: " + ex.getMessage());
        }
        return version;
    }

    private String getClickhouseClusterInformation() {
        String clusterInfo = "unknown";
        try {
            // separate result lists: the replica count comes from the first query, cores and memory from the second
            List<HashMap<String, ByteIterator>> clusterResult = new Vector<>();
            List<HashMap<String, ByteIterator>> resourceResult = new Vector<>();
            Status clusterStatus = doQuery("SELECT cluster, count(DISTINCT shard_num) AS total_shards, count(DISTINCT replica_num) AS max_replicas_per_shard, count() AS total_active_compute_nodes FROM system.clusters WHERE cluster = 'default' GROUP BY cluster;", null, null, clusterResult);
            // OSMemoryTotal is the memory of the host; the replica's limit is CGroupMemoryTotal (0 means: same as OSMemoryTotal)
            Status resourceStatus = doQuery("SELECT round(if(cg > 0, cg, os)/1024/1024/1024) as memory_in_GiB, cores FROM (SELECT (SELECT value FROM system.asynchronous_metrics WHERE metric = 'CGroupMemoryTotal') as cg, (SELECT value FROM system.asynchronous_metrics WHERE metric = 'OSMemoryTotal') as os, (SELECT value FROM system.asynchronous_metrics WHERE metric = 'CGroupMaxCPU') as cores);", null, null, resourceResult);

            if(clusterStatus == Status.OK && clusterResult.size() > 0 && resourceStatus == Status.OK && resourceResult.size() > 0) {
                HashMap<String, ByteIterator> clusterRow = clusterResult.get(0);
                HashMap<String, ByteIterator> resourceRow = resourceResult.get(0);
                clusterInfo = clusterRow.get("total_active_compute_nodes").toString() + " replicas with";
                clusterInfo += " " + resourceRow.get("cores").toString() + " cores and ";
                clusterInfo += resourceRow.get("memory_in_GiB").toString() + " GiB memory";
            }
        } catch(Exception ex) {
            System.err.println("failed to get clickhouse cluster information: " + ex.getMessage());
        }
        return clusterInfo;
    }

    @Override
    public void init() {
        Properties props = getProperties();
        String clients = props.getProperty(site.ycsb.Client.THREAD_COUNT_PROPERTY, "1");
        String query = props.getProperty(AnalyticsQueryWorkload.ANALYTICS_QUERY_NUMBER_PROPERTY, "1");
        queryTimeoutSeconds = Integer.parseInt(props.getProperty(CLICKHOUSE_QUERY_TIMEOUT, CLICKHOUSE_QUERY_TIMEOUT_DEFAULT));
        String useQueryConditionCache = props.getProperty(CLICKHOUSE_USE_QUERY_CONDITION_CACHE);

        synchronized(ClickhouseClient.class) {
            activeThreads++;
            if(initTimestamp == 0) {
                initTimestamp = System.currentTimeMillis();
            }
            // "run" identifies this client run in system.query_log (see METRICS_COLLECTION_QUERY); it comes first,
            // as cleanup() extracts query name and clients by the text around "query" and "clients"
            querySettings = new QuerySettings()
                .logComment("{ \"run\": \"" + initTimestamp + "\", \"query\": \"" + query + "\", \"clients\": \"" + clients + "\" }")
                .setMaxExecutionTime(queryTimeoutSeconds);
            if(client != null) {
                return;
            }
            String endpoint = props.getProperty(CLICKHOUSE_ENDPOINT);
            String user = props.getProperty(CLICKHOUSE_USER);
            String password = props.getProperty(CLICKHOUSE_PASSWORD);
            String database = props.getProperty(CLICKHOUSE_DATABASE);
            String maxConnectionsString = props.getProperty(CLICKHOUSE_MAX_CONNECTIONS, CLICKHOUSE_MAX_CONNECTIONS_DEFAULT);
            int maxConnections = Integer.parseInt(maxConnectionsString);
            METRICS_COLLECTION_QUERY_PARAMETERS.put("init_timestamp", initTimestamp);
            METRICS_COLLECTION_QUERY_PARAMETERS.put("database", database);
            Client.Builder builder = new Client.Builder()
                .addEndpoint(endpoint)
                .setUsername(user)
                .setPassword(password)
                .enableConnectionPool(true)
                .setMaxConnections(maxConnections)
                .setMaxRetries(0)
                .useAsyncRequests(false)
                .setDefaultDatabase(database)
                .setExecutionTimeout(queryTimeoutSeconds, ChronoUnit.SECONDS)
                .setSocketTimeout(queryTimeoutSeconds * 2 * 1000);
            if(useQueryConditionCache != null) {
                builder.serverSetting("use_query_condition_cache", Boolean.parseBoolean(useQueryConditionCache) ? "1" : "0");
            }
            long progressHeadersIntervalMs = Long.parseLong(props.getProperty(CLICKHOUSE_PROGRESS_HEADERS_INTERVAL_MS,
                CLICKHOUSE_PROGRESS_HEADERS_INTERVAL_MS_DEFAULT));
            if(progressHeadersIntervalMs > 0) {
                builder.serverSetting("send_progress_in_http_headers", "1");
                builder.serverSetting("http_headers_progress_interval_ms", Long.toString(progressHeadersIntervalMs));
            }
            System.err.println("using progress headers interval (ms, 0 = off): " + progressHeadersIntervalMs);
            client = builder.build();
            // query database to check for version
            String version = getClickhouseVersion();
            String clusterInfo = getClickhouseClusterInformation();
            doDebug = Boolean.parseBoolean(props.getProperty("debug", "false"));
            System.err.println("using timeout: " + queryTimeoutSeconds);
            System.err.println("using connection pool with " + maxConnections + " max connections");
            System.err.println("using debug: " + doDebug);
            System.err.println("using query condition cache: " + (useQueryConditionCache == null ? "server setting" : Boolean.parseBoolean(useQueryConditionCache)));
            System.err.println("connected to clickhouse cluster: " + clusterInfo);
            System.err.println("running on Clickhouse version: " + version);
            System.err.println("client init timestamp (run id in log_comment): " + initTimestamp + " = " + Instant.ofEpochMilli(initTimestamp));
        }
    }

    @Override
    public final Status query(String table, String query, List<HashMap<String, ByteIterator>> result) {
        // Default format is RowBinaryWithNamesAndTypesFormatReader so reader
        String rawQuery = QueryRegistry.INSTANCE.getQuery(query);
        if(rawQuery == null) {
            System.err.println("query " + query + " not found");
            return Status.UNEXPECTED_STATE;
        }
        try {
            Status status = doQuery(rawQuery, querySettings, null, result);
            if(doDebug) {
                // one line per row in the format of the Snowflake client: \t[NAME=value,NAME=value,]
                StringBuilder resultString = new StringBuilder();
                for(HashMap<String, ByteIterator> row : result) {
                    resultString.append("\t[");
                    row.forEach((n, v) -> resultString.append(n).append("=").append(v).append(","));
                    resultString.append("]\n");
                }
                System.err.println(resultString.toString());
            }
            return status;
        } finally {
            // this is not entirely correct, as queries may fail locally 
            // and hence will never show up on the server side. Yet, we
            // ignore this for now as the probability of this happening is low.
            queryCount++;
        }
    }

    private Status doQuery(String sqlQuery, QuerySettings settings, Map<String, Object> queryParameters, List<HashMap<String, ByteIterator>> result) {
        QueryResponse response = null;
        try {
            response = client.query(sqlQuery, queryParameters, settings).get(queryTimeoutSeconds, TimeUnit.SECONDS);
            if(response.getResultRows() == 0) {
                debug("\n\tresults\n\t\tnot found", sqlQuery);
                return Status.NOT_FOUND;
            }
            parseQueryResult(response, result);
        } catch(InterruptedException | TimeoutException | ExecutionException ex) {
            if(doDebug) {
                System.err.println("Exception occurred: " + ex.getMessage());
            }
            return Status.ERROR;
        } finally {
            if(response != null) {
                try { response.close(); }
                catch(Exception ex) {
                    if(doDebug) {
                        System.err.println("Exception occurred at response close: " + ex.getMessage());
                    }
                }
            }
        }
        return Status.OK;
    }

    private void parseQueryResult(QueryResponse response, List<HashMap<String, ByteIterator>> result) {
        ClickHouseBinaryFormatReader reader = null;
        try {            // Create a reader to access the data in a convenient way
            reader = new RowBinaryWithNamesAndTypesFormatReader(response.getInputStream(), response.getSettings(), myAllocator);
            TableSchema schema = reader.getSchema();
            Map<String,ClickHouseDataType> columns = new HashMap<>();
            for(ClickHouseColumn c : schema.getColumns()) {
                columns.put(c.getColumnName(), c.getDataType());
            }
            
            while (reader.hasNext()) {
                reader.next(); // Read the next record from stream and parse it
                // LinkedHashMap keeps the columns in SELECT order for the result output
                HashMap<String,ByteIterator> bit = new LinkedHashMap<String,ByteIterator>();
                for(ClickHouseColumn c : schema.getColumns()) {
                    String s = c.getColumnName();
                    ClickHouseDataType type = columns.get(s);
                    switch (type) {
                        case Int64:
                            long ll = reader.getLong(s);
                            bit.put(s, new NumericByteIterator(ll));
                            break;
                        case UInt64:
                            long l = reader.getBigInteger(s).longValue();
                            bit.put(s, new NumericByteIterator(l));
                            break;
                        case DateTime32:
                            Instant i2 = reader.getInstant(s);
                            bit.put(s, new StringByteIterator(LocalDateTime.ofInstant(i2, ZoneOffset.UTC).format(TIMESTAMP_FORMAT)));
                            break;
                        case DateTime:
                        case DateTime64:
                           LocalDateTime i3 = reader.getLocalDateTime(s);
                           bit.put(s, new StringByteIterator(i3.format(TIMESTAMP_FORMAT)));
                           break;
                        case Float64:
                            double d = reader.getDouble(s);
                            bit.put(s, new NumericByteIterator(d));
                            break;
                        case String:
                            String ss = reader.getString(s);
                            bit.put(s, new StringByteIterator(ss));
                            break;
                        case Decimal:
                            String dec = reader.getString(s);
                            bit.put(s, new StringByteIterator(dec));
                            break;
                        case JSON:
                            String json = reader.getString(s);
                            bit.put(s, new StringByteIterator(json));
                            break;
                        default:
                            throw new UnsupportedOperationException("no support for data type " +  type + " available");
                    }
                }
                result.add(bit);
            }
        } finally {
            if(reader != null) {
                try { reader.close(); }
                catch(Exception ex) {
                    debug("Exception occurred at reader close: " + ex.getMessage());
                }
            }
        }
    }

    public final Status read(String table, String key, Set<String> fields, Map<String, ByteIterator> result){
        throw new UnsupportedOperationException("read is not supported by ClickhouseClient");
    }

    public final Status scan(String table, String startkey, int recordcount, Set<String> fields,
                                Vector<HashMap<String, ByteIterator>> result) {
        throw new UnsupportedOperationException("update is not supported by ClickhouseClient");
    }

    public Status update(String table, String key, Map<String, ByteIterator> values) {
        throw new UnsupportedOperationException("update is not supported by ClickhouseClient");
    }

    public final Status insert(String table, String key, Map<String, ByteIterator> values) {
        throw new UnsupportedOperationException("insert is not supported by ClickhouseClient");
    }

    public final Status delete(String table, String key) {
        throw new UnsupportedOperationException("delete is not supported by ClickhouseClient");
    }
}
