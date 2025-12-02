-- Источник: OLTP-система (PostgreSQL)
-- Таблицы клиентов — имитация SCD1 и SCD2

-- Текущее состояние (SCD1: перезапись)
create table if not exists dev.clients (
    id int4 not null primary key,
    fullname text,
    birthplace text,
    phone_number text,
    email text,
    birthdate date,
    gender text
);

-- История изменений (имитация SCD2: каждая версия — отдельная строка)
create table if not exists dev.clients_history (
    id int4 not null,
    fullname text,
    birthplace text,
    phone_number text,
    email text,
    birthdate date,
    gender text,
    changedate timestamp not null default current_timestamp
);

-- Наполнение тестовыми данными (для демонстрации)
insert into dev.clients
select 1, 'Иванов Иван Иванович', 'Россия, г.Москва', '+79161234567', 'iii@mail.ru', '1956-05-24'::date, 'М'
union all
select 2, 'Петров Пётр Петрович', 'Россия, г.Рязань', '+79167654321', 'ppp@gmail.ru', '1975-10-22'::date, 'М'
union all
select 3, 'Жмышенко Валерий Альбертович', 'Россия, г.Саратов', '88005553535', 'jmih@post.ru', '1989-09-13'::date, 'М';

-- Исторические версии
insert into dev.clients_history
select 1, 'Иванов Иван Иванович', 'Россия, г.Москва', '+79161234567', 'iii24@mail.ru', '1956-05-24'::date, 'М', current_timestamp - interval '1 day'
union all
select 2, 'Петров Пётр Петрович', 'Россия, г.Рязань', '+79197654321', 'ppp@gmail.ru', '1975-10-22'::date, 'М', current_timestamp - interval '1 month'
union all
select 3, 'Жмышенко Валерий Альбертович', 'Россия, г.Самара', '88005553535', 'jmih@post.ru', '1989-09-13'::date, 'М', current_timestamp - interval '1 year';

-- Актуальные версии в историю (для полноты)
insert into dev.clients_history
select *, current_timestamp
from dev.clients;