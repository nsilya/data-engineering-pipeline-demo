-- Тест: повторный запуск ETL не создаёт дублей

SELECT rdv.load_clients_history_v2('test_batch_1', 'PG');
SELECT rdv.load_clients_history_v2('test_batch_1', 'PG'); -- тот же batch_id

-- Должно вернуть 0 — новых строк при втором запуске нет
SELECT COUNT(*)
FROM rdv.hs_clients
WHERE src_system = 'PG' AND src_change_dtm > '2025-01-01';