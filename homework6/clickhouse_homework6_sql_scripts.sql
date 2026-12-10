CREATE TABLE test_otus.transactions (
    transaction_id UInt32,
    user_id UInt32,
    product_id UInt32,
    quantity UInt8,
    price Float32,
    transaction_date Date
) ENGINE = MergeTree()
ORDER BY (transaction_id);

--заполняем таблицу сгенеренными данными
insert into test_otus.transactions (transaction_id, user_id, product_id, quantity, price, transaction_date)
	select number as transaction_id, 
	(mod(number,33)+1) as user_id, 
	(mod(number,40)+1) as product_id, 
	(mod(number,7)+1) as quantity, 
	((mod(number,40)+1)*3.1415) as price,
	makeDate(2026,11,(mod(number,29)+1)) as transaction_date
from numbers(100,100)

--задание 1 агрегатные функции
select sum(price*quantity) as all_amount
	,avg(price*quantity) as avg_amount
	,sum(quantity) as all_qty
	,count(distinct user_id) as uniq_user_qty
from test_otus.transactions

--задание 2 функции для работы с типами данных, выведем первые 10 записей
select formatDateTime(transaction_date, '%Y-%m-%d') as transaction_date_YYYYMMDD
	,toYear(transaction_date) as transaction_date_year
	,toMonth(transaction_date) as transaction_date_month
	,round(price) as rounded_price
	,toString(transaction_id) as transaction_id_str
from test_otus.transactions
limit 10

--задание 3 UDF, выведем первые 10 записей
create function transaction_amount as (price, quantity) -> price*quantity;
create function transaction_rank as (amount, rank_value) -> if(amount > rank_value, 'высокоценная', 'малоценная');

select transaction_id, 
	price, 
	quantity, 
	transaction_amount(price, quantity) as amount,
	transaction_rank(transaction_amount(price, quantity), 100) as rank_type
from test_otus.transactions
limit 10