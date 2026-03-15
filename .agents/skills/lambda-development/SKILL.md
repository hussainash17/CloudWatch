---
name: Lambda Development
description: Patterns and conventions for developing AWS Lambda functions in CloudTasker
---

# Lambda Development

## Overview
CloudTasker uses **9 Lambda functions** (3 API + 6 pipeline) written in Python. All Lambdas follow consistent patterns for handler structure, logging, error handling, and packaging.

## Lambda Inventory

| Function | Trigger | SRS Ref |
|----------|---------|---------|
| `create_task` | API Gateway POST /tasks | FR-001..05 |
| `get_task_status` | API Gateway GET /tasks/{id} | FR-006..09 |
| `generate_presigned_url` | API Gateway POST /upload | FR-010..12 |
| `validate_task` | Step Functions (ValidateTask) | FR-015 |
| `download_file` | Step Functions (DownloadFile) | FR-016 |
| `process_task` | Step Functions (ProcessTask) | FR-017 |
| `store_result` | Step Functions (StoreResult) | FR-018 |
| `update_status` | Step Functions (UpdateStatus) | FR-019 |
| `notify_user` | Step Functions (NotifyUser) | FR-020..24 |

## Directory Structure

Each Lambda lives in `src/lambdas/<function_name>/`:

```
src/lambdas/create_task/
├── __init__.py
├── handler.py           # Lambda entry point
└── requirements.txt     # Function-specific dependencies
```

## Handler Pattern

All API Lambda handlers MUST follow this pattern:

```python
import json
import logging
from shared.logging_config import setup_logging
from shared.response_builder import success, error
from shared.validation import validate_task_payload
from shared.dynamodb_client import put_task
from shared.metrics import emit_metric

logger = setup_logging(__name__)

def handler(event, context):
    """Lambda handler for POST /tasks"""
    try:
        # 1. Parse input
        body = json.loads(event.get("body", "{}"))
        
        # 2. Validate
        errors = validate_task_payload(body)
        if errors:
            return error(400, "VALIDATION_ERROR", errors)
        
        # 3. Business logic (separated from AWS SDK)
        task = create_task_record(body)
        
        # 4. Persist + enqueue
        put_task(task)
        send_to_queue(task)
        
        # 5. Emit metrics
        emit_metric("tasks_created", 1)
        
        # 6. Return response
        return success(201, {"task_id": task["task_id"], "status": "pending"})
        
    except Exception as e:
        logger.exception("Unhandled error in create_task")
        return error(500, "INTERNAL_ERROR", "An internal error occurred")
```

Pipeline Lambdas (Step Functions) use a different pattern — they receive/return JSON directly:

```python
def handler(event, context):
    """Step Functions state handler"""
    task_id = event["task_id"]
    # ... processing logic ...
    return {**event, "validation_result": "passed"}
```

## Shared Utilities

Located at `src/lambdas/shared/`:

| Module | Purpose |
|--------|---------|
| `dynamodb_client.py` | `put_task()`, `get_task()`, `update_task_status()` |
| `response_builder.py` | `success(status, body)`, `error(status, code, message)` |
| `validation.py` | `validate_task_payload(body)` — checks required fields |
| `logging_config.py` | Structured JSON logging for CloudWatch (NFR-009) |
| `metrics.py` | `emit_metric(name, value)` — CloudWatch custom metrics (NFR-010) |

## Adding a New Lambda

1. Create directory: `src/lambdas/<function_name>/`
2. Create `__init__.py`, `handler.py`, `requirements.txt`
3. Add Lambda resource in `infra/terraform/modules/lambda/main.tf`
4. Add IAM permissions in `infra/terraform/modules/iam/main.tf`
5. Create unit test: `tests/unit/test_<function_name>.py`
6. Update `scripts/build_lambdas.sh` to include the new function

## Packaging

Lambda functions are packaged as ZIP archives and deployed via S3:

```bash
# Package a single Lambda
cd src/lambdas/create_task
pip install -r requirements.txt -t ./package/
cp handler.py ./package/
cp -r ../shared ./package/
cd package && zip -r ../../../artifacts/create_task.zip .
```

## Key Rules

- **Separate business logic from AWS SDK** calls for testability (SRS §10.1)
- **All logging MUST be structured JSON** (NFR-009)
- **Max retry: 2 attempts** with exponential backoff + jitter (SRS §11.1)
- **Max event age: 3600 seconds** (SRS §11.1)
- **80% line coverage** minimum per function (SRS §10.1)
