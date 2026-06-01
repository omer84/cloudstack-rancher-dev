# cloudstack-rancher-dev — entrypoint for everyday tasks.
SHELL := /usr/bin/env bash

.DEFAULT_GOAL := help

# ---- targets -----------------------------------------------------------------
.PHONY: help up down status logs preflight cloudstack seed k3d rancher info purge restart

help: ## Show this help
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)

up: preflight cloudstack seed k3d rancher info ## Bring the whole stack up

preflight: ## Verify host has docker/k3d/helm/kubectl/jq
	@bash scripts/00-preflight.sh

cloudstack: ## Start CloudStack simulator and wait for it to be healthy
	@bash scripts/10-cloudstack-up.sh

seed: ## Deploy a simulated zone into CloudStack (idempotent)
	@bash scripts/20-cloudstack-seed.sh

k3d: ## Create the k3d cluster (Rancher's upstream cluster)
	@bash scripts/30-k3d-up.sh

rancher: ## Install ingress-nginx, cert-manager, and Rancher on k3d
	@bash scripts/40-rancher-install.sh

info: ## Print URLs, credentials, and kubectl context
	@bash scripts/50-info.sh

down: ## Tear down k3d + CloudStack (keeps the CloudStack DB volume)
	@bash scripts/99-teardown.sh

purge: ## Full teardown including CloudStack MySQL volume
	@bash scripts/99-teardown.sh --purge

restart: down up ## Tear down and bring back up

status: ## Snapshot of containers, k3d clusters, and pods
	@echo "── docker compose ──"; (cd $$PWD && docker compose ps) || true
	@echo "── k3d clusters ──";  k3d cluster list || true
	@echo "── k8s pods ──";      kubectl --context k3d-rancher-upstream get pods -A 2>/dev/null || echo "(cluster not up)"

logs: ## Tail CloudStack logs
	@docker compose logs -f --tail=200 cloudstack
