package site.ycsb.db;

import java.util.List;
import java.util.Set;
import java.util.Vector;
import java.util.Map;
import java.util.HashMap;
import java.util.Properties;
import java.io.FileInputStream;
import java.io.IOException;
import java.time.Instant;

import site.ycsb.DB;
import site.ycsb.DBException;
import site.ycsb.NumericByteIterator;
import site.ycsb.QueryRegistry;
import site.ycsb.AnalyticsDb;
import site.ycsb.ByteIterator;
import site.ycsb.Client;
import site.ycsb.Status;
import site.ycsb.StringByteIterator;
import site.ycsb.workloads.AnalyticsQueryWorkload;

import com.google.auth.oauth2.GoogleCredentials;
import com.google.cloud.ServiceOptions;
import com.google.cloud.bigquery.BigQuery;
import com.google.cloud.bigquery.BigQueryException;
import com.google.cloud.bigquery.BigQueryOptions;
import com.google.cloud.bigquery.Field;
import com.google.cloud.bigquery.FieldList;
import com.google.cloud.bigquery.BigQueryOptions.Builder;
import com.google.cloud.bigquery.FieldValue;
import com.google.cloud.bigquery.FieldValueList;
import com.google.cloud.bigquery.LegacySQLTypeName;
import com.google.cloud.bigquery.QueryJobConfiguration;
import com.google.cloud.bigquery.QueryJobConfiguration.JobCreationMode;
import com.google.cloud.bigquery.TableResult;

public final class BigQueryClient extends DB implements AnalyticsDb {
    
    private static final String BIGQUERY_PROJECT_ID_PROPERTY = "bigquery.projectid";
    private static final String BIGQUERY_FILE_PATH_PROPERTY = "bigquery.authfile";
    private static final String BIGQUERY_LOCATION_PROPERTY = "bigquery.location";
    private static final String BIGQUERY_DATABASE_PROPERTY = "bigquery.database";
    private static final String BIGQUERY_USE_CACHE_PROPERTY = "bigquery.usecache";
    // "required": every query runs as a job; "optional": BigQuery decides whether it creates a job
    private static final String BIGQUERY_JOB_CREATION_MODE_PROPERTY = "bigquery.jobcreationmode";
    private static final String BIGQUERY_JOB_CREATION_MODE_DEFAULT = "required";
    // name of the reservation all jobs of the run must use (reservation_id <project>:<location>.<name>);
    // not set or empty: all jobs must run on-demand
    private static final String BIGQUERY_RESERVATION_PROPERTY = "bigquery.reservation";

