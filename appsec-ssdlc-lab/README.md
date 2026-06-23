# AppSec SSDLC Lab

> Сквозной DevSecOps-пайплайн для регулируемого финтеха: SAST, секреты, SCA, IaC, образ, SBOM, Vault/ESO, Kyverno и triage в DefectDojo.

## Обзор

Один сервис `payment-api` проходит весь цикл SSDLC — от коммита до развёртывания в kind. Репозиторий показывает, как собрать рабочий контур безопасности под банковский контекст: не просто «поставить сканеры», а выстроить процесс — сначала отчёт, потом настройка, потом блокирующие шлюзы по уровням критичности.

Всё поднимается локально за ~20 минут. Синтетическая API-поверхность, никаких данных реального банка.

## Что демонстрирует

- **Сквозной GitLab CI** — lint → SAST → секреты → SCA → IaC → сборка → скан образа → SBOM → развёртывание
- **Переключаемые шлюзы** — `LAB_GATE_STRICT=false` для baseline, `true` для блокировки
- **Красный → зелёный** — уязвимое приложение, правки, зелёный пайплайн (имитация внедрения контролей)
- **Секреты не в коде** — HashiCorp Vault + External Secrets Operator
- **Policy-as-code** — Kyverno: сначала audit, потом enforce
- **Triage находок** — импорт отчётов в DefectDojo, а не «красный пайплайн и забили»
- **Банковский контекст** — классификация сервисов по tier, чеклист Tier 1, модель угроз (Threat Dragon)
- **Зрелый подход к сканерам** — blocking только после baseline и замера FP

## Архитектура

```mermaid
flowchart LR
  subgraph ci [GitLab CI]
    lint --> sast
    sast --> secrets
    secrets --> sca
    sca --> iac
    iac --> build
    build --> container_scan
    container_scan --> sbom
    sbom --> deploy
  end

  subgraph scanners [Сканеры]
    sast --- Semgrep
    secrets --- Gitleaks
    sca --- Trivy
    iac --- Checkov
    container_scan --- Trivy
    sbom --- Syft
  end

  subgraph platform [Платформа на kind]
    Vault --> ESO
    ESO --> payment-api
    Kyverno --> payment-api
  end

  ci --> DefectDojo
  deploy --> platform
```

| Сканер | Стадия | Блокирует в строгом режиме |
|--------|--------|----------------------------|
| Semgrep | sast | Любая находка |
| Gitleaks | secrets | Любая утечка |
| Trivy fs | sca | Критические CVE |
| Checkov | iac | Проваленные проверки |
| Trivy image | container_scan | Критические CVE |
| Syft | sbom | Только собирает SBOM |

Свои правила и настройка — в [appsec-policy-templates](../appsec-policy-templates/).

## Быстрый старт

**Нужно:** macOS/Linux, Docker, ~8 ГБ ОЗУ, GitLab.com для CI.

```bash
brew install kubectl kind helm semgrep checkov trivy syft gitleaks jq curl docker

make setup          # kind + DefectDojo + Vault + ESO + Kyverno (~15–20 мин)
make scan-local     # все сканеры локально, без CI
make import-reports # залить отчёты в DefectDojo
make health         # проверить, что всё поднялось
```

DefectDojo: [http://localhost:8080](http://localhost:8080) (`admin` / `admin` — пароль лучше сменить сразу)

Кластер kind: `appsec-lab`

## Сценарий «красный → зелёный»

1. Пуш в GitLab — пайплайн **красный** (находки на месте, `LAB_GATE_STRICT=false`)
2. Исправление SAST, секретов, SCA, IaC и образа в `apps/payment-api/` и `iac/`
3. Развёртывание безопасных манифестов: `make deploy-secure`
4. `LAB_GATE_STRICT=true` — пайплайн **зелёный**

Типичный порядок внедрения: baseline → исправления → включение блокировки.

## Структура

```
apps/payment-api/     # уязвимый Flask API + исправленные варианты
docs/                 # сопоставление инструментов, API-поверхность, чеклист Tier 1
iac/                  # Terraform и K8s (небезопасный и безопасный варианты)
platform/             # kind, Helm values, политики Kyverno
scripts/              # поднятие, снос, сканы, импорт в DefectDojo
threat-model/         # модель Threat Dragon (JSON)
reports/              # артефакты сканов (создаются при запуске)
```

API-поверхность для моделирования угроз и классификации по tier: [docs/api-surface.json](docs/api-surface.json), разбор — [docs/api-surface-reference.md](docs/api-surface-reference.md).

## Makefile

| Команда | Что делает |
|---------|------------|
| `make setup` | Поднять всё окружение |
| `make teardown` | Снести kind и docker compose |
| `make scan-local` | Прогнать сканеры локально |
| `make import-reports` | Импорт отчётов в DefectDojo |
| `make deploy-insecure` | Небезопасный манифест (демо Kyverno) |
| `make deploy-secure` | Безопасный манифест с ESO |
| `make health` | Статус компонентов |

## Ограничения

- Falco на kind/macOS капризный — runtime-часть опциональна
- Корпоративные инструменты (Nexus IQ, IriusRisk, Aqua) — только в [таблице сопоставления](docs/tool-mapping.md), в репозитории не поднимаются
- Это демо механики и процесса, не замена боевых контуров банка

## Связанные проекты

- [appsec-policy-templates](../appsec-policy-templates/) — Kyverno, Gitleaks, правила Semgrep, шлюзы CI под финтех

## Лицензия

MIT — [LICENSE](LICENSE).
