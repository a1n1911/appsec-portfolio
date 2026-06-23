# Semgrep

Свои правила поверх стандартных наборов (`p/python`, `p/flask`).

## Правила в `rules/fintech-banking.yaml`

| ID | Уровень | Что ловит |
|----|---------|-----------|
| `fintech-hardcoded-oauth-partner-key` | ERROR | Зашитый в код OAuth/CAS partner key |
| `fintech-sql-string-concat-payment` | ERROR | SQLi через склейку строк в платёжной логике |
| `fintech-missing-auth-before-db-read` | WARNING | Возможный IDOR (слабая уверенность — нужны модель угроз и ревью) |

## Ложные срабатывания

- `fintech-missing-auth-before-db-read` обычно оставляют как **WARNING** или выключают — на декораторах фреймворков шумит
- безопасные пути — в `.semgrepignore` (пример в этой папке)
- `nosemgrep` в банке только с тикетом, сроком и владельцем

## Как оформлять подавления

```yaml
# nosemgrep: fintech-sql-string-concat-payment
# Тикет: SEC-1234 | Срок: 2026-09-01 | Владелец: @team-payments
query = build_legacy_query(data)  # рефакторинг в Q2
```

Раз в месяц — ревью всех подавлений. В платёжном коде Tier 1 «вечный» `nosemgrep` не принят.

## Запуск

```bash
semgrep scan --config p/python --config p/flask --config semgrep/rules/ apps/
```

## Ввод в CI

1. Только отчёт — в DefectDojo, MR не блокируется
2. Замер ложных срабатываний на пяти репозиториях Tier 1
3. ERROR-правила в блокировку — только если ложных < 15%