    // the queries of this client run are identified by the label "run" (init timestamp), not by time;
    // the creation_time condition only narrows the search. Server-side time = end_time - creation_time,
    // i.e. the job's full wall-clock time on the server, including PENDING. All columns are read as STRING.
    private static final String METRICS_COLLECTION_QUERY = "SELECT " +
                                " job_id, (SELECT value FROM UNNEST(labels) WHERE key = 'query') AS query_label, " +
                                " state, error_result.reason AS error_reason, " +
                                " CAST(UNIX_MILLIS(creation_time) AS STRING) AS creation_ms, " +
                                " CAST(TIMESTAMP_DIFF(end_time, creation_time, MILLISECOND) AS STRING) AS duration_ms, " +
                                " CAST(TIMESTAMP_DIFF(start_time, creation_time, MILLISECOND) AS STRING) AS pending_ms, " +
                                " CAST(cache_hit AS STRING) AS cache_hit, CAST(total_slot_ms AS STRING) AS total_slot_ms, " +
                                " CAST(total_bytes_processed AS STRING) AS total_bytes_processed, " +
                                " CAST(total_bytes_billed AS STRING) AS total_bytes_billed, " +
                                " reservation_id, edition, job_creation_reason.code AS job_creation_reason, " +
                                // history-based optimizations BigQuery applied to the job (NULL if none)
                                " TO_JSON_STRING(query_info.optimization_details) AS optimizations, " +
                                // search index use (UNUSED, PARTIALLY_USED, FULLY_USED; NULL if not reported) and the codes of
                                // the reasons an index was not used, joined with '|' (codes only: the free-text messages may
                                // contain ", ", the separator of the metric lines)
                                " search_statistics.index_usage_mode AS index_usage_mode, " +
                                " NULLIF(ARRAY_TO_STRING(ARRAY(SELECT r.code FROM UNNEST(search_statistics.index_unused_reasons) AS r), '|'), '') " +
                                "   AS index_unused_reasons, " +
                                // BI Engine acceleration (bi_engine_mode: DISABLED, PARTIAL, FULL; acceleration_mode: BI_ENGINE_DISABLED,
                                // PARTIAL_INPUT, FULL_INPUT, FULL_QUERY; NULL without BI Engine) and the reasons it did not accelerate
                                // (code:message, joined with '|'; ", " in messages replaced by "; ", the separator of the metric lines)
                                " bi_engine_statistics.bi_engine_mode AS bi_engine_mode, " +
                                " bi_engine_statistics.acceleration_mode AS bi_engine_acceleration_mode, " +
                                " NULLIF(ARRAY_TO_STRING(ARRAY(SELECT CONCAT(r.code, ':', REPLACE(IFNULL(r.message, ''), ', ', '; ')) " +
                                "   FROM UNNEST(bi_engine_statistics.bi_engine_reasons) AS r), '|'), '') AS bi_engine_reasons " +
                                " FROM `region-%s`.INFORMATION_SCHEMA.JOBS " +
                                " WHERE creation_time >= TIMESTAMP_SUB(TIMESTAMP_MILLIS(%d), INTERVAL 1 DAY) " +
                                " AND EXISTS (SELECT 1 FROM UNNEST(labels) WHERE key = 'run' AND value = '%d') " +
                                " ORDER BY creation_time";
    // the reservation of the start check's query; the Java job statistics don't expose it
    private static final String RESERVATION_LOOKUP_QUERY = "SELECT reservation_id, edition " +
                                " FROM `region-%s`.INFORMATION_SCHEMA.JOBS " +
                                " WHERE creation_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 1 HOUR) AND job_id = '%s'";

    private static boolean doDebug;
    private static String database;
    private static String location;
    private static String expectedReservation;
    private static boolean useCache;
    // threads whose init() succeeded and that haven't called cleanup() yet
    private static int activeThreads = 0;
    // the first failed initialization; later threads fail as well instead of using a half-initialized client
    private static DBException initFailure = null;
    private static long initTimestamp = 0;
    private static long globalQueryCount = 0;

    final Map<String,String> queryLabels = new HashMap<>();
    private long queryCount = 0;
    private static BigQuery bigquery;

    private static String computeQueryTag(Properties props) {
        int threadcount = Integer.parseInt(props.getProperty(Client.THREAD_COUNT_PROPERTY, "1"));
        String queryId = props.getProperty(AnalyticsQueryWorkload.ANALYTICS_QUERY_NUMBER_PROPERTY);
        return queryId + "---" + threadcount + "threads";
    }

    private void initQueryMap() {
        String tag = computeQueryTag(getProperties());
        queryLabels.put("query", tag);
        queryLabels.put("thread", Thread.currentThread().getName().toLowerCase());
        queryLabels.put("run", Long.toString(initTimestamp));
    }

    @Override
    public void init() throws DBException {
        synchronized(BigQueryClient.class) {
            // YCSB ends a thread whose init() fails, but lets the other threads run: they must fail as well
            if(initFailure != null) {
                throw new DBException("initialization failed in another client thread", initFailure);
            }
            if(initTimestamp == 0) {
                initTimestamp = System.currentTimeMillis();
            }
            initQueryMap();
            if(bigquery == null) {
                try {
                    initClient(getProperties());
                } catch(DBException e) {
                    initFailure = e;
                    throw e;
                } catch(RuntimeException e) {
                    // e.g. NullPointerException if bigquery.authfile is not set
                    initFailure = new DBException("initialization failed: " + e, e);
                    throw initFailure;
                }
            }
            activeThreads++;
        }
    }

