package site.ycsb.db;

import java.util.List;
import java.util.Set;
import java.util.Vector;
import java.util.Map;
import java.util.HashMap;
import java.util.Properties;

import java.sql.DriverManager;
import java.sql.Connection;
import java.sql.SQLException;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.Types;
import java.sql.Timestamp;

import site.ycsb.DB;
import site.ycsb.DBException;
import site.ycsb.QueryRegistry;
import site.ycsb.AnalyticsDb;
import site.ycsb.ByteIterator;
import site.ycsb.Client;
import site.ycsb.NumericByteIterator;
import site.ycsb.StringByteIterator;
import site.ycsb.Status;
import site.ycsb.workloads.AnalyticsQueryWorkload;

public final class SnowflakeClient extends DB implements AnalyticsDb {
    
    private static final String SNOWFLAKE_USER_PROPERTY = "snowflake.user";
    private static final String SNOWFLAKE_PASSWORD_PROPERTY = "snowflake.password";
    private static final String SNOWFLAKE_ACCOUNT_PROPERTY = "snowflake.account";
    private static final String SNOWFLAKE_DATABASE_PROPERTY = "snowflake.database";
    private static final String SNOWFLAKE_WAREHOUSE_PROPERTY = "snowflake.warehouse";
    private static final String SNOWFLAKE_QUERYTIMEOUT_PROPERTY = "snowflake.querytimeout";
    private static final String SNOWFLAKE_USE_CACHE_PROPERTY = "snowflake.usecache";
    private static final String SNOWFLAKE_TOKEN_PROPERTY = "snowflake.token";
    
    private Connection myConnection;
    private final Map<String,PreparedStatement> myStatements = new HashMap<>();
    private final Properties driverProps = new Properties();
    private boolean doDebug;
    private String account;
    private boolean useCache;
    private static int activeThreads = 0;
    private static long globalQueryCount = 0;
    private static final long startupTimestamp = System.currentTimeMillis();
    private long queryCount = 0;
    private String queryTag;

    private static String computeQueryTag(Properties props) {
        int threadcount = Integer.parseInt(props.getProperty(Client.THREAD_COUNT_PROPERTY, "1"));
        String queryId = props.getProperty(AnalyticsQueryWorkload.ANALYTICS_QUERY_NUMBER_PROPERTY);
        return queryId + "---" + threadcount + " threads";
    }

    @Override
    public void init() throws DBException {
        int myThreadCount = -1;
        synchronized(SnowflakeClient.class) {
            myThreadCount = activeThreads;
            activeThreads++;
        }
        Properties props = getProperties();
        System.err.println("initializing Snowflake client");
        doDebug = Boolean.parseBoolean(props.getProperty("debug", "false"));
        useCache = Boolean.parseBoolean(props.getProperty(SNOWFLAKE_USE_CACHE_PROPERTY, "false"));
        String user = props.getProperty(SNOWFLAKE_USER_PROPERTY);
        String password = props.getProperty(SNOWFLAKE_PASSWORD_PROPERTY);
        String token = props.getProperty(SNOWFLAKE_TOKEN_PROPERTY);
        String database = props.getProperty(SNOWFLAKE_DATABASE_PROPERTY);
        String warehouse = props.getProperty(SNOWFLAKE_WAREHOUSE_PROPERTY);
        String queryTimeout = props.getProperty(SNOWFLAKE_QUERYTIMEOUT_PROPERTY);
        account = props.getProperty(SNOWFLAKE_ACCOUNT_PROPERTY);
        if(myThreadCount == 0) {
            System.err.println("Snowflake client: debugging is set to: " + doDebug);
            System.err.println("Snowflake client: using password: " + (password == null ? password : "*******"));
            System.err.println("Snowflake client: using token: " + (token == null ? token : "******"));
        }
        if(account == null || user == null || (password == null && token == null) || database == null) {
            throw new DBException("at least one required parameter is not set: "
                + "snowflake.user, snowflake.password or snowflake.token, snowflake.account, snowflake.database");
        }
        driverProps.put("user", user);
        driverProps.put("disablePlatformDetection", "true");
        if (token != null) {
            driverProps.put("token", token);
            driverProps.put("password", token);
        } else {
            driverProps.put("password", password);
        }
        driverProps.put("database", database);
        String queryTag = computeQueryTag(props);
        this.queryTag = queryTag;
        if(warehouse != null) {
            driverProps.put("warehouse", warehouse);
        }
        if(queryTimeout != null) {
            driverProps.put("queryTimeout", Integer.parseInt(queryTimeout) + "");
        }
        driverProps.put("authenticator", "snowflake");
        String connectionString = "jdbc:snowflake://" + account + ".snowflakecomputing.com/";
        try {
            myConnection = DriverManager.getConnection(connectionString, driverProps);
            if(!useCache) {
                String cmd = "alter session set USE_CACHED_RESULT = FALSE";
                System.err.println("Snowflake client: disabling Snowflake cache via '" + cmd + "'");
                myConnection.createStatement().execute("alter session set USE_CACHED_RESULT = FALSE"); 
            } else {
                System.err.println("Snowflake client: using Snowflake cache");
            }
            if(myThreadCount == 0) {
                printServerConfiguration();
            }
            // tag the benchmark queries only, so that the metrics collected in cleanup()
            // can be filtered by this tag; the setup statements above stay untagged
            myConnection.createStatement().execute("alter session set query_tag = '" + queryTag + "'");
        } catch (SQLException sqle) {
            throw new DBException(sqle);
        }
    }

