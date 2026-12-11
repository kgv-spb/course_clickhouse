-- Создайте новую базу данных и перейдите в неё.
create database test_otus;

-- Разработайте таблицу для бизнес-кейса "Меню ресторана"
create table test_otus.dishes ( dish_id UInt16,
	dish_code LowCardinality(String) comment 'код блюда',
	dish_name LowCardinality(String) comment 'название блюда',
	dish_category LowCardinality(String) comment 'категория блюда - закуски, супы, основные блюда и т.д.',
	dish_type LowCardinality(String) comment 'тип блюда - детское меню, постные блюда, бизнесс-ланч и т.д.',
	is_active bool comment 'флаг принадлежности к текущему меню ',
	start_date Nullable(Date) comment 'дата начала продаж',
	end_date Nullable(Date) comment 'дата окончания продаж',
	price decimal(7,2) comment 'стоимость блюда',
	special_price decimal(7,2) comment 'стоимость блюда для акций',
	cost decimal(7,2) comment 'себестоимость',
	is_vegan bool comment 'вегетарианское блюдо',
	is_hypoallergic bool comment 'блюдо для аллергиков: без меда, орехов, арахиса',
	weight Nullable(UInt16) comment 'вес блюда') 
engine = MergeTree
partition by dish_category
order by dish_id;

-- Протестируйте выполнение операций CRUD на созданной таблице.
insert into test_otus.dishes ( dish_id,
	dish_code,
	dish_name,
	dish_category,
	dish_type,
	is_active,
	price,
	special_price,
	cost,
	is_vegan,
	is_hypoallergic,
	weight)
select number as dish_id,
	concat('dish', toString(number)) as dish_code,
	concat('блюдо ', toString(number)) as dish_name,
	concat('category ',mod(number,7)+1) as dish_category,
	concat('type ',mod(number,4)+1) as dish_type,
	(mod(number,2)+1) as is_active,
	round((mod(number,11)+1)*3.14, 2) as price,
	round((mod(number,11)+1)*2.7, 2) as special_price,
	(mod(number,11)+1)*2 as cost,
	mod(number,2) as is_vegan,
	mod(number,2)+1 as is_hypoallergic,
	(mod(number,17)+1)*25 as weight
from numbers(1,10000);


-- update таблицы
alter table test_otus.dishes
update special_price = special_price*1.2
where is_active = 1
SETTINGS mutations_sync = 1;

-- удаление записи
alter table test_otus.dishes
delete where dish_id = 10000
SETTINGS mutations_sync = 1;

-- добавление полей
alter table test_otus.dishes
add column is_lactose_free	 bool default 0,
add column energy_value Nullable(UInt16);

-- удаление полей
alter table test_otus.dishes
drop column dish_code,
drop column special_price,
drop column is_vegan;


-- работа с партициями 
-- активные партиции
SELECT table,
    partition,
    partition_id,
    name AS part_name,
    rows,
    active
FROM system.parts
WHERE table = 'dishes' AND active = 1
ORDER BY table, partition;

-- отключенные партиции
select database, table, partition_id from system.detached_parts where table = 'dishes';

alter table test_otus.dishes detach partition 'category 7';

alter table test_otus.dishes attach partition 'category 7';

alter table test_otus.dishes drop partition 'category 7';

insert into test_otus.dishes ( dish_id,
	dish_name,
	dish_category,
	dish_type,
	is_active,
	price,
	cost,
	is_hypoallergic,
	weight)
select number as dish_id,
	concat('блюдо ', toString(number)) as dish_name,
	'category 8' as dish_category,
	concat('type ',mod(number,4)+1) as dish_type,
	(mod(number,2)+1) as is_active,
	round((mod(number,11)+1)*3.14, 2) as price,
	(mod(number,11)+1)*2 as cost,
	mod(number,2)+1 as is_hypoallergic,
	(mod(number,17)+1)*25 as weight
from numbers(10001,100);

-- создаем и заполняем таблицу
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
