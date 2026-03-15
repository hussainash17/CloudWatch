---
name: API Development
description: API Gateway routes, request/response contracts, and error handling for CloudTasker
---

# API Development

## Overview
CloudTasker exposes a REST API via **Amazon API Gateway** backed by Lambda functions. The API follows strict request/response contracts defined in SRS §8.

## Base URL

```
https://{api-id}.execute-api.{region}.amazonaws.com/{stage}
```

LocalStack: `http://localhost:4566/restapis/{api-id}/local/_user_request_`

## Endpoints

### POST /tasks — Submit a New Task (FR-001..05)

**Request:**
```json
{
  "task_type": "image_resize",
  "input_file": "s3://uploads/example.png",
  "parameters": {
    "width": 400,
    "height": 300
  }
}
```

**Required Fields:**
| Field | Type | Description |
|-------|------|-------------|
| `task_type` | string | Processing type (e.g., `image_resize`) |
| `input_file` | string | S3 URI of uploaded input file |
| `parameters` | object | Task-specific configuration |

**Success Response (201 Created):**
```json
{
  "task_id": "b7f3e1d2-...",
  "status": "pending",
  "created_at": "2024-01-15T10:30:00Z"
}
```

**Error Response (400 Bad Request):**
```json
{
  "error": "VALIDATION_ERROR",
  "message": "Missing required field: input_file"
}
```

---

### GET /tasks/{task_id} — Retrieve Task Status (FR-006..09)

**Path Parameter:** `task_id` (UUID)

**Success Response (200 OK):**
```json
{
  "task_id": "b7f3e1d2-...",
  "status": "completed",
  "result_url": "https://results.s3.amazonaws.com/...",
  "created_at": "2024-01-15T10:30:00Z",
  "completed_at": "2024-01-15T10:31:05Z"
}
```

**Error Response (404 Not Found):**
```json
{
  "error": "NOT_FOUND",
  "message": "Task not found"
}
```

**Status Values:** `pending` | `processing` | `completed` | `failed` (FR-009)

---

### POST /upload — Generate Pre-signed URL (FR-010..12)

**Request:**
```json
{
  "filename": "document.pdf",
  "content_type": "application/pdf"
}
```

**Success Response (200 OK):**
```json
{
  "upload_url": "https://uploads.s3.amazonaws.com/...?X-Amz-Signature=...",
  "key": "uploads/abc123/document.pdf",
  "expires_in": 3600
}
```

## Error Response Format (SRS §11.4)

ALL error responses MUST use this format:

```json
{
  "error": "<ERROR_CODE>",
  "message": "<human-readable detail>"
}
```

| HTTP Status | Error Code | Condition |
|-------------|-----------|-----------|
| 400 | `VALIDATION_ERROR` | Request validation failure (missing/invalid fields) |
| 404 | `NOT_FOUND` | `task_id` not found in DynamoDB |
| 500 | `INTERNAL_ERROR` | Unhandled Lambda exception |

## Response Builder Usage

Use `shared/response_builder.py` for all responses:

```python
from shared.response_builder import success, error

# Success responses
return success(201, {"task_id": task_id, "status": "pending"})
return success(200, {"task_id": task_id, "status": "completed", ...})

# Error responses
return error(400, "VALIDATION_ERROR", "Missing required field: task_type")
return error(404, "NOT_FOUND", "Task not found")
return error(500, "INTERNAL_ERROR", "An internal error occurred")
```

## Response Builder Implementation

```python
import json

def success(status_code, body):
    return {
        "statusCode": status_code,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(body)
    }

def error(status_code, error_code, message):
    return {
        "statusCode": status_code,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps({"error": error_code, "message": message})
    }
```

## API Gateway Terraform

```hcl
resource "aws_api_gateway_rest_api" "cloudtasker" {
  name = "cloudtasker-api"
}

resource "aws_api_gateway_resource" "tasks" {
  rest_api_id = aws_api_gateway_rest_api.cloudtasker.id
  parent_id   = aws_api_gateway_rest_api.cloudtasker.root_resource_id
  path_part   = "tasks"
}

resource "aws_api_gateway_method" "post_tasks" {
  rest_api_id   = aws_api_gateway_rest_api.cloudtasker.id
  resource_id   = aws_api_gateway_resource.tasks.id
  http_method   = "POST"
  authorization = "NONE"
}
```

## Adding a New Endpoint

1. Add API Gateway resource + method in `infra/terraform/modules/api_gateway/main.tf`
2. Create Lambda handler in `src/lambdas/<name>/handler.py`
3. Add Lambda integration in Terraform
4. Add API Gateway role permission for the new Lambda
5. Add unit + integration tests
6. Update this skill document

## Request Logging (NFR-012)

API Gateway MUST log: method, path, status code, latency for all requests. Configure via API Gateway stage settings in Terraform.
