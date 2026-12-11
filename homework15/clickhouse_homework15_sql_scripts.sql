/*Возьмите любой демонстрационный DATASET: https://clickhouse.com/docs/en/getting-started/example-datasets.
Выполните два запроса:
Один с условием WHERE, не использующим первичный ключ (например, с фильтрацией по другому столбцу).
Другой с условием WHERE, использующим первичный ключ (например, с фильтрацией по столбцу, являющемуся PK).
Сравните текстовые логи запросов. Выделите строки, относящиеся к пробегу основного индекса в логах запросов.
Используйте команду EXPLAIN для анализа выполнения запросов, покажите использование индекса в выводе.*/

-- создаем и заполняем таблицу
CREATE TABLE test_otus.uk_price_paid
(
  price UInt32,
  date Date,
  postcode1 LowCardinality(String),
  postcode2 LowCardinality(String),
  type Enum8('terraced' = 1, 'semi-detached' = 2, 'detached' = 3, 'flat' = 4, 'other' = 0),
  is_new UInt8,
  duration Enum8('freehold' = 1, 'leasehold' = 2, 'unknown' = 0),
  addr1 String,
  addr2 String,
  street LowCardinality(String),
  locality LowCardinality(String),
  town LowCardinality(String),
  district LowCardinality(String),
  county LowCardinality(String)
)
ENGINE = MergeTree
ORDER BY (postcode1, postcode2, addr1, addr2);

INSERT INTO test_otus.uk_price_paid
SELECT
  toUInt32(price_string) AS price,
  parseDateTimeBestEffortUS(time) AS date,
  splitByChar(' ', postcode)[1] AS postcode1,
  splitByChar(' ', postcode)[2] AS postcode2,
  transform(a, ['T', 'S', 'D', 'F', 'O'], ['terraced', 'semi-detached', 'detached', 'flat', 'other']) AS type,
  b = 'Y' AS is_new,
  transform(c, ['F', 'L', 'U'], ['freehold', 'leasehold', 'unknown']) AS duration,
  addr1,
  addr2,
  street,
  locality,
  town,
  district,
  county
FROM url('http://prod1.publicdata.landregistry.gov.uk.s3-website-eu-west-1.amazonaws.com/pp-complete.csv','CSV','uuid_string String,price_string String,time String,postcode String,a String,b String,c String,addr1 String,addr2 String,street String,locality String,town String,district String,county String,d String,e String') SETTINGS max_http_get_redirects=10;

-- запрос 1 - с условием WHERE, не использующим первичный ключ (например, с фильтрацией по другому столбцу).
-- в логе и в результате EXPLAIN видно что фильтра по PK не произошло
SELECT
    town,
    count(*)
FROM test_otus.uk_price_paid
WHERE town IN ('HOLT', 'FILEY', 'WIGAN')
GROUP BY town
SETTINGS send_logs_level = 'trace'

