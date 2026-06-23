# AppSec Portfolio

> DevSecOps для регулируемого финтеха: сквозной SSDLC lab и policy-as-code шаблоны в одном репозитории.

## Состав

| Папка | Что внутри |
|-------|------------|
| [appsec-ssdlc-lab/](appsec-ssdlc-lab/) | Практическая лаба: GitLab CI, уязвимое приложение, Vault/ESO, Kyverno, DefectDojo, сценарий «красный → зелёный» |
| [appsec-policy-templates/](appsec-policy-templates/) | Kyverno, Gitleaks, Semgrep rules, фрагменты CI gates, настройка Trivy/Checkov под финтех |

Лаба — эталонная реализация пайплайна. Policy templates — переиспользуемый слой политик, который подключается к лабе или к своему пайплайну.

## Быстрый старт

```bash
cd appsec-ssdlc-lab
make setup
```

Подробности — в [README лабы](appsec-ssdlc-lab/README.md) и [README шаблонов](appsec-policy-templates/README.md).

## Лицензия

MIT — [LICENSE](LICENSE).
