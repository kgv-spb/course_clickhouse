-- Задание а,d - Найти жанры для каждого фильма 
-- результат запроса содержит все фильмы с первым (по алфавиту) жанром - если для фильма их несколько, если для фильма жанр не указан, то поле genre будет пустым
-- если в результате нужен не каждый фильм, а только фильмы, для которых есть жанр, то left any join заменить на inner any join
-- если в результате нужны все жанры для каждого фильма/каждого фильма у которого есть жанр, то заменить left any join на left outer join или inner join соответственно
select m.id, m.name, g.genre
from imdb.movies m
left any join imdb.genres g on g.movie_id = m.id and g.movie_id = 54326
limit 10

-- Задание b - Запросить все фильмы, у которых нет жанра (по умолчанию join_use_nulls = 0 поэтому условие movie_id = 0 )
select m.id, m.name, g.genre
from imdb.movies m
left outer join imdb.genres g on g.movie_id = m.id
where g.movie_id = 0 
limit 10

-- Задание c - Объединить каждую строку из таблицы “Фильмы” с каждой строкой из таблицы “Жанры”
select  m.id, m.name, g.*
from imdb.movies m
cross join imdb.genres g 
limit 10

-- Задание e - Найти всех актеров и актрис, снявшихся в фильме в 1935 году
select a.*
from imdb.roles r
inner join imdb.movies m on m.id = r.movie_id and m.year = 1935
right semi join imdb.actors a on a.id = r.actor_id
limit 10

-- Задание f - Запросить все фильмы, у которых нет жанра, через ANTI JOIN
select m.id, m.name, g.genre
from imdb.movies m
left anti join imdb.genres g on g.movie_id = m.id
limit 10

-- создание БД и заполнение данными
CREATE DATABASE imdb;

CREATE TABLE imdb.actors
(
	id         UInt32,
	first_name String,
	last_name  String,
	gender     FixedString(1)
) ENGINE = MergeTree ORDER BY (id, first_name, last_name, gender);

CREATE TABLE imdb.genres (
    movie_id UInt32,
    genre    String
) ENGINE = MergeTree ORDER BY (movie_id, genre);

CREATE TABLE imdb.movies (
    id   UInt32,
    name String,
    year UInt32,
    rank Float32 DEFAULT 0
) ENGINE = MergeTree ORDER BY (id, name, year);

CREATE TABLE imdb.roles (
    actor_id   UInt32,
    movie_id   UInt32,
    role       String,
    created_at DateTime DEFAULT now()
) ENGINE = MergeTree ORDER BY (actor_id, movie_id);

INSERT INTO imdb.actors
SELECT *
FROM s3('https://datasets-documentation.s3.eu-west-3.amazonaws.com/imdb/imdb_ijs_actors.tsv.gz','NOSIGN','TSVWithNames');

INSERT INTO imdb.genres
SELECT *
FROM s3('https://datasets-documentation.s3.eu-west-3.amazonaws.com/imdb/imdb_ijs_movies_genres.tsv.gz','NOSIGN','TSVWithNames');

INSERT INTO imdb.movies
SELECT *
FROM s3('https://datasets-documentation.s3.eu-west-3.amazonaws.com/imdb/imdb_ijs_movies.tsv.gz','NOSIGN','TSVWithNames')
SETTINGS 
    input_format_parallel_parsing = 0,
    input_format_tsv_empty_as_default = 1;

INSERT INTO imdb.roles(actor_id, movie_id, role)
SELECT actor_id, movie_id, role
FROM s3('https://datasets-documentation.s3.eu-west-3.amazonaws.com/imdb/imdb_ijs_roles.tsv.gz','NOSIGN','TSVWithNames');

