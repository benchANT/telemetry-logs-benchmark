package site.ycsb.workloads;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Properties;
import java.util.function.Supplier;

import site.ycsb.AnalyticsDb;
import site.ycsb.ByteIterator;
import site.ycsb.Client;
import site.ycsb.DB;
import site.ycsb.QueryRegistry;
import site.ycsb.Workload;
import site.ycsb.WorkloadException;
import site.ycsb.generator.DiscreteGenerator;

public final class AnalyticsQueryWorkload extends Workload {

    public static final int MAX_NUM_QUERIES = 19;
    private static final int MAX_QUERY_DIGITS = computeDigits(MAX_NUM_QUERIES);
    /**
     * The query ids to use for this benchmark run.
     */
    public static final String TABLENAME_PROPERTY = "table";

    /**
     * The default name of the database table to run queries against.
     */
    public static final String TABLENAME_PROPERTY_DEFAULT = "usertable";

    /**
     * The default name of the database table to run queries against.
     */
    public static final String ANALYTICS_QUERY_NUMBER_PROPERTY = "analytics.queryid";
    public static final String ANALYTICS_QUERY_NUMBER_PROPERTY_DEFAULT = "1";

    public static final String ANALYTICS_QUERY_SEARCH_PREFIX_PROPERTY = "analytics.searchprefix";
    public static final String ANALYTICS_QUERY_SEARCH_PREFIX_PROPERTY_DEFAULT = "";

    static class MySupplier implements Supplier<Integer> {
        @Override
        public Integer get() {
            return 1;
        }
    }

    private final ThreadLocal<Integer> iterationCounter = ThreadLocal.withInitial(new MySupplier());
    protected String table;
    protected DiscreteGenerator querychooser;
    protected String theQueryId = null;

    @Override
    public boolean doInsert(DB db, Object threadstate) {
        throw new IllegalStateException("doInsert is not supported for AnalyticsQueryWorkload");
    }

    private static int computeDigits(int a) {
        int digits = 0;
        int tmp = Math.abs(a);
        while(tmp > 9) {
            digits = digits + 1;
            tmp = tmp / 10;
        }
        return digits + 1;
    }

    private static String getPaddedQueryId(int value, int maxDigits) {
        final int myDigits = computeDigits(value);
        StringBuilder b = new StringBuilder();
        for(int j = myDigits; j < maxDigits; j++) {
            b.append("0");
        }
        b.append(value);
        return "query" + b.toString();
    }

    private void initQueries(Properties p) throws IOException {
        String searchPrefix = p.getProperty(ANALYTICS_QUERY_SEARCH_PREFIX_PROPERTY);
        for(int i = 1; i <= MAX_NUM_QUERIES; i++) {
            String key = getPaddedQueryId(i, MAX_QUERY_DIGITS);
            String path = searchPrefix == null
                ? key
                : searchPrefix + "/" + key;
            System.err.println("searching for resource " + path);
            InputStream s = this.getClass().getClassLoader().getResourceAsStream(path);
            if(s == null) {
                // System.err.println("resource " + key + " was not found");
                continue;
            }
            BufferedReader br = new BufferedReader(new InputStreamReader(s));
            StringBuilder b = new StringBuilder();
            while(true) {
                String line = br.readLine();
                if(line == null) {
                    break;
                }
                b.append(line).append("\n");
            }
            // System.err.println("adding query: " + key + " --- " + b.toString());
            QueryRegistry.INSTANCE.addQuery(key, b.toString());
        }
    }

    /* private static DiscreteGenerator initOperationChooser() {
        DiscreteGenerator querychooser = new DiscreteGenerator();
        for(int i = 1; i <= MAX_NUM_QUERIES; i++) {
            String key = getPaddedQueryId(i, MAX_QUERY_DIGITS);
            System.err.println("Adding query as option: " + key);
            querychooser.addValue(1, key);
        }
        return querychooser;
    } */

    @Override
    public void init(Properties p) throws WorkloadException {
        System.err.println("Initializing AnalyticsQueryWorkload");
        table = p.getProperty(CoreWorkload.TABLENAME_PROPERTY, CoreWorkload.TABLENAME_PROPERTY_DEFAULT);
        long threadcount = Integer.parseInt(p.getProperty(Client.THREAD_COUNT_PROPERTY, "1"));
        long opcount = Long.parseLong(p.getProperty(Client.OPERATION_COUNT_PROPERTY, "0"));
        if(threadcount > opcount) {
            System.err.println("more threads than operations. this is not useful. aborting.");
            System.exit(-1);
        } else if((opcount % threadcount) != 0) {
            System.err.println("WARNING: operationcount is not a multiple of threadcount. may lead to unequal repetitions per thread.");
        }
        System.err.println("running " + (opcount / threadcount) + " iterations per thread");
        /* intialize queries */
        try {
            initQueries(p);
        } catch(IOException e) {
            throw new WorkloadException(e);
        }
        int queryid = Integer.parseInt(p.getProperty(ANALYTICS_QUERY_NUMBER_PROPERTY, ANALYTICS_QUERY_NUMBER_PROPERTY_DEFAULT));
        if(queryid < 1 || queryid > MAX_NUM_QUERIES) {
            System.err.println("queryid '" + queryid + "' is invalid. Max ID is " + MAX_NUM_QUERIES);
        } else {
            System.err.println("queryid: " + queryid);
        }
        theQueryId = getPaddedQueryId(queryid, MAX_QUERY_DIGITS);
        String query = QueryRegistry.INSTANCE.getQuery(theQueryId);
        if(query == null) {
            System.err.println("query for queryid " + theQueryId + " not found. Aborting.");
            System.exit(-1);
        } else {
            System.err.println("query for queryid: " + query);
        }
        p.setProperty(ANALYTICS_QUERY_NUMBER_PROPERTY, theQueryId);
        // initilize order in which queries are run
        // as of now, we only support randomly picking
        // a query
        // querychooser = initOperationChooser();
    }

    private String pickQuery() {
        // return querychooser.nextString();
        return theQueryId;
    }

    @Override
    public boolean doTransaction(DB db, Object threadstate) {
        Integer iteration = iterationCounter.get();
        AnalyticsDb adb = (AnalyticsDb) db;
        String query = pickQuery();
        List<HashMap<String, ByteIterator>> result = new ArrayList<>();
        adb.query(table, query, result);
        iterationCounter.set(iteration + 1);
        return true;
    }
}
