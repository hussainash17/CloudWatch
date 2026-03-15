"""
DynamoDB client helper for CloudTasker tasks table.
Provides CRUD operations for task metadata.
"""

import os
import boto3
from datetime import datetime, timezone


def _get_table():
    """Get DynamoDB table resource."""
    endpoint_url = os.environ.get("LOCALSTACK_ENDPOINT")
    dynamodb = boto3.resource(
        "dynamodb",
        region_name=os.environ.get("AWS_REGION", "us-east-1"),
        endpoint_url=endpoint_url,
    )
    table_name = os.environ.get("DYNAMODB_TABLE", "cloudtasker-local-tasks")
    return dynamodb.Table(table_name)


def put_task(task: dict) -> dict:
    """
    Persist a new task record to DynamoDB.
    FR-003: task_id, task_type, input_file, parameters, created_at, status
    """
    table = _get_table()
    now = datetime.now(timezone.utc).isoformat()

    item = {
        "task_id": task["task_id"],
        "task_type": task["task_type"],
        "input_file": task["input_file"],
        "parameters": task.get("parameters", {}),
        "status": "pending",
        "created_at": now,
        "updated_at": now,
    }

    table.put_item(Item=item)
    return item


def get_task(task_id: str) -> dict | None:
    """
    Retrieve a task record from DynamoDB by task_id.
    FR-007: Returns task_id, status, result_url, created_at, completed_at
    """
    table = _get_table()
    response = table.get_item(Key={"task_id": task_id})
    return response.get("Item")


def update_task_status(
    task_id: str,
    status: str,
    output_file: str | None = None,
    error_message: str | None = None,
) -> dict:
    """
    Update the status of a task in DynamoDB.
    FR-019: Update status and completed_at timestamp.
    FR-021: Capture error_message on failure.
    """
    table = _get_table()
    now = datetime.now(timezone.utc).isoformat()

    update_expr = "SET #status = :status, updated_at = :updated_at"
    expr_values = {
        ":status": status,
        ":updated_at": now,
    }
    expr_names = {"#status": "status"}

    if status in ("completed", "failed"):
        update_expr += ", completed_at = :completed_at"
        expr_values[":completed_at"] = now

    if output_file:
        update_expr += ", output_file = :output_file"
        expr_values[":output_file"] = output_file

    if error_message:
        update_expr += ", error_message = :error_message"
        expr_values[":error_message"] = error_message

    response = table.update_item(
        Key={"task_id": task_id},
        UpdateExpression=update_expr,
        ExpressionAttributeNames=expr_names,
        ExpressionAttributeValues=expr_values,
        ReturnValues="ALL_NEW",
    )
    return response.get("Attributes", {})
