-- Схемы хранилища данных в Greenplum

create schema if not exists stage;  -- промежуточные данные
create schema if not exists rdv;    -- Raw Data Vault (ядро)
create schema if not exists dm;     -- витрины для BI
create schema if not exists etl;    -- служебные таблицы (логи, метаданные)
create schema if not exists pg;     -- внешние таблицы (источники)

create extension if not exists "uuid-ossp";