-- лог 1 
[clickhouse-node] 2026.12.11 15:23:03.594889 [ 904 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Debug> executeQuery: (from [::1]:53586) (query 1, line 1) select town, count(*) from test_otus.uk_price_paid where town in ('HOLT','FILEY','WIGAN') group by town SETTINGS send_logs_level = ‘trace’ (stage: Complete)
[clickhouse-node] 2026.12.11 15:23:03.595579 [ 904 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Trace> Planner: Query to stage Complete
[clickhouse-node] 2026.12.11 15:23:03.595755 [ 904 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Trace> Planner: Query from stage FetchColumns to stage Complete
[clickhouse-node] 2026.12.11 15:23:03.595938 [ 904 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Trace> Aggregator: Adjusting memory limit before external aggregation with 6.43 GiB (ratio: 0.500, available system memory: 12.86 GiB)
[clickhouse-node] 2026.12.11 15:23:03.596363 [ 904 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Trace> QueryPlanOptimizePrewhere: The min valid primary key position for moving to the tail of PREWHERE is -1
[clickhouse-node] 2026.12.11 15:23:03.596490 [ 904 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Trace> IInterpreterUnionOrSelectQuery: The analyzer is enabled, but the old interpreter is used. It can be a bug, please report it. Will disable 'allow_experimental_analyzer' setting (for query: SELECT min(postcode1), max(postcode1), count() SETTINGS aggregate_functions_null_for_empty = false, transform_null_in = false, legacy_column_name_of_tuple_literal = false)
[clickhouse-node] 2026.12.11 15:23:03.596893 [ 904 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Trace> test_otus.uk_price_paid (a3f7da74-9193-4a35-ba62-dc53cd5f0035) (SelectExecutor): Independent aggregation by partitions won't be used because there are too few of them: 1. You can set force_aggregate_partitions_independently to suppress this check

-->Работа с РК -- 
[clickhouse-node] 2026.12.11 15:23:03.596934 [ 904 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Debug> test_otus.uk_price_paid (a3f7da74-9193-4a35-ba62-dc53cd5f0035) (SelectExecutor): Key condition: unknown
[clickhouse-node] 2026.12.11 15:23:03.597001 [ 904 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Debug> test_otus.uk_price_paid (a3f7da74-9193-4a35-ba62-dc53cd5f0035) (SelectExecutor): Query condition cache has dropped 0/3883 granules for WHERE condition in(town, __set_LowCardinality(String)_8517707781643621990_11543958132139089620).
[clickhouse-node] 2026.12.11 15:23:03.597024 [ 904 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Trace> test_otus.uk_price_paid (a3f7da74-9193-4a35-ba62-dc53cd5f0035) (SelectExecutor): Filtering marks by primary and secondary keys
[clickhouse-node] 2026.12.11 15:23:03.597242 [ 904 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Debug> test_otus.uk_price_paid (a3f7da74-9193-4a35-ba62-dc53cd5f0035) (SelectExecutor): PK index has dropped 0/3883 granules, it took 0ms across 3 threads.
[clickhouse-node] 2026.12.11 15:23:03.597292 [ 904 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Debug> test_otus.uk_price_paid (a3f7da74-9193-4a35-ba62-dc53cd5f0035) (SelectExecutor): Selected 3/3 parts by partition key, 3 parts by primary key, 3883/3883 marks by primary key, 3883 marks to read from 3 ranges
-->окончание (3883/3883 marks by primary key) --

[clickhouse-node] 2026.12.11 15:23:03.597313 [ 904 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Trace> test_otus.uk_price_paid (a3f7da74-9193-4a35-ba62-dc53cd5f0035) (SelectExecutor): Spreading mark ranges among streams (default reading)
[clickhouse-node] 2026.12.11 15:23:03.597374 [ 904 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Debug> test_otus.uk_price_paid (a3f7da74-9193-4a35-ba62-dc53cd5f0035) (SelectExecutor): Reading approx. 31791593 rows with 4 streams
[clickhouse-node] 2026.12.11 15:23:03.597533 [ 904 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Trace> AggregatingStep: Adaptive aggregation is not engaged: a key is LowCardinality or Nullable
[clickhouse-node] 2026.12.11 15:23:03.599072 [ 1073 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Trace> AggregatingTransform: Aggregating
[clickhouse-node] 2026.12.11 15:23:03.599099 [ 1073 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Trace> Aggregator: Aggregation method: low_cardinality_key_string
[clickhouse-node] 2026.12.11 15:23:03.622095 [ 1153 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Trace> AggregatingTransform: Aggregating
[clickhouse-node] 2026.12.11 15:23:03.622130 [ 1153 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Trace> Aggregator: Aggregation method: low_cardinality_key_string
[clickhouse-node] 2026.12.11 15:23:03.631457 [ 1074 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Trace> AggregatingTransform: Aggregating
[clickhouse-node] 2026.12.11 15:23:03.631481 [ 1074 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Trace> Aggregator: Aggregation method: low_cardinality_key_string
[clickhouse-node] 2026.12.11 15:23:03.632417 [ 1153 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Trace> AggregatingTransform: Aggregated. 12924 to 2 rows (from 25.24 KiB) in 0.035 sec. (371043.729 rows/sec., 724.69 KiB/sec.)
[clickhouse-node] 2026.12.11 15:23:03.632572 [ 1155 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Trace> AggregatingTransform: Aggregated. 0 to 0 rows (from 0.00 B) in 0.035 sec. (0.000 rows/sec., 0.00 B/sec.)
[clickhouse-node] 2026.12.11 15:23:03.633104 [ 1073 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Trace> AggregatingTransform: Aggregated. 11042 to 3 rows (from 21.57 KiB) in 0.036 sec. (310780.506 rows/sec., 606.99 KiB/sec.)
[clickhouse-node] 2026.12.11 15:23:03.633253 [ 1074 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Trace> AggregatingTransform: Aggregated. 103006 to 1 rows (from 201.18 KiB) in 0.036 sec. (2887691.249 rows/sec., 5.51 MiB/sec.)
[clickhouse-node] 2026.12.11 15:23:03.633264 [ 1074 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Trace> Aggregator: Merging aggregated data
[clickhouse-node] 2026.12.11 15:23:03.633277 [ 1074 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Trace> HashTablesStatistics: Statistics updated for key=13444851508191014906: sum_of_sizes=6, median_size=2, adaptive_staging_repeat_dominated=false
[clickhouse-node] 2026.12.11 15:23:03.634842 [ 904 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Debug> executeQuery: Read 31791593 rows, 60.64 MiB in 0.040 sec., 792847348.995 rows/sec., 1.48 GiB/sec.
[clickhouse-node] 2026.12.11 15:23:03.634925 [ 904 ] {6a3a3fd3-3c64-4778-b492-02c4525e2019} <Debug> MemoryTracker: Query peak memory usage: 762.02 KiB.

-- запрос 2 - с условием WHERE, использующим первичный ключ (например, с фильтрацией по столбцу, являющемуся PK).
-- в логе и в результате EXPLAIN видно что был фильтр по PK - Keys:  postcode1  Condition: (postcode1 in 3-element set)
SELECT
    postcode1,
    count(*)
FROM test_otus.uk_price_paid
WHERE postcode1 IN ('NE6', 'CR0', 'EN5')
GROUP BY postcode1
SETTINGS send_logs_level = 'trace'

-- лог 2
[clickhouse-node] 2026.12.11 15:18:17.863880 [ 904 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Debug> executeQuery: (from [::1]:53586) (query 1, line 1) select postcode1, count(*) from test_otus.uk_price_paid where postcode1 in ('NE6','CR0','EN5') group by postcode1 SETTINGS send_logs_level = ‘trace’ (stage: Complete)
[clickhouse-node] 2026.12.11 15:18:17.864495 [ 904 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> Planner: Query to stage Complete
[clickhouse-node] 2026.12.11 15:18:17.864625 [ 904 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> Planner: Query from stage FetchColumns to stage Complete
[clickhouse-node] 2026.12.11 15:18:17.864783 [ 904 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> Aggregator: Adjusting memory limit before external aggregation with 6.44 GiB (ratio: 0.500, available system memory: 12.88 GiB)
[clickhouse-node] 2026.12.11 15:18:17.865088 [ 904 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> QueryPlanOptimizePrewhere: The min valid primary key position for moving to the tail of PREWHERE is -1
[clickhouse-node] 2026.12.11 15:18:17.865180 [ 904 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> IInterpreterUnionOrSelectQuery: The analyzer is enabled, but the old interpreter is used. It can be a bug, please report it. Will disable 'allow_experimental_analyzer' setting (for query: SELECT min(postcode1), max(postcode1), count() SETTINGS aggregate_functions_null_for_empty = false, transform_null_in = false, legacy_column_name_of_tuple_literal = false)
[clickhouse-node] 2026.12.11 15:18:17.865428 [ 904 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> test_otus.uk_price_paid (a3f7da74-9193-4a35-ba62-dc53cd5f0035) (SelectExecutor): Independent aggregation by partitions won't be used because there are too few of them: 1. You can set force_aggregate_partitions_independently to suppress this check

-->Работа с РК -- 
[clickhouse-node] 2026.12.11 15:18:17.865461 [ 904 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Debug> test_otus.uk_price_paid (a3f7da74-9193-4a35-ba62-dc53cd5f0035) (SelectExecutor): Key condition: (column 0 in 3-element set)
[clickhouse-node] 2026.12.11 15:18:17.865520 [ 904 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Debug> test_otus.uk_price_paid (a3f7da74-9193-4a35-ba62-dc53cd5f0035) (SelectExecutor): Query condition cache has dropped 3861/3883 granules for WHERE condition in(postcode1, __set_LowCardinality(String)_1840209254484544083_11899006983026723766).
[clickhouse-node] 2026.12.11 15:18:17.865534 [ 904 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> test_otus.uk_price_paid (a3f7da74-9193-4a35-ba62-dc53cd5f0035) (SelectExecutor): Filtering marks by primary and secondary keys
[clickhouse-node] 2026.12.11 15:18:17.865686 [ 1073 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> test_otus.uk_price_paid (a3f7da74-9193-4a35-ba62-dc53cd5f0035) (SelectExecutor): Used generic exclusion search over index for part all_29_29_0 with 3 steps
[clickhouse-node] 2026.12.11 15:18:17.865714 [ 1074 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> test_otus.uk_price_paid (a3f7da74-9193-4a35-ba62-dc53cd5f0035) (SelectExecutor): Used generic exclusion search over index for part all_30_30_0 with 3 steps
[clickhouse-node] 2026.12.11 15:18:17.865725 [ 1155 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> test_otus.uk_price_paid (a3f7da74-9193-4a35-ba62-dc53cd5f0035) (SelectExecutor): Used generic exclusion search over index for part all_1_28_2 with 18 steps
[clickhouse-node] 2026.12.11 15:18:17.865819 [ 904 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Debug> test_otus.uk_price_paid (a3f7da74-9193-4a35-ba62-dc53cd5f0035) (SelectExecutor): PK index has dropped 0/22 granules, it took 0ms across 3 threads.
[clickhouse-node] 2026.12.11 15:18:17.865854 [ 904 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Debug> test_otus.uk_price_paid (a3f7da74-9193-4a35-ba62-dc53cd5f0035) (SelectExecutor): Selected 3/3 parts by partition key, 3 parts by primary key, 22/3883 marks by primary key, 22 marks to read from 9 ranges
-->окончание (22/3883 marks by primary key) -- 

[clickhouse-node] 2026.12.11 15:18:17.865875 [ 904 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> test_otus.uk_price_paid (a3f7da74-9193-4a35-ba62-dc53cd5f0035) (SelectExecutor): Spreading mark ranges among streams (default reading)
[clickhouse-node] 2026.12.11 15:18:17.865933 [ 904 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Debug> test_otus.uk_price_paid (a3f7da74-9193-4a35-ba62-dc53cd5f0035) (SelectExecutor): Reading approx. 180224 rows with 3 streams
[clickhouse-node] 2026.12.11 15:18:17.866066 [ 904 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> HashTablesStatistics: An entry for key=1616904674145821836 found in cache: sum_of_sizes=9, median_size=3, adaptive_staging_repeat_dominated=false
[clickhouse-node] 2026.12.11 15:18:17.866080 [ 904 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> AggregatingStep: Adaptive aggregation is not engaged: a key is LowCardinality or Nullable
[clickhouse-node] 2026.12.11 15:18:17.867052 [ 1074 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> AggregatingTransform: Aggregating
[clickhouse-node] 2026.12.11 15:18:17.867072 [ 1074 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> HashTablesStatistics: An entry for key=1616904674145821836 found in cache: sum_of_sizes=9, median_size=3, adaptive_staging_repeat_dominated=false
[clickhouse-node] 2026.12.11 15:18:17.867092 [ 1074 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> Aggregator: Aggregation method: low_cardinality_key_string
[clickhouse-node] 2026.12.11 15:18:17.867113 [ 1153 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> AggregatingTransform: Aggregating
[clickhouse-node] 2026.12.11 15:18:17.867113 [ 1073 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> AggregatingTransform: Aggregating
[clickhouse-node] 2026.12.11 15:18:17.867134 [ 1153 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> HashTablesStatistics: An entry for key=1616904674145821836 found in cache: sum_of_sizes=9, median_size=3, adaptive_staging_repeat_dominated=false
[clickhouse-node] 2026.12.11 15:18:17.867140 [ 1073 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> HashTablesStatistics: An entry for key=1616904674145821836 found in cache: sum_of_sizes=9, median_size=3, adaptive_staging_repeat_dominated=false
[clickhouse-node] 2026.12.11 15:18:17.867156 [ 1153 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> Aggregator: Aggregation method: low_cardinality_key_string
[clickhouse-node] 2026.12.11 15:18:17.867161 [ 1073 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> Aggregator: Aggregation method: low_cardinality_key_string
[clickhouse-node] 2026.12.11 15:18:17.867357 [ 1073 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> AggregatingTransform: Aggregated. 3388 to 3 rows (from 6.62 KiB) in 0.001 sec. (2764234.010 rows/sec., 5.27 MiB/sec.)
[clickhouse-node] 2026.12.11 15:18:17.867357 [ 1153 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> AggregatingTransform: Aggregated. 1694 to 3 rows (from 3.31 KiB) in 0.001 sec. (1388786.411 rows/sec., 2.65 MiB/sec.)
[clickhouse-node] 2026.12.11 15:18:17.868290 [ 1074 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> AggregatingTransform: Aggregated. 112087 to 3 rows (from 218.92 KiB) in 0.002 sec. (51771473.335 rows/sec., 98.75 MiB/sec.)
[clickhouse-node] 2026.12.11 15:18:17.868303 [ 1074 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> Aggregator: Merging aggregated data
[clickhouse-node] 2026.12.11 15:18:17.868315 [ 1074 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Trace> HashTablesStatistics: An entry for key=1616904674145821836 found in cache: sum_of_sizes=9, median_size=3, adaptive_staging_repeat_dominated=false
[clickhouse-node] 2026.12.11 15:18:17.869025 [ 904 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Debug> executeQuery: Read 180224 rows, 352.00 KiB in 0.005 sec., 34393893.130 rows/sec., 65.60 MiB/sec.
[clickhouse-node] 2026.12.11 15:18:17.869079 [ 904 ] {589c4319-cc05-409d-8724-d3d870f38d7d} <Debug> MemoryTracker: Query peak memory usage: 839.46 KiB.

