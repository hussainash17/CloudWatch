#!/bin/bash
# ──────────────────────────────────────────────
# Deploy CloudTasker to LocalStack
# Full deployment: init → apply → build → upload → update
# ──────────────────────────────────────────────

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
TF_DIR="$PROJECT_ROOT/infra/terraform"

echo "🚀 Deploying CloudTasker to LocalStack..."

# 1. Wait for LocalStack
echo "⏳ Waiting for LocalStack to be ready..."
for i in $(seq 1 30); do
    if curl -s http://localhost:4566/_localstack/health > /dev/null 2>&1; then
        echo "  ✅ LocalStack is ready"
        break
    fi
    sleep 2
done

# 2. Terraform init
echo "📋 Initializing Terraform..."
(cd "$TF_DIR" && terraform init -input=false)

# 3. First apply (create infrastructure including S3 artifacts bucket)
echo "🏗️  Creating infrastructure..."
(cd "$TF_DIR" && terraform apply -var-file=environments/local/terraform.tfvars -auto-approve -input=false) || true

# 4. Build Lambda packages
echo "🔨 Building Lambda packages..."
bash "$SCRIPT_DIR/build_lambdas.sh"

# 5. Upload to S3
echo "📤 Uploading Lambda artifacts..."
bash "$SCRIPT_DIR/upload_artifacts.sh"

# 6. Re-apply to update Lambda code references
echo "🔄 Updating Lambda function code..."
(cd "$TF_DIR" && terraform apply -var-file=environments/local/terraform.tfvars -auto-approve -input=false)

echo ""
echo "🎉 CloudTasker deployed successfully!"
echo ""

# Print API URL
(cd "$TF_DIR" && terraform output)
