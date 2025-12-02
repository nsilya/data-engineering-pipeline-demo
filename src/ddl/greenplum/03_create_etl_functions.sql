-- Боевая ETL-функция: идемпотентная, с аудитом и защитой от дублей

create or replace function rdv.load_clients_history_v2(
    p_batch_id uuid default gen_random_uuid(),
    p_src_system text default 'PG'
)
returns bool
language plpgsql
volatile
as $$
declare
    v_last_loaded_ts timestamptz;
    v_extracted_count int := 0;
    v_loaded_count int := 0;
    v_err text;
begin
    -- Лог старта
    insert into etl.load_log (table_name, src_system, batch_id, status)
    values ('clients_history', p_src_system, p_batch_id, 'started');

    -- Точка отсечения: последняя загруженная метка времени
    v_last_loaded_ts := coalesce(
        (select max(src_change_dtm) from rdv.hs_clients where src_system = p_src_system),
        '1900-01-01'::timestamptz
    );

    -- Очистка staging
    truncate table stage.clients_history;

    -- Извлечение инкремента
    insert into stage.clients_history
    select id, fullname, birthplace, phone_number, email, birthdate, gender, changedate
    from pg.clients_history
    where changedate > v_last_loaded_ts
      and changedate <= now();

    get diagnostics v_extracted_count = row_count;

    -- Атомарная загрузка в RDV
    begin
        -- Hub: только новые бизнес-ключи
        insert into rdv.h_clients (clients_bk, src_system, first_load_dtm)
        select
            p_src_system || '|' || s.id::text,
            p_src_system,
            min(s.changedate)
        from stage.clients_history s
        left join rdv.h_clients h
            on h.clients_bk = p_src_system || '|' || s.id::text
        where h.clients_sk is null
        group by s.id
        on conflict (clients_bk) do nothing;

        -- Satellite: только новые версии (защита от дублей)
        insert into rdv.hs_clients (
            clients_sk, src_system, src_change_dtm,
            fullname, birthplace, phone_number, email, birthdate, gender
        )
        select
            h.clients_sk,
            p_src_system,
            s.changedate,
            s.fullname,
            s.birthplace,
            s.phone_number,
            s.email,
            s.birthdate,
            s.gender
        from stage.clients_history s
        join rdv.h_clients h
            on h.clients_bk = p_src_system || '|' || s.id::text
        left join rdv.hs_clients hs
            on hs.clients_sk = h.clients_sk
           and hs.src_change_dtm = s.changedate
           and hs.src_system = p_src_system
        where hs.clients_sk is null;

        get diagnostics v_loaded_count = row_count;

        -- Успех
        update etl.load_log
        set end_ts = now(),
            status = 'success',
            rows_extracted = v_extracted_count,
            rows_loaded = v_loaded_count
        where batch_id = p_batch_id;

        return true;

    exception when others then
        get stacked diagnostics v_err = message_text;
        update etl.load_log
        set end_ts = now(),
            status = 'failed',
            error_message = v_err
        where batch_id = p_batch_id;
        raise;
    end;
end;
$$;

create extension if not exists "uuid-ossp";