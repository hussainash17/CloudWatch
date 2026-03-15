"""
create_task Lambda handler.
FR-001: POST /tasks endpoint
FR-002: Validate payload
FR-003: Persist to DynamoDB
FR-004: Publish to SQS
FR-005: Return 201 Created
"""

import json
import os
import uuid

import boto3

from shared.logging_config import setup_logging
from shared.response_builder import success, error
from shared.validation import validate_task_payload
from shared.dynamodb_client import put_task
from shared.metrics import emit_metric

logger = setup_logging(__name__)


def _get_sqs_client():
    endpoint_url = os.environ.get("LOCALSTACK_ENDPOINT")
    return boto3.client(
        "sqs",
        region_name=os.environ.get("AWS_REGION", "us-east-1"),
        endpoint_url=endpoint_url,
    )


def _send_to_queue(task: dict) -> None:
    """FR-004: Publish task to SQS task-queue."""
    sqs = _get_sqs_client()
    queue_url = os.environ.get("SQS_QUEUE_URL")

    sqs.send_message(
        QueueUrl=queue_url,
        MessageBody=json.dumps(task, default=str),
    )


def handler(event, context):
    """Lambda handler for POST /tasks."""
    try:
        # Parse request body
        body_str = event.get("body", "{}")
        if isinstance(body_str, str):
            body = json.loads(body_str)
        else:
            body = body_str

        # FR-002: Validate payload
        validation_error = validate_task_payload(body)
        if validation_error:
            logger.warning("Validation failed: %s", validation_error)
            return error(400, "VALIDATION_ERROR", validation_error)

        # Generate task_id
        task_id = str(uuid.uuid4())

        task = {
            "task_id": task_id,
            "task_type": body["task_type"],
            "input_file": body["input_file"],
            "parameters": body.get("parameters", {}),
        }

        # FR-003: Persist to DynamoDB
        item = put_task(task)
        logger.info("Task created", extra={"task_id": task_id, "task_type": body["task_type"]})

        # FR-004: Publish to SQS
        _send_to_queue(task)
        logger.info("Task enqueued", extra={"task_id": task_id})

        # Emit metric
        emit_metric("tasks_created", 1)

        # FR-005: Return 201 Created
        return success(201, {
            "task_id": task_id,
            "status": "pending",
            "created_at": item["created_at"],
        })

    except json.JSONDecodeError:
        return error(400, "VALIDATION_ERROR", "Invalid JSON in request body")
    except Exception as e:
        logger.exception("Unhandled error in create_task")
        return error(500, "INTERNAL_ERROR", "An internal error occurred")
