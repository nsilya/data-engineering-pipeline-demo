
```
# Data Vault 2.0: Боевой ETL-паттерн для исторических данных

> Идемпотентная, аудируемая, инкрементальная загрузка измерений с полной историей (SCD2) по архитектуре **Raw Data Vault**.  
> Реализовано на **PostgreSQL → Greenplum** без внешних зависимостей. Готово к использованию в банковской среде.

[![Архитектура](docs/architecture.png)](docs/architecture.md)

## Зачем это нужно?
- ✅ **История без участия источника**: даже если OLTP не ведёт лог изменений — хранилище строит SCD2 самостоятельно.
- ✅ **Нет дублей при сбоях**: повторный запуск ETL не нарушает целостность.
- ✅ **Полный аудит**: точный учёт строк, времени выполнения, ошибок через `etl.load_log`.
- ✅ **Гибкость под новые источники**: достаточно добавить префикс в бизнес-ключ (`VTB|123`, `ALFA|123`).

## Архитектура
```
Источник (PostgreSQL)
        ↓ (PXF)
     Staging (Greenplum)
        ↓ (ETL-функция)
 Raw Data Vault (Hub + Satellite)
        ↓ (Витрины)
   BI / API / Аналитика
```

### Компоненты
- **Источник**: `dev.clients`, `dev.clients_history` (PostgreSQL)
- **Staging**: `stage.clients_history`
- **Raw Data Vault**:
  - `rdv.h_clients` — ядро идентификации (`clients_sk`, `clients_bk = 'PG|id'`)
  - `rdv.hs_clients` — атрибуты в режиме «только добавление»
- **Служебные объекты**:
  - `etl.load_log` — аудит загрузок
  - `rdv.hub_sk_seq` — надёжная генерация суррогатных ключей
- **Витрины** (для демо):
  - `dm.clients_current` — актуальное состояние
  - `dm.clients_history` — полная история с `begin_dtm` / `end_dtm`

> 🔍 Подробнее: [Архитектура](docs/architecture.md) | [Обоснование решений](docs/design_decisions.md)

## Как запустить (демо)
1. **Настройка схем**:
   ```sql
   \i src/ddl/greenplum/01_create_schemas.sql
   ```
2. **Создание таблиц и внешнего источника**:
   ```sql
   \i src/ddl/greenplum/02_create_rdv_tables.sql
   ```
3. **Установка ETL-функции**:
   ```sql
   \i src/ddl/greenplum/03_create_etl_functions.sql
   ```
4. **Запуск загрузки**:
   ```sql
   SELECT rdv.load_clients_history_v2('PG');
   ```

> 💡 Требуется расширение: `CREATE EXTENSION IF NOT EXISTS "uuid-ossp";`

## ✅ Production-решения внутри
| Проблема | Решение |
|--------|--------|
| Дубли при повторном запуске | `LEFT JOIN ... WHERE hs.clients_sk IS NULL` |
| Хрупкие суррогатные ключи | Sequence `rdv.hub_sk_seq` вместо `row_number()` |
| Коллизии бизнес-ключей | Композитный ключ: `src_system || '|' || id::text` |
| Отсутствие аудита | Таблица `etl.load_log` с `batch_id`, счётчиками, ошибками |
| Частичные данные | Инкрементальная загрузка по `src_change_dtm` |


## 📂 Структура проекта 
```
src/ddl/
├── postgres/          # DDL для источника
└── greenplum/         # Схемы, таблицы, функции для хранилища
tests/                 # Проверка идемпотентности
docs/                  # Архитектура и дизайн-решения
```