    private void printWarehouseConfiguration(String warehouse) {
    try {
        if (warehouse == null) {
            System.err.println("Snowflake client: no warehouse in use, skipping warehouse configuration");
            return;
        }
        ResultSet rs = myConnection.createStatement().executeQuery("show warehouses LIKE '" + warehouse + "'");
        ResultSetMetaData md = rs.getMetaData();
        boolean found = false;
        while (rs.next()) {
            found = true;
            StringBuilder sb = new StringBuilder("Snowflake client: warehouse " + warehouse + ":");
            for (int i = 1; i <= md.getColumnCount(); i++) {
                sb.append("\t").append(md.getColumnName(i)).append("=").append(rs.getString(i)).append("\n");
            }
            System.err.println(sb);
        }
        if (!found) {
            System.err.println("Snowflake client: no warehouse metadata returned (role may lack MONITOR on warehouse " + warehouse + ")");
        }
    } catch (SQLException sqle) {
        // metadata is nice-to-have; don't fail the run over it
        System.err.println("Snowflake client: could not read warehouse configuration: " + sqle.getMessage());
    }
}
    private void printServerConfiguration() throws DBException {
        try {
            ResultSet resultSet = myConnection.createStatement().executeQuery("select current_version(), current_warehouse(), current_database(), current_schema(), current_role()");
            if(resultSet.next()) {
                String warehouse = resultSet.getString(2);
                System.err.println("Snowflake client: server version: " + resultSet.getString(1));
                System.err.println("Snowflake client: current database: " + resultSet.getString(3));
                System.err.println("Snowflake client: current schema: " + resultSet.getString(4));
                System.err.println("Snowflake client: current role: " + resultSet.getString(5));
                System.err.println("Snowflake client: current warehouse: " + warehouse + " vs "  + resultSet.getString(2));
                printWarehouseConfiguration(warehouse);
            }
        } catch (SQLException sqle) {
            throw new DBException(sqle);
        }
    }

    /**
     * Cleanup any state for this DB.
     * Called once per DB instance; there is one DB instance per client thread.
     */
    @Override
    public void cleanup() throws DBException {
        try {
            myConnection.createStatement().execute("alter session unset query_tag");
        } catch (SQLException sqle) {
            // would be useful, but should not make a difference
            System.err.println("Snowflake client: could not disable query-tag: " + sqle.getMessage());
        }
        synchronized(SnowflakeClient.class) {
            globalQueryCount = globalQueryCount + queryCount;
            activeThreads--;
            if(activeThreads == 0) {
                System.err.println("Snowflake client: all threads finished, collecting server-side query metrics");
                collectServerSideQueryMetrics();
            }
            try {
                for(PreparedStatement ps : myStatements.values()) {
                    ps.close();
                }
                myConnection.close();
            } catch (SQLException sqle) {
                throw new DBException(sqle);
            }
        }
    }

    private void collectServerSideQueryMetrics() {
        System.err.println("waiting for metrics to show up in stats...");
        try {Thread.sleep(15000);} catch(Exception ex) {}
        System.err.println("querying client metrics for query tag: " + queryTag);
        List<HashMap<String, ByteIterator>> result = new Vector<>();
        int repetitions = 0;
        while(result.size() < globalQueryCount && repetitions < 10) {
            if(repetitions > 0) {
                // not really exponential backoff, but good enough
                try {Thread.sleep(20000 * repetitions);} catch(Exception ex) {}
            }
            result.clear();
            // the marker comment keeps this metrics query itself out of the result; the
            // attempt number makes each retry a distinct query text, so the Snowflake result
            // cache cannot serve a stale result on retries
            String query = "/* ycsb-metrics " + repetitions + " */ " +
                    "select query_tag, ifnull(query_text, '<nil>') as query_text, execution_status, " +
                    "ifnull(total_elapsed_time, -1) as total_elapsed_time, " +
                    "date_part(epoch_millisecond, start_time) as start_ms " +
                    "from table(information_schema.query_history()) " +
                    "where query_tag = '" + queryTag + "' " +
                    "and date_part(epoch_millisecond, start_time) >= " + startupTimestamp + " " +
                    "and execution_status = 'SUCCESS' and query_type not like 'ALTER_SESSION' " +
                    "and query_text not like '%ycsb-metrics%' " +
                    "order by start_time";
            try {
                ResultSet rs = myConnection.createStatement().executeQuery(query);
                while(rs.next()) {
                    HashMap<String, ByteIterator> row = new HashMap<>();
                    row.put("query_tag", new StringByteIterator(rs.getString(1)));
                    row.put("query_text", new StringByteIterator(rs.getString(2)));
                    row.put("execution_status", new StringByteIterator(rs.getString(3)));
                    row.put("total_elapsed_time", new StringByteIterator(rs.getString(4)));
                    row.put("start_ms", new StringByteIterator(rs.getString(5)));
                    result.add(row);
                }
            } catch (SQLException sqle) {
                sqle.printStackTrace();
                System.err.println("could not query server side metrics: " + sqle.getMessage());
            }
            repetitions++;
        }
        if(result.size() < globalQueryCount) {
            System.err.println("could not gather enough responses. Expected: " + globalQueryCount + ", got: " + result.size());
        }
        result.forEach((row) -> System.err.println("\t\t metric: " + row.toString()));
        System.err.println("query, start_time, duration_ms");
        for(HashMap<String, ByteIterator> row : result) {
            String tag = row.get("query_tag").toString();
            String queryName = tag;
            String clients = "?";
            int separator = tag.indexOf("---");
            if(separator >= 0) {
                queryName = tag.substring(0, separator);
                clients = tag.substring(separator + 3).replace(" threads", "");
            }
            System.err.println("ServerSide-" + queryName + "-" + clients + "clients," +
                    row.get("start_ms").toString() + "," + row.get("total_elapsed_time").toString());
        }
    }

    @Override
    public final Status query(String table, String query, List<HashMap<String, ByteIterator>> result) {
        PreparedStatement pStatement = myStatements.get(query);
        try {
            if(pStatement == null) {
                String rawQuery = QueryRegistry.INSTANCE.getQuery(query);
                if(rawQuery == null) {
                    System.err.println("query " + query + " not found");
                    return Status.UNEXPECTED_STATE;
                }
                pStatement = myConnection.prepareStatement(rawQuery);
                myStatements.put(query, pStatement);
            }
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
            if(result.isEmpty()) {
                return Status.NOT_FOUND;
            }
            return Status.OK;
        } catch (SQLException sqle) {
            System.err.println("Exception occurred: " + sqle.toString());
        } finally {
            // this is not entirely correct, as queries may fail locally
            // and hence will never show up on the server side. Yet, we
            // ignore this for now as the probability of this happening is low.
            queryCount++;
        }
        return Status.ERROR;
    }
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
