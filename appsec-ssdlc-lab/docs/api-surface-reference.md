# API-поверхность мобильного банкинга (синтетическая)

Справочник для моделирования угроз и классификации сервисов по tier. Данные в `api-surface.json` — **синтетические**, репрезентативны для регулируемого мобильного банкинга, но не извлечены из боевого APK.

> Синтетические данные для анализа на этапе проектирования и моделирования угроз. Не из production, не для несанкционированного тестирования.

## Сводка

| Метрика | Значение |
|---------|----------|
| Всего эндпоинтов | 68 |
| Tier 1 (финансы / ПДн) | ~52 |
| Tier 2 (уведомления, справочники) | ~12 |
| Tier 3 (статический контент, поддержка) | ~4 |

**Особенность:** многие операции чтения оформлены как `PUT` — типичный legacy-паттерн мобильного API. При моделировании угроз не путай HTTP-метод с семантикой записи.

## Домены (группировка по безопасности)

| Домен | Кол-во | Tier | Данные | Примеры путей |
|-------|--------|------|--------|---------------|
| **transfers** | 10 | 1 | Деньги, получатели | `api/v1/transfers/p2pmobile-incoming`, `api/v1/swift-transfers/initiate` |
| **auth-identity** | 10 | 1 | Сессии, OTP, OAuth-ключи партнёров | `verification/otp/sms`, `oauth2/v3/cas/key/{partnerName}` |
| **docs-kyc** | 9 | 1 | Документы, liveness, электронная подпись | `api-branch-docs/api/v1/get-docs`, `api-liveness/api/v1/session/verify` |
| **core-banking** | 8 | 1 | Счета, подписки, лимиты | `api/v1/accounts/balance`, `api/v5/subscriptions` |
| **lending** | 4 | 1 | Кредиты, заявки | `unitedcredits/v2/otp/check`, `enpf/userLoans/apply` |
| **cards** | 3 | 1 | PCI scope | `api/v1/cards/{cardId}/settings/temporary-block` |
| **payments** | 4 | 1 | Регулярные и постоянные платежи | `api/v1/payments/recurring/create` |
| **qr-payments** | 2 | 1 | QR-транзакции | `api/v1/qr-payments/process` |
| **fraud-analytics** | 2 | 1–2 | Телеметрия событий | `antifraud-api/api/v2/event` |
| **reference-data** | 4 | 3 | Справочники, CDN | `api-dictionaries/api/v1/currencies` |
| **other** | 12 | 1–3 | Валюта, кошелёк, мерчант, compliance | разные |

## Сопоставление с `payment-api` в репозитории

| Синтетическая API-поверхность | Эндпоинт в репозитории (`apps/payment-api`) | Ловит пайплайн? |
|-------------------------------|---------------------------------------------|-----------------|
| `PUT api/v1/transfers/p2pmobile-incoming` | `PUT /hbapi/api/v1/transfers/p2pmobile-incoming` | Да (Semgrep — SQLi) |
| `POST api/v1/transfers` | `POST /transfer` | Да (Semgrep — SQLi) |
| `GET api/v1/accounts/balance` | `GET /balance/<user_id>` | Да (Semgrep — SQLi) |
| `oauth2/v3/cas/key/{partnerName}` | `OAUTH_CAS_KEY` в коде | Да (Gitleaks) |
| `PUT api-branch-docs/api/v1/get-docs` | `PUT /api-branch-docs/api/v1/get-docs` | Нет — IDOR (только модель угроз) |
| `GET verification/otp/sms` | `GET /verification/otp/sms` | Нет — находка проектирования (слабый OTP) |

Проверка IDOR локально (после `python app.py`):

```bash
curl -s -X PUT http://localhost:8080/api-branch-docs/api/v1/get-docs \
  -H 'Content-Type: application/json' \
  -d '{"docId": 2}'
```

## Примеры STRIDE (Tier 1, переводы)

| Угроза | Сценарий | Контроль в пайплайне SSDLC |
|--------|----------|----------------------------|
| **S**poofing (подмена) | Украденный токен сессии на transfer API | Ревью авторизации в модели угроз; мониторинг сессий в runtime |
| **T**ampering (подделка) | SQLi в поле суммы перевода | Шлюз SAST (Semgrep) |
| **R**epudiation (отказ) | Нет журнала аудита для P2P-перевода | Контроль проектирования — SAST не поймает |
| **I**nformation disclosure (утечка) | Перечисление балансов через IDOR | Модель угроз + ручной тест; свои правила опционально |
| **D**enial of service (отказ в обслуживании) | Залив OTP-эндпоинта | Ограничение частоты — контроль проектирования/runtime |
| **E**levation of privilege (повышение привилегий) | Доступ к чужим документам | Находка модели угроз; пентест |

## LINDDUN (эндпоинты с ПДн)

| Домен | Угроза приватности | Пример |
|-------|-------------------|--------|
| docs-kyc | Связываемость | ID документа связывает личность между сессиями |
| auth-identity | Идентифицируемость | OTP по SMS связывает телефон с аккаунтом |
| core-banking | Несоответствие требованиям | Экспорт профиля без согласия в аудите |

Справочник для назначения tier и построения моделей угроз. Шаблоны политик и настройка сканеров — в [appsec-policy-templates](../../appsec-policy-templates/).
