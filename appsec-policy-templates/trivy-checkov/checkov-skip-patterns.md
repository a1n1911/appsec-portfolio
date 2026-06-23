# Паттерны пропуска для Checkov

Политика сканирования IaC для Terraform и Kubernetes в регулируемых средах.

## Узкий старт, постепенное расширение

Checkov из коробки запускает 1000+ политик. Для банковского K8s/Terraform:

```bash
# Сначала только Terraform
checkov -d iac/terraform --framework terraform

# K8s — после зелёного Terraform baseline
checkov -d iac/kubernetes --framework kubernetes
```

## Частые ложные срабатывания

| Проверка | Почему срабатывает | Стратегия пропуска |
|----------|-------------------|-------------------|
| S3 public access | CloudFront origin buckets | `--skip-check CKV_AWS_20` с ADR |
| K8s liveness probe | Легаси без health endpoint | Правка приложения, не пропуск |
| IAM `*`** | Слишком широкие CI-роли | Сужение scope вместо пропуска |
| Pod securityContext | Постепенная миграция в K8s | Сначала режим аудита |

## Пропуск с обоснованием

```bash
checkov -d iac/ --skip-check CKV_K8S_8,CKV_K8S_9 --framework kubernetes
```

Каждый пропущенный check фиксируется в ADR:

- ID и название проверки
- Почему ложное или не применимо
- Компенсирующий контроль
- Дата ревью

## Обязательные проверки для Tier 1 (не пропускать)

- Нет `privileged: true` в production-манифестах
- Нет секретов в коде в ConfigMaps/Deployments
- Terraform state не в git
- Шифрование at rest для БД (cloud-specific CKV_*)

## Мягкий провал при поэтапном внедрении

```yaml
# GitLab CI — allow_failure на время спринта настройки
checkov:
  allow_failure: true
  script:
    - checkov -d iac/ -o json --output-file-path reports/
```

Переключение на `allow_failure: false` — когда failed_checks = 0 на 5 типовых репозиториях Tier 1.

## Свои политики

Для банковских контролей (например, обязательный NetworkPolicy на payment namespace) добавляются свои политики Checkov вместо отключения стандартных проверок.
