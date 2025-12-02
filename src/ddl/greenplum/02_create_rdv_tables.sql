-- Raw Data Vault: Hub и Satellite

-- Последовательность для генерации суррогатных ключей (вместо row_number!)
create sequence if not exists rdv.hub_sk_seq start 1;

-- Hub: ядро идентификации клиентов
create table if not exists rdv.h_clients (
    clients_sk int4 not null primary key default nextval('rdv.hub_sk_seq'),
    clients_bk text not null,          -- бизнес-ключ: 'PG|123'
    src_system text not null,          -- система-источник
    first_load_dtm timestamptz not null default now()
)
distributed by (clients_sk);

-- Satellite: атрибуты клиентов (только добавление)
create table if not exists rdv.hs_clients (
    clients_sk int4 not null,
    src_system text not null,
    src_change_dtm timestamptz not null,  -- время изменения в источнике
    fullname text,
    birthplace text,
    phone_number text,
    email text,
    birthdate date,
    gender text
)
with (appendoptimized = true, compresstype = zstd)
distributed by (clients_sk);

-- Служебная таблица: аудит загрузок
create table if not exists etl.load_log (
    log_id bigserial primary key,
    table_name text not null,
    src_system text not null,
    batch_id uuid not null,
    start_ts timestamptz not null default now(),
    end_ts timestamptz,
    status text check (status in ('started', 'success', 'failed')),
    rows_extracted int,
    rows_loaded int,
    error_message text
)
distributed by (log_id);

-- Внешняя таблица для подключения к PostgreSQL через PXF
create external table pg.clients_history (
    id int4,
    fullname text,
    birthplace text,
    phone_number text,
    email text,
    birthdate date,
    gender text,
    changedate timestamp
)
location ('pxf://dev.clients_history?PROFILE=jdbc&SERVER=default')
format 'CUSTOM' (formatter = 'pxfwritable_import');

create extension if not exists "uuid-ossp";