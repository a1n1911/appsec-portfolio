# Kyverno-политики

Политики допуска Kubernetes.

## Файлы

| Файл | Суть | По умолчанию |
|------|------|--------------|
| `require-nonroot.yaml` | Контейнер не от root | Принудительно |
| `disallow-privileged.yaml` | Без privileged | Принудительно |

## Как внедрять на Tier 1 (платежи, авторизация)

1. **Недели 1–2** — `validationFailureAction: Audit`: логирование без блокировки развёртывания
2. **Недели 3–4** — правка манифестов, замер доли нарушений на staging
3. **С 5-й недели** — `Enforce` только в namespace'ах Tier 1
4. **Фиксация в ADR** — кто и как получает исключение, срок и компенсирующие контроли

## Применение

```bash
kubectl apply -f require-nonroot.yaml
kubectl apply -f disallow-privileged.yaml
```

Проверка на «плохом» поде — в [appsec-ssdlc-lab](../appsec-ssdlc-lab/), файл `iac/kubernetes/kyverno-test-pod.yaml`.

## Почему сначала аудит

В банковских легаси-сервисах, которые тащат в K8s, часто встречаются privileged и root — это не всегда злой умысел, а долг миграции. Резкий enforce ломает релизы; audit даёт картину, enforce — когда baseline выровняли.
