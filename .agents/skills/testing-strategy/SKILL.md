---
name: Testing Strategy
description: Testing conventions and patterns for CloudTasker Lambda functions and workflows
---

# Testing Strategy

## Overview
CloudTasker requires three levels of testing: **Unit** (per Lambda, 80% coverage), **Integration** (LocalStack workflows), and **E2E** (full task lifecycle). Tests are located in `tests/`.

## Directory Structure

```
tests/
├── conftest.py                   # Global fixtures (boto3 clients, env vars)
├── requirements-test.txt         # pytest, moto, boto3, coverage
├── unit/                         # Per-Lambda unit tests
│   ├── test_create_task.py
│   ├── test_get_task_status.py
│   ├── ...
├── integration/                  # LocalStack workflow tests
│   ├── conftest.py               # LocalStack fixtures
│   ├── test_api_to_sqs_flow.py
│   ├── test_sqs_to_stepfunctions.py
│   └── test_pipeline_chain.py
└── e2e/                          # Full lifecycle tests
    ├── conftest.py
    ├── test_full_lifecycle.py
    └── test_error_scenarios.py
```

## Unit Tests (SRS §10.1)

### Requirements
- **80% line coverage** minimum per Lambda function
- Business logic MUST be separated from AWS SDK calls
- Use `moto` for AWS service mocking

### Pattern

```python
import pytest
import json
from unittest.mock import patch, MagicMock
from moto import mock_dynamodb, mock_sqs

@mock_dynamodb
@mock_sqs
class TestCreateTask:
    def setup_method(self):
        """Set up DynamoDB table and SQS queue mocks"""
        import boto3
        self.dynamodb = boto3.resource("dynamodb", region_name="us-east-1")
        self.dynamodb.create_table(
            TableName="tasks",
            KeySchema=[{"AttributeName": "task_id", "KeyType": "HASH"}],
            AttributeDefinitions=[{"AttributeName": "task_id", "AttributeType": "S"}],
            BillingMode="PAY_PER_REQUEST"
        )
    
    def test_valid_submission_returns_201(self):
        from src.lambdas.create_task.handler import handler
        event = {
            "body": json.dumps({
                "task_type": "image_resize",
                "input_file": "s3://uploads/test.png",
                "parameters": {"width": 400, "height": 300}
            })
        }
        response = handler(event, None)
        assert response["statusCode"] == 201
        body = json.loads(response["body"])
        assert "task_id" in body
        assert body["status"] == "pending"
    
    def test_missing_fields_returns_400(self):
        from src.lambdas.create_task.handler import handler
        event = {"body": json.dumps({"task_type": "image_resize"})}
        response = handler(event, None)
        assert response["statusCode"] == 400
```

### Running Unit Tests

```bash
# All unit tests
pytest tests/unit/ -v --cov=src/lambdas --cov-report=term-missing

# Single function
pytest tests/unit/test_create_task.py -v

# With coverage threshold enforcement
pytest tests/unit/ --cov=src/lambdas --cov-fail-under=80
```

## Integration Tests (SRS §10.2)

### Required Workflows

| Test | Verified Flow |
|------|------|
| `test_api_to_sqs_flow` | API GW → create_task → DynamoDB → SQS message delivery |
| `test_sqs_to_stepfunctions` | SQS consumer → Step Functions execution trigger |
| `test_pipeline_chain` | Step Functions → Lambda chain → S3 result → DynamoDB update |

### Pattern

```python
import boto3
import pytest
import requests

@pytest.fixture
def localstack_clients():
    """Create boto3 clients targeting LocalStack"""
    endpoint = "http://localhost:4566"
    return {
        "dynamodb": boto3.client("dynamodb", endpoint_url=endpoint, region_name="us-east-1"),
        "sqs": boto3.client("sqs", endpoint_url=endpoint, region_name="us-east-1"),
        "s3": boto3.client("s3", endpoint_url=endpoint, region_name="us-east-1"),
    }

def test_api_to_sqs_flow(localstack_clients):
    """Verify task submission creates DynamoDB record and SQS message"""
    # Submit task via API
    api_url = "http://localhost:4566/restapis/<api-id>/local/_user_request_/tasks"
    response = requests.post(api_url, json={
        "task_type": "image_resize",
        "input_file": "s3://uploads/test.png",
        "parameters": {"width": 400}
    })
    assert response.status_code == 201
    task_id = response.json()["task_id"]
    
    # Verify DynamoDB record
    item = localstack_clients["dynamodb"].get_item(
        TableName="tasks", Key={"task_id": {"S": task_id}}
    )
    assert item["Item"]["status"]["S"] == "pending"
    
    # Verify SQS message
    messages = localstack_clients["sqs"].receive_message(
        QueueUrl="http://localhost:4566/000000000000/task-queue"
    )
    assert len(messages.get("Messages", [])) > 0
```

### Running Integration Tests

```bash
# Requires LocalStack to be running
docker compose up -d
pytest tests/integration/ -v
```

## E2E Tests (SRS §10.3)

### Full Lifecycle Test

```python
def test_full_task_lifecycle():
    """Submit → Poll → Verify result → Verify notification"""
    # 1. Submit task via POST /tasks
    response = requests.post(f"{API_URL}/tasks", json=TASK_PAYLOAD)
    assert response.status_code == 201
    task_id = response.json()["task_id"]
    
    # 2. Poll until completed or failed (max 60s)
    for _ in range(30):
        status_response = requests.get(f"{API_URL}/tasks/{task_id}")
        status = status_response.json()["status"]
        if status in ("completed", "failed"):
            break
        time.sleep(2)
    
    assert status == "completed"
    
    # 3. Verify result in S3
    result_url = status_response.json()["result_url"]
    assert result_url is not None
    
    # 4. Verify SNS notification was published
    # Check SNS topic subscription or CloudWatch logs
```

## Error Scenario Tests (SRS §10.4)

| Test | Scenario |
|------|----------|
| DLQ routing | Submit task with invalid input_file → verify DLQ after retries |
| Lambda retry | Simulate transient failure → verify Step Functions retries (max 2) |

## Test Dependencies

```
# tests/requirements-test.txt
pytest>=7.0
pytest-cov>=4.0
moto[all]>=4.0
boto3>=1.28
requests>=2.31
```
