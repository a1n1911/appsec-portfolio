.PHONY: setup teardown scan-local import-reports deploy-insecure deploy-secure health seed-vault

LAB_DIR := $(shell pwd)
CLUSTER_NAME := appsec-lab
NAMESPACE := payment-api

setup:
	bash scripts/setup.sh

teardown:
	bash scripts/teardown.sh

scan-local:
	bash scripts/scan-local.sh

import-reports:
	bash scripts/defectdojo-import.sh

deploy-insecure:
	kubectl apply -f iac/kubernetes/namespace.yaml
	kubectl apply -f iac/kubernetes/deployment-insecure.yaml

deploy-secure:
	kubectl apply -f iac/kubernetes/namespace.yaml
	kubectl apply -f iac/kubernetes/serviceaccount.yaml
	kubectl apply -f iac/kubernetes/externalsecret.yaml
	kubectl apply -f iac/kubernetes/deployment-secure.yaml

seed-vault:
	bash scripts/seed-vault.sh

health:
	bash scripts/health.sh

build-image:
	docker build -t payment-api:lab apps/payment-api/
