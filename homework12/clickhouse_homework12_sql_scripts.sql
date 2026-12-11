-- Создайте пользователя jhon с паролем «qwerty»
create user if not exists jhon IDENTIFIED WITH plaintext_password BY 'qwerty';

-- Создайте роль devs
create role if not exists devs;

-- Выдайте роли devs права на SELECT на любую таблицу
grant select on test_otus.uk_price_paid to devs;

--Выдайте роль devs пользователю jhon
grant devs to jhon;

--Предоставьте результаты SELECT из system-таблиц, соответствующих созданным сущностям
-- пользователь
select id, name, auth_type, default_roles_list, default_database
from system.users
where name = 'jhon';

-- роль
select *
from system.roles
where name = 'devs';

-- права роли
select *
from system.grants
where role_name = 'devs';

--роль выдана пользователю
select *
from system.role_grants
where granted_role_name = 'devs';