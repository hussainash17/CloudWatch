"""
get_task_status Lambda handler.
FR-006: GET /tasks/{task_id} endpoint
FR-007: Response includes task_id, status, result_url, created_at, completed_at
FR-008: 404 for unrecognized task_id
FR-009: Status values: pending, processing, completed, failed
"""

import json

from shared.logging_config import setup_logging
from shared.response_builder import success, error
from shared.validation import validate_task_id
from shared.dynamodb_client import get_task

logger = setup_logging(__name__)


def handler(event, context):
    """Lambda handler for GET /tasks/{task_id}."""
    try:
        # Extract task_id from path parameters
        path_params = event.get("pathParameters") or {}
        task_id = path_params.get("task_id", "")

        # Validate task_id
        validation_error = validate_task_id(task_id)
        if validation_error:
            return error(400, "VALIDATION_ERROR", validation_error)

        # Fetch from DynamoDB
        task = get_task(task_id)

        # FR-008: 404 for unrecognized task_id
        if not task:
            return error(404, "NOT_FOUND", "Task not found")

        # FR-007: Build response
        response_body = {
            "task_id": task["task_id"],
            "status": task["status"],
            "created_at": task.get("created_at"),
        }

        # Include result_url if completed
        if task.get("output_file"):
            response_body["result_url"] = task["output_file"]

        # Include completed_at if finished
        if task.get("completed_at"):
            response_body["completed_at"] = task["completed_at"]

        # Include error_message if failed
        if task.get("error_message"):
            response_body["error_message"] = task["error_message"]

        logger.info("Task status retrieved", extra={"task_id": task_id})
        return success(200, response_body)

    except Exception as e:
        logger.exception("Unhandled error in get_task_status")
        return error(500, "INTERNAL_ERROR", "An internal error occurred")
