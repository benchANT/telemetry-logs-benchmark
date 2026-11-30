package site.ycsb;

import java.util.HashMap;
import java.util.List;

public interface AnalyticsDb {
    Status query(String table, String queryId, List<HashMap<String, ByteIterator>> result);
}
