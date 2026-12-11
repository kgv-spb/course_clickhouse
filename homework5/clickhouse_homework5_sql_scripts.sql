-- задача 1 - VersionedCollapsingMergeTree(Sign, Version) - тогда в результирующем наборе останется только строка без пары по UserID, Version
CREATE TABLE test_otus.tbl1
(
    UserID UInt64,
    PageViews UInt8,
    Duration UInt8,
    Sign Int8,
    Version UInt8
)
ENGINE = VersionedCollapsingMergeTree(Sign, Version)
ORDER BY UserID;

INSERT INTO test_otus.tbl1 VALUES (4324182021466249494, 5, 146, -1, 1);
INSERT INTO test_otus.tbl1 VALUES (4324182021466249494, 5, 146, 1, 1),(4324182021466249494, 6, 185, 1, 2);

-- задача 2 - SummingMergeTree(value), так как в результирпующем наборе value является суммой значений по key
CREATE TABLE test_otus.tbl2
(
    key UInt32,
    value UInt32
)
ENGINE = SummingMergeTree(value)
ORDER BY key;

INSERT INTO test_otus.tbl2 Values(1,1),(1,2),(2,1);

-- задача 3 - в этом случае, когда не указана версия, будет оставаться последняя вставленная строка для ключа сортировки
CREATE TABLE test_otus.tbl3
(
    `id` Int32,
    `status` String,
    `price` String,
    `comment` String
)
ENGINE = ReplacingMergeTree()
PRIMARY KEY (id)
ORDER BY (id, status);

INSERT INTO test_otus.tbl3 VALUES (23, 'success', '1000', 'Confirmed');
INSERT INTO test_otus.tbl3 VALUES (23, 'success', '2000', 'Cancelled');

-- задача 4 - AggregatingMergeTree - в этом случае для корректной вставки строки нужно использовать uniqState
CREATE TABLE test_otus.tbl4
(   CounterID UInt8,
    StartDate Date,
    UserID UInt64
) ENGINE = MergeTree
PARTITION BY toYYYYMM(StartDate) 
ORDER BY (CounterID, StartDate);

INSERT INTO test_otus.tbl4 VALUES(0, '2019-11-11', 1);
INSERT INTO test_otus.tbl4 VALUES(1, '2019-11-12', 1);

CREATE TABLE test_otus.tbl5
(   CounterID UInt8,
    StartDate Date,
    UserID AggregateFunction(uniq, UInt64)
) ENGINE = AggregatingMergeTree
PARTITION BY toYYYYMM(StartDate) 
ORDER BY (CounterID, StartDate);

INSERT INTO test_otus.tbl5
select CounterID, StartDate, uniqState(UserID)
from test_otus.tbl4
group by CounterID, StartDate;

-- задача 5 - CollapsingMergeTree(sign) - в результате останется строка без пары
CREATE TABLE test_otus.tbl6
(
    `id` Int32,
    `status` String,
    `price` String,
    `comment` String,
    `sign` Int8
)
ENGINE = CollapsingMergeTree(sign)
PRIMARY KEY (id)
ORDER BY (id, status);

INSERT INTO test_otus.tbl6 VALUES (23, 'success', '1000', 'Confirmed', 1);
INSERT INTO test_otus.tbl6 VALUES (23, 'success', '1000', 'Confirmed', -1), (23, 'success', '2000', 'Cancelled', 1);