    // creates the shared client and runs the reservation check; called by the first client thread only
    private static void initClient(Properties props) throws DBException {
        System.err.println("initializing BigQuery client");
        doDebug = Boolean.parseBoolean(props.getProperty("debug", "false"));
        String projectId = props.getProperty(BIGQUERY_PROJECT_ID_PROPERTY);
        String filepath = props.getProperty(BIGQUERY_FILE_PATH_PROPERTY);
        location = props.getProperty(BIGQUERY_LOCATION_PROPERTY);
        useCache = Boolean.parseBoolean(props.getProperty(BIGQUERY_USE_CACHE_PROPERTY, "false"));
        expectedReservation = props.getProperty(BIGQUERY_RESERVATION_PROPERTY, "").trim();
        if(expectedReservation.isEmpty()) {
            expectedReservation = null;
        }
        String jobCreationModeName = props.getProperty(BIGQUERY_JOB_CREATION_MODE_PROPERTY, BIGQUERY_JOB_CREATION_MODE_DEFAULT);
        JobCreationMode jobCreationMode;
        if("required".equalsIgnoreCase(jobCreationModeName)) {
            jobCreationMode = JobCreationMode.JOB_CREATION_REQUIRED;
        } else if("optional".equalsIgnoreCase(jobCreationModeName)) {
            jobCreationMode = JobCreationMode.JOB_CREATION_OPTIONAL;
        } else {
            throw new DBException(BIGQUERY_JOB_CREATION_MODE_PROPERTY + " must be 'required' or 'optional', not '" + jobCreationModeName + "'");
        }
        database = props.getProperty(BIGQUERY_DATABASE_PROPERTY);
        System.err.println("BigQuery client: debugging is set to: " + doDebug);
        if(database == null) {
            throw new DBException("at least one required parameter is not set: bigquery.database");
        }
        try {
            // Initialize client that will be used to send requests. This client only needs to be created
            // once, and can be reused for multiple requests.
            GoogleCredentials creds = GoogleCredentials.fromStream(new FileInputStream(filepath));
            Builder b = BigQueryOptions.newBuilder().setProjectId(projectId);
            if(location != null) {
                b.setLocation(location);
            }
            b.setCredentials(creds);
            // no client-side retries: a failed request must not run the query a second time
            b.setRetrySettings(ServiceOptions.getNoRetrySettings());
            BigQueryOptions options = b.build();
            options.setDefaultJobCreationMode(jobCreationMode);
            bigquery = options.getService();
            System.err.println("BigQuery client: library version: " + options.getLibraryVersion());
            System.err.println("BigQuery client: using project: " + projectId);
            System.err.println("BigQuery client: using location: " + location);
            System.err.println("BigQuery client: using query cache: " + useCache);
            System.err.println("BigQuery client: using job creation mode: " + options.getDefaultJobCreationMode());
            System.err.println("BigQuery client: expected reservation: " + (expectedReservation == null ? "none (on-demand)" : expectedReservation));
            System.err.println("BigQuery client: max attempts per request: " + options.getRetrySettings().getMaxAttempts());
            System.err.println("BigQuery client: client init timestamp (run id in label 'run'): " + initTimestamp + " = " + Instant.ofEpochMilli(initTimestamp));
            checkReservationAtStart();
        } catch (BigQueryException | IOException e) {
            throw new DBException("initialization not possible", e);
        }
    }
    /**
     * Cleanup any state for this DB.
     * Called once per DB instance; there is one DB instance per client thread.
     */
    @Override
    public void cleanup() throws DBException {
        super.cleanup();
        synchronized(BigQueryClient.class) {
            globalQueryCount = globalQueryCount + queryCount;
            if(--activeThreads > 0) {
                return;
            }
            collectServerSideQueryMetrics();
        }
    }

