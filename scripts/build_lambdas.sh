#!/bin/bash
# ──────────────────────────────────────────────
# Build Lambda deployment packages
# Packages each Lambda function into a ZIP with shared utilities
# ──────────────────────────────────────────────

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
SRC_DIR="$PROJECT_ROOT/src/lambdas"
ARTIFACTS_DIR="$PROJECT_ROOT/artifacts"

# Create artifacts directory
mkdir -p "$ARTIFACTS_DIR"

# Lambda functions to package
FUNCTIONS=(
    "create_task"
    "get_task_status"
    "generate_presigned_url"
    "validate_task"
    "download_file"
    "process_task"
    "store_result"
    "update_status"
    "notify_user"
)

echo "🔨 Building Lambda packages..."

for func in "${FUNCTIONS[@]}"; do
    echo "  📦 Packaging $func..."
    
    FUNC_DIR="$SRC_DIR/$func"
    PACKAGE_DIR="$FUNC_DIR/package"
    
    # Clean previous build
    rm -rf "$PACKAGE_DIR"
    mkdir -p "$PACKAGE_DIR"
    
    # Install dependencies
    if [ -f "$FUNC_DIR/requirements.txt" ]; then
        pip install -r "$FUNC_DIR/requirements.txt" -t "$PACKAGE_DIR" --quiet 2>/dev/null || true
    fi
    
    # Copy function code
    cp "$FUNC_DIR/handler.py" "$PACKAGE_DIR/"
    [ -f "$FUNC_DIR/__init__.py" ] && cp "$FUNC_DIR/__init__.py" "$PACKAGE_DIR/"
    
    # Copy shared utilities
    cp -r "$SRC_DIR/shared" "$PACKAGE_DIR/"
    
    # Copy processors for process_task
    if [ -d "$FUNC_DIR/processors" ]; then
        cp -r "$FUNC_DIR/processors" "$PACKAGE_DIR/"
    fi
    
    # Create ZIP
    (cd "$PACKAGE_DIR" && zip -r "$ARTIFACTS_DIR/$func.zip" . -q)
    
    # Clean up
    rm -rf "$PACKAGE_DIR"
    
    echo "  ✅ $func.zip created"
done

echo ""
echo "🎉 All Lambda packages built in $ARTIFACTS_DIR/"
ls -lh "$ARTIFACTS_DIR/"*.zip
