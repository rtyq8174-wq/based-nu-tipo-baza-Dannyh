# Retail DB (PostgreSQL)

Проект для курса по БД.

## Состав

- `retail_all.sql` — создание схемы и таблиц + заполнение данными.
- `retail_2.sql` — расширенная часть: индексы, представления, функция, процедура, триггеры, история изменений.
- `retail_2_tests.sql` — тестовые сценарии для функции/процедуры/триггеров.
- `selects.sql` — набор SELECT-запросов для демонстрации работы БД.
- `00_run_all.sql` — запуск основной и расширенной части через `psql`.

## Запуск

### В DBeaver

Выполнить по порядку:

1. `retail_all.sql`
2. `retail_2.sql`
3. `selects.sql`
4. `retail_2_tests.sql`

### В psql

```bash
psql -U <user> -d <db_name> -f 00_run_all.sql
psql -U <user> -d <db_name> -f selects.sql
psql -U <user> -d <db_name> -f retail_2_tests.sql
```