    private void collectServerSideQueryMetrics() {
        if(location == null) {
            System.err.println("could not query server side metrics: " + BIGQUERY_LOCATION_PROPERTY + " is not set");
            return;
        }
        String metricsQuery = String.format(METRICS_COLLECTION_QUERY, location.toLowerCase(), initTimestamp, initTimestamp);
        System.err.println("waiting for metrics to show up in stats...");
        try {Thread.sleep(15000);} catch(Exception ex) {}
        System.err.println("querying client metrics: " + metricsQuery);
        List<HashMap<String, ByteIterator>> result = new Vector<>();
        List<HashMap<String, ByteIterator>> done = new Vector<>();
        int repetitions = 0;
        while(done.size() < globalQueryCount && repetitions < 10) {
            if(repetitions > 0) {
                // not really exponential backoff, but good enough
                try {Thread.sleep(20000 * repetitions);} catch(Exception ex) {}
            }
            result.clear();
            done.clear();
            try {
                // no labels: the metrics query itself does not carry the run label
                QueryJobConfiguration queryConfig = QueryJobConfiguration.newBuilder(metricsQuery).setUseQueryCache(false).build();
                TableResult qresult = bigquery.query(queryConfig);
                FieldList mySchema = qresult.getSchema().getFields();
                for (FieldValueList row : qresult.iterateAll()) {
                    HashMap<String, ByteIterator> lMap = new HashMap<>();
                    for(Field f : mySchema) {
                        lMap.put(f.getName(), new StringByteIterator(row.get(f.getName()).getStringValueOrDefault("null")));
                    }
                    result.add(lMap);
                    if("DONE".equals(lMap.get("state").toString())) {
                        done.add(lMap);
                    }
                }
            } catch (BigQueryException | InterruptedException e) {
                System.err.println("could not query server side metrics: " + e.toString());
            }
            repetitions++;
        }
        if(done.size() < globalQueryCount) {
            System.err.println("could not gather enough responses. Expected: " + globalQueryCount + ", got: " + done.size());
        }
        if(result.size() != globalQueryCount) {
            // more jobs than executions would mean that a query ran more than once
            System.err.println("number of jobs with run label differs from number of executions. Executions: " + globalQueryCount + ", jobs: " + result.size());
        }
        result.forEach((row) -> System.err.println("\t\t metric: " + row.toString()));
        checkReservation(result);
        System.err.println("query, start_time, duration_ms");
        for(HashMap<String, ByteIterator> row : done) {
            if(!"null".equals(row.get("error_reason").toString())) {
                continue;
            }
            String tag = row.get("query_label").toString();
            String queryName = tag;
            String clients = "?";
            int separator = tag.indexOf("---");
            if(separator >= 0) {
                queryName = tag.substring(0, separator);
                clients = tag.substring(separator + 3).replace("threads", "");
            }
            System.err.println("ServerSide-" + queryName + "-" + clients + "clients," +
                    row.get("creation_ms").toString() + "," + row.get("duration_ms").toString());
        }
    }

    // reservation_id has the form <admin project>:<location>.<name>; "null" means on-demand
    private static boolean reservationMatches(String reservationId) {
        return expectedReservation == null
            ? "null".equals(reservationId)
            : reservationId.endsWith("." + expectedReservation);
    }

    private static String expectedReservationText() {
        return expectedReservation == null ? "on-demand" : "in reservation " + expectedReservation;
    }

