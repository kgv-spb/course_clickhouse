-- создание таблицы
create table test_otus.hw7 (
	user_id UInt64,
	action String,
	expense UInt64
) ENGINE = MergeTree
order by (user_id);

-- созддание словаря
create dictionary dict_users (
	id UInt64,
	email String
)
primary key id
source(clickhouse(query 'select toUInt64(number) as id, concat(''user'',toString(number),''@example.com'') as email from numbers(1,10)')) 
layout(FLAT) 
lifetime(3600);

-- заполнение словаря
insert into test_otus.hw7 (user_id, action, expense)
select (number mod 9 + 1) as user_id
	,concat('action ',toString(number mod 7 + 1)) as action
	,round(number/10+1) as expense
from numbers(1,40);

-- запрос из таблицы
select user_id
,dictGet('dict_users', 'email', user_id) as user_email
,action
,expense
,sum(expense) over (partition by action order by user_id) as sum_expense
from test_otus.hw7
order by user_email;
