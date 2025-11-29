PYTHON ?= python3
VENV ?= .venv
BIN := $(abspath $(VENV))/bin

.PHONY: help setup test lint up smoke down
help: ## Show available targets
	@awk -F ':.*## ' '/^[a-z-]+:.*## / {printf "  %-15s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

setup: ## Install Python development dependencies locally
	$(PYTHON) -m venv $(VENV)
	$(BIN)/python -m pip install -q -r services/python/dev.txt

test: ## Run Python tests and the Go race detector
	cd services/python && $(BIN)/python -m pytest -q
	cd services/go && go test -race ./...

lint: ## Check Python, Go and the Compose manifest
	$(BIN)/ruff check services/python scripts
	$(BIN)/ruff format --check services/python scripts
	cd services/go && test -z "$$(gofmt -l .)" && go vet ./...
	docker compose config -q

up: ## Build both clocks and wait for readiness
	docker compose up --build --wait --wait-timeout 90

smoke: ## Check the live HTTP contract on both ports
	$(PYTHON) scripts/smoke.py

down: ## Stop the local stack and retain the visit database
	$(STACK) down

.PHONY: terraform
terraform: ## Format-check, validate and mock-test each provider independently
	terraform fmt -check -recursive infra/terraform
	@set -e; for root in infra/terraform/*/; do \
		terraform -chdir=$$root init -backend=false -input=false -lockfile=readonly && \
		terraform -chdir=$$root validate && \
		terraform -chdir=$$root test || exit 1; \
	done

.PHONY: ansible
ansible: ## Parse the deployment play without connecting to any hosts
	ansible-playbook -i infra/ansible/inventory/example.ini infra/ansible/site.yml --syntax-check

STACK = docker compose -f compose.yaml -f observability/compose.yaml
.PHONY: observe
observe: ## Add Prometheus, Grafana, Loki and Alloy to the clocks
	$(STACK) up --build --wait --wait-timeout 120

.PHONY: telemetry
telemetry: ## Test the dashboard, both scrape targets and fresh logs
	$(STACK) exec -T prometheus promtool check config /etc/prometheus/prometheus.yml
	$(PYTHON) scripts/check_observability.py

.PHONY: render chart
render: ## Export plain Kubernetes manifests without test hooks
	@mkdir -p build
	helm template clock deploy/chart --no-hooks > build/clock.yaml

chart: render ## Validate local and production chart profiles
	helm lint deploy/chart --strict
	helm lint deploy/chart --strict -f deploy/chart/values-prod.yaml
	helm template clock deploy/chart -f deploy/chart/values-prod.yaml \
		--set ingress.enabled=true,vault.enabled=true,vault.role=demo,vault.path=kv/data/demo \
		> build/production.yaml
	kubeconform -strict -summary -kubernetes-version 1.35.0 build/clock.yaml build/production.yaml

.PHONY: cluster
cluster: ## Run the Helm test and replace a pod in a disposable kind cluster
	docker compose build
	./scripts/cluster.sh

.PHONY: ipfs
ipfs: ## Add and retrieve the standalone clock in an offline Kubo container
	./scripts/ipfs.sh

.PHONY: traffic
traffic: ## Send three minutes of sample traffic to the local dashboard
	$(PYTHON) scripts/traffic.py

.PHONY: recording
recording: ## Capture a live terminal demo with agg and default ports
	$(PYTHON) scripts/record_demo.py
	agg --theme github-dark --font-family "DejaVu Sans Mono" --font-size 21 \
		--line-height 1.3 --last-frame-duration 3.5 build/demo.cast build/demo.gif