    // runs a check query before the measured queries and stops the run if it didn't use the expected
    // reservation (or did use one although on-demand is expected); the check query carries the label
    // 'check' instead of 'run', so the metrics collection doesn't count it
    private static void checkReservationAtStart() throws DBException {
        if(location == null) {
            throw new DBException("reservation check: " + BIGQUERY_LOCATION_PROPERTY + " is not set");
        }
        try {
            Map<String, String> labels = new HashMap<>();
            labels.put("check", Long.toString(initTimestamp));
            QueryJobConfiguration checkQuery = QueryJobConfiguration.newBuilder("SELECT 1").
                setUseQueryCache(false).
                setJobCreationMode(JobCreationMode.JOB_CREATION_REQUIRED).
                setLabels(labels).
                build();
            String jobId = bigquery.query(checkQuery).getJobId().getJob();
            String lookup = String.format(RESERVATION_LOOKUP_QUERY, location.toLowerCase(), jobId);
            // INFORMATION_SCHEMA.JOBS is near real-time: retry until the check query shows up
            for(int attempt = 0; attempt < 12; attempt++) {
                try {Thread.sleep(5000);} catch(Exception ex) {}
                TableResult lookupResult = bigquery.query(QueryJobConfiguration.newBuilder(lookup).setUseQueryCache(false).build());
                for (FieldValueList row : lookupResult.iterateAll()) {
                    String reservationId = row.get("reservation_id").getStringValueOrDefault("null");
                    String edition = row.get("edition").getStringValueOrDefault("null");
                    System.err.println("BigQuery client: reservation check: check query " + jobId + " ran with reservation_id=" +
                            reservationId + ", edition=" + edition + "; expected: " + expectedReservationText());
                    if(!reservationMatches(reservationId)) {
                        throw new DBException("reservation check failed: expected to run " + expectedReservationText() +
                                ", but the check query ran with reservation_id=" + reservationId);
                    }
                    return;
                }
            }
            throw new DBException("reservation check failed: check query " + jobId + " not found in INFORMATION_SCHEMA.JOBS");
        } catch (BigQueryException | InterruptedException e) {
            throw new DBException("reservation check failed: " + e, e);
        }
    }

    // every job of the run must have used the expected reservation, or none if on-demand is expected:
    // without an active assignment, queries silently run (and are billed) on-demand
    private void checkReservation(List<HashMap<String, ByteIterator>> jobs) {
        int mismatches = 0;
        for(HashMap<String, ByteIterator> row : jobs) {
            String reservationId = row.get("reservation_id").toString();
            if(!reservationMatches(reservationId)) {
                mismatches++;
                System.err.println("reservation check failed for job " + row.get("job_id") + ": reservation_id=" + reservationId +
                        ", edition=" + row.get("edition"));
            }
        }
        System.err.println("reservation check: " + (jobs.size() - mismatches) + " of " + jobs.size() + " jobs ran " +
                expectedReservationText() + (mismatches > 0 ? " (FAILED)" : " (OK)"));
    }

