#!/bin/bash
# ──────────────────────────────────────────────
# Upload Lambda artifacts to S3
# Uploads ZIP files to the LocalStack S3 artifacts bucket
# ──────────────────────────────────────────────

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
ARTIFACTS_DIR="$PROJECT_ROOT/artifacts"
BUCKET="cloudtasker-local-artifacts"
ENDPOINT="http://localhost:4566"

echo "📤 Uploading Lambda artifacts to s3://$BUCKET..."

for zip_file in "$ARTIFACTS_DIR"/*.zip; do
    filename=$(basename "$zip_file")
    echo "  ⬆️  Uploading $filename..."
    aws --endpoint-url="$ENDPOINT" s3 cp "$zip_file" "s3://$BUCKET/$filename" --quiet
done

echo ""
echo "🎉 All artifacts uploaded!"
aws --endpoint-url="$ENDPOINT" s3 ls "s3://$BUCKET/"
