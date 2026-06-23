# Сопоставление инструментов: корпоративный банк и SSDLC Lab

| Стадия SSDLC | Корпоративный банк (Tier 1) | Этот репозиторий | Что делать на работе |
|--------------|-----------------------------|------------------|----------------------|
| Вход | GRC, стандарт безопасной разработки | Чеклист в `docs/tier1-controls-checklist.md` | Работать с GRC по реальной классификации |
| Проектирование | IriusRisk, Threat Dragon | **Threat Dragon** (JSON-модель) | Тот же процесс; корпоративное TM добавляет прослеживаемость |
| Код/MR | SAST (Semgrep/Sonar) | **Semgrep** | Тот же движок; наборы правил различаются |
| Код/MR | Поиск секретов | **Gitleaks** | Gitleaks/GitGuardian — тот же паттерн |
| CI/сборка | Checkov | **Checkov** | Тот же инструмент |
| CI/сборка | Nexus IQ (SCA) | **Trivy fs** | Nexus добавляет политику лицензий; логика похожа |
| CI/сборка | SBOM | **Syft** (CycloneDX) | Syft/Trivy SBOM в CI |
| Релиз | HashiCorp Vault | **Vault** (Helm на kind) | Боевой Vault: отказоустойчивость, auto-unseal, KMS |
| Релиз | KMS | Описано в цепочке Vault/ESO | Облачный KMS для ключей шифрования |
| Релиз | External Secrets Operator | **ESO** | Тот же оператор |
| Runtime | Aqua, Prisma CWPP | **Trivy image** | Корпоративный CWPP глубже по compliance |
| Runtime | Falco | Опционально (нестабилен на kind/macOS) | Falco + SIEM в production |
| Политики | OPA/Kyverno | **Kyverno** | поэтапно: аудит → предупреждение → принудительно |
| Обратная связь | DefectDojo | **DefectDojo** (docker-compose) | Тот же инструмент |
| Обратная связь | Jira | Описан процесс | DefectDojo → Jira webhook |

## Что репозиторий не покрывает

- Лицензия Nexus IQ и матрицы CVE-политик
- Прослеживаемость IriusRisk до регуляторных требований
- Red Team и формальный пентест
- Интеграция SOC/SIEM для runtime-алертов
- Пакеты доказательств для регуляторного аудита (PCI DSS, местный банковский регулятор)
- DAST / API-пентест против production

## Что репозиторий покрывает хорошо

- Чтение и триаж отчётов всех типов сканеров
- Понимание, где в пайплайне стоит каждый шлюз
- Цепочка Vault + ESO без секретов в коде
- Контроль допуска Kyverno
- Жизненный цикл находок в DefectDojo
- Security jobs и артефакты в GitLab CI
- Пайплайн «красный → зелёный» с `LAB_GATE_STRICT`

## Справочник API-поверхности

Синтетические эндпоинты мобильного банкинга: [api-surface.json](api-surface.json), сгруппированы в [api-surface-reference.md](api-surface-reference.md). Подходит для классификации по tier и моделирования угроз.

## Сопутствующие репозитории

- [appsec-policy-templates](../../appsec-policy-templates/) — конфиги сканеров и свои правила