    @Override
    public final Status query(String table, String query, List<HashMap<String, ByteIterator>> result) {
        queryCount++;
        // the query text is logged once by the workload at start ("query for queryid: ..."), as with ClickHouse
        String theQuery = QueryRegistry.INSTANCE.getQuery(query);
        if(theQuery == null) {
            System.err.println("query " + query + " not found");
            return Status.UNEXPECTED_STATE;
        }
        try {
            // Create the query job.
            QueryJobConfiguration queryConfig =
            QueryJobConfiguration.
                newBuilder(theQuery).
                setUseQueryCache(useCache).
                setDefaultDataset(database).
                setLabels(queryLabels).
                build();
            // Execute the query.   
            TableResult qresult = bigquery.query(queryConfig);
            FieldList mySchema = qresult.getSchema().getFields();
            StringBuilder resultString = new StringBuilder();
            for (FieldValueList row : qresult.iterateAll()) {
                HashMap<String, ByteIterator> lMap = new HashMap<>();
                if(doDebug) {
                    resultString.append("\t[");
                }
                for(Field f : mySchema) {
                    String name = f.getName();
                    LegacySQLTypeName typeName = f.getType();
                    FieldValue fv = row.get(name);
                    Object o = null;
                    ByteIterator bit;
                    switch(typeName.name()) {
                        case "INTEGER": {
                            long l = fv.getLongValue();
                            o = l;
                            bit = new NumericByteIterator(l);
                            break;
                        }
                        case "STRING": {
                            String s = fv.getStringValueOrDefault("null");
                            o = s;
                            bit = new StringByteIterator(s);
                            break;
                        }
                        case "TIMESTAMP": {
                            long l = fv.getTimestampValue();
                            o = l;
                            bit = new NumericByteIterator(l);
                            break;
                        }
                        case "FLOAT": {
                            double d = fv.getDoubleValue();
                            o = d;
                            bit = new NumericByteIterator(d);
                            break;
                        }
                        case "JSON": {
                            String s = fv.getStringValueOrDefault("null");
                            o = s;
                            bit = new StringByteIterator(s);
                            break;
                        }
                        default:
                            throw new IllegalArgumentException("type " + typeName + " not supported");
                    }
                    lMap.put(name, bit);
                    if(doDebug) {
                        resultString.append(name).append("=").append(o).append(",");
                    }
                }
                if(doDebug) {
                    resultString.append("]\n");
                }
                result.add(lMap);
            }
            if(doDebug) {
                // Print the results.
                System.err.println(resultString.toString());
            }
            if(result.isEmpty()) {
                return Status.NOT_FOUND;
            }
            return Status.OK;
        } catch (BigQueryException  | InterruptedException e) {
            System.out.println("Query did not run \n" + e.toString());
        }
        return Status.ERROR;
    }
/*
            ResultSet resultSet = pStatement.executeQuery();
            ResultSetMetaData rsmd = resultSet.getMetaData();
            int numberOfColumns = rsmd.getColumnCount();
            StringBuilder resultString = new StringBuilder();
            while(resultSet.next()) {
                HashMap<String, ByteIterator> lMap = new HashMap<>();
                if(doDebug) {
                    resultString.append("\t[");
                }
                for(int i = 1; i <= numberOfColumns; i++) {
                    String n = rsmd.getColumnName(i);
                    int type = rsmd.getColumnType(i);
                    Object o = null;
                    ByteIterator bit;
                    switch(type) {
                        case Types.BIGINT: {
                            long l = resultSet.getLong(i);
                            o = l;
                            bit = new NumericByteIterator(l);
                            break;
                        }
                        case Types.VARCHAR: {
                            String s = resultSet.getString(i);
                            o = s;
                            bit = new StringByteIterator(s);
                            break;
                        }
                        case Types.TIMESTAMP: {
                            Timestamp t = resultSet.getTimestamp(i);
                            o = t;
                            bit = new StringByteIterator(t.toString());
                            break;
                        }
                        case Types.DECIMAL: {
                            double d = resultSet.getDouble(i);
                            o = d;
                            bit = new NumericByteIterator(d);
                            break;
                        }
                        default:
                            throw new IllegalArgumentException("type " + type + " not supported");
                    }
                    lMap.put(n, bit);
                    if(doDebug) {
                        resultString.append(n).append("=").append(o).append(",");
                    }
                }
                if(doDebug) {
                    resultString.append("]\n");
                }
                result.add(lMap);
            }
            if(doDebug) {
                System.err.println(resultString.toString());
            }
 */
            
    @Override
    public final Status read(String table, String key, Set<String> fields, Map<String, ByteIterator> result){
        throw new UnsupportedOperationException("read is not supported by SnowflakeClient");
    }
    @Override
    public final Status scan(String table, String startkey, int recordcount, Set<String> fields,
                                Vector<HashMap<String, ByteIterator>> result) {
        throw new UnsupportedOperationException("update is not supported by SnowflakeClient");
    }
    @Override
    public Status update(String table, String key, Map<String, ByteIterator> values) {
        throw new UnsupportedOperationException("update is not supported by SnowflakeClient");
    }
    @Override
    public final Status insert(String table, String key, Map<String, ByteIterator> values) {
        throw new UnsupportedOperationException("insert is not supported by SnowflakeClient");
    }
    @Override
    public final Status delete(String table, String key) {
        throw new UnsupportedOperationException("delete is not supported by SnowflakeClient");
    }
}
