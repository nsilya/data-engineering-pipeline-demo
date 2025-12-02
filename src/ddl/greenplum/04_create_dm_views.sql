-- Витрины: интерфейс для BI и аналитиков

-- Актуальное состояние (SCD1-логика)
create or replace view dm.clients_current as
select
    h.clients_sk,
    h.clients_bk,
    hs.fullname,
    hs.email,
    hs.phone_number,
    hs.birthdate,
    hs.gender
from rdv.h_clients h
join (
    select *,
           row_number() over (partition by clients_sk order by src_change_dtm desc) as rn
    from rdv.hs_clients
) hs on h.clients_sk = hs.clients_sk and hs.rn = 1;

-- Полная история (SCD2-логика)
create or replace view dm.clients_history as
select
    h.clients_sk,
    h.clients_bk,
    hs.fullname,
    hs.email,
    hs.phone_number,
    hs.birthdate,
    hs.gender,
    hs.src_change_dtm as begin_dtm,
    lead(hs.src_change_dtm) over (partition by hs.clients_sk order by hs.src_change_dtm) as end_dtm
from rdv.h_clients h
join rdv.hs_clients hs on h.clients_sk = hs.clients_sk;

create extension if not exists "uuid-ossp";
