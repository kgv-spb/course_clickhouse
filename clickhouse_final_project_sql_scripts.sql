-- Создание БД источника 
create database src_stocks

-- Создание таблицы остатков в БД источника
create table src_stocks.src_stocks (
period							Date comment 'Период - дата остатка',
quantity 						Int32 comment 'Количестко товара (шт)',
barcode 						Nullable(String) comment 'штрихкод',
nomenclature 					UUID comment 'id из 1С справочника номенклатуры',
nomenclature_artikul 			Nullable(String) comment 'артиркул товара',
nomenclature_name 				Nullable(String) comment 'название',
nomenclature_brand 				LowCardinality(String) comment 'марка',
nomenclature_collection 		LowCardinality(String) comment 'коллекция',
nomenclature_collection_month 	LowCardinality(String) comment 'Дата старта коллекции',
sizes_code 						Int8 comment 'код размера из размерного ряда',
sizes_name 						LowCardinality(String) comment 'наименование размера',
colours_code 					Int16 comment 'код цвета',
colours_name 					LowCardinality(String) comment 'наименование цвета',
heights_code 					LowCardinality(String) comment 'код роста',
storages 						UUID comment 'id магазина/склада из справочника складов',
storages_name 					LowCardinality(String) comment 'Наименование склада',
price 							Decimal(15,2) comment 'Стоимость 1 единицы товара',
refresh_date 					DateTime comment 'Дата последнего обновления'
) ENGINE = MergeTree
partition by toYYYYMM(period)
order by (period,storages,nomenclature,colours_code,sizes_code,heights_code)
settings index_granularity = 8192

--Заполнение таблицы сгенеренными данными
insert into src_stocks.src_stocks (
period,
quantity,
barcode,
nomenclature,
nomenclature_artikul,
nomenclature_name,
nomenclature_brand,
nomenclature_collection,
nomenclature_collection_month,
sizes_code,
sizes_name,
colours_code,
colours_name,
heights_code,
storages,
storages_name,
price,
refresh_date) 
SELECT 
makeDate(2026,11,(mod(number,29)+1)) as period
,(mod(number,20)+1) as quantity
,concat(12345678,(mod(number,100)+100)) as barcode
,reinterpretAsUUID(reverse(MD5(toString(mod(number,10))))) as nomenclature
,concat('art',mod(number,10)+1) as nomenclature_artikul
,concat('товар ',mod(number,10)+1) as nomenclature_name
,'test' as nomenclature_brand
,concat('collection ',(mod(number,5)+1)) as nomenclature_collection
,toString(mod(number,5)+1) as nomenclature_collection_month
,(mod(number,5)+1) as sizes_code
,concat('size ', (mod(number,5)+1)) as sizes_name
,(mod(number,5)+1) as colours_code
,concat('colour ', (mod(number,5)+1)) as colours_name
,(mod(number,3)+1) as heights_code
,reinterpretAsUUID(reverse(MD5(toString(mod(number,3))))) as storages
,concat('storage ', (mod(number,3)+1)) as storages_name
,mod(number,100) as price
,now() as refresh_date 
from numbers(100000,100000)



-- Создание БД приемника 
create database dst_stocks

-- создание коллекции с подключением, при изменении параметров подключение нужно пересоздавать
create named collection if not exists remote_src as host='89.169.150.11', user='default'


-- Создание таблицы остатков в БД приемника - для проекта таблицы источника и приемника упрощены
-- Для таблицы приемника выбран engine = ReplacingMergeTree, так как данные могут быть перегружены за уже прошедшие периоды, и самая последняя версия
-- В реальных условиях штрихкод может быть не заполнен, поэтому уникальность остатка выбирается по сочетанию дата-склад-номенклатура-цвет-размер-рост
create table dst_stocks.temp_stocks (
period Date comment 'Период - дата остатка',
quantity Int32 comment 'Количестко товара (шт)',
barcode Nullable(String) comment 'штрихкод',
nomenclature UUID comment 'id из 1С справочника номенклатуры',
nomenclature_artikul Nullable(String) comment 'артиркул товара',
nomenclature_name Nullable(String) comment 'название',
nomenclature_brand LowCardinality(String) comment 'марка',
nomenclature_collection LowCardinality(String) comment 'коллекция',
nomenclature_collection_month LowCardinality(String) comment 'Дата старта коллекции',
sizes_code Int8 comment 'код размера из размерного ряда',
sizes_name LowCardinality(String) comment 'наименование размера',
colours_code Int16 comment 'код цвета',
colours_name LowCardinality(String) comment 'наименование цвета',
heights_code LowCardinality(String) comment 'код роста',
storages UUID comment 'id магазина/склада из справочника складов',
storages_name LowCardinality(String) comment 'Наименование склада',
price Decimal(15,2) comment 'Стоимость 1 единицы товара',
refresh_date DateTime comment 'Дата последнего обновления'  ) 
engine = ReplacingMergeTree(refresh_date) 
partition by toYYYYMM(period) 
order by (period,storages,nomenclature,colours_code,sizes_code,heights_code) 
settings index_granularity = 8192