/*
На наборе (100000 записей о 50 продуктах ) запросы к материализованному представлению и проекции незначительно отличаются по времени (2 и 3 милисекунды) в пользу мат.представления. 
Предполагаю, что причина в малом количестве строк, которое содержит мат.представление.
*/

-- создаем таблицу
create table test_otus.sales (
id UInt32,
product_id UInt32,
quantity UInt32,
price Float32,
sale_date DateTime,
)
ENGINE = MergeTree
order by (id);

-- создаем проекцию
alter table test_otus.sales add projection sales_projection (
select product_id, sum(quantity) as product_qty, round(sum(quantity*price), 2) as product_sales
group by product_id
)

-- создаем материализованное представление
create materialized view test_otus.sales_mv
engine = SummingMergeTree
order by product_id
as
select product_id, sum(quantity) as total_quantity, round(sum(quantity*price), 2) as total_sales
from test_otus.sales
group by product_id;


-- заполняем данными
insert into test_otus.sales (id, product_id, quantity, price, sale_date)
select number as id,(mod(number,50) +1) as product_id,(mod(number,7) +1) as quantity,round((mod(number,50) +1)*3.14, 2) as price,makeDate(2026,11,(mod(number,29)+1)) as sale_date 
from numbers(1,100000);

-- запрос, который извлекает данные из проекции sales_projection
select product_id, sum(quantity) as product_qty, round(sum(quantity*price), 2) as product_sales
from test_otus.sales
group by product_id
SETTINGS force_optimize_projection_name = 'sales_projection';

-- запрос, который извлекает данные из материализованного представления sales_mv
select product_id, total_quantity, total_sales
from test_otus.sales_mv


