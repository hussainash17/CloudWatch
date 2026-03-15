.PHONY: build deploy test test-unit test-integration test-e2e clean start stop

# ──────────────────────────────────────────────
# LocalStack
# ──────────────────────────────────────────────

start:
	docker compose up -d

stop:
	docker compose down

# ──────────────────────────────────────────────
# Build
# ──────────────────────────────────────────────

build:
	bash scripts/build_lambdas.sh

# ──────────────────────────────────────────────
# Deploy
# ──────────────────────────────────────────────

deploy: build
	bash scripts/upload_artifacts.sh
	cd infra/terraform && terraform apply -var-file=environments/local/terraform.tfvars -auto-approve

init:
	cd infra/terraform && terraform init

plan:
	cd infra/terraform && terraform plan -var-file=environments/local/terraform.tfvars

apply:
	cd infra/terraform && terraform apply -var-file=environments/local/terraform.tfvars -auto-approve

# ──────────────────────────────────────────────
# Test
# ──────────────────────────────────────────────

test: test-unit test-integration test-e2e

test-unit:
	pytest tests/unit/ -v --cov=src/lambdas --cov-report=term-missing --cov-fail-under=80

test-integration:
	pytest tests/integration/ -v

test-e2e:
	pytest tests/e2e/ -v

# ──────────────────────────────────────────────
# Clean
# ──────────────────────────────────────────────

clean:
	rm -rf artifacts/*.zip
	find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
	find . -type d -name "*.egg-info" -exec rm -rf {} + 2>/dev/null || true
	find . -type d -name "package" -exec rm -rf {} + 2>/dev/null || true
	rm -rf .coverage htmlcov/ .pytest_cache/
