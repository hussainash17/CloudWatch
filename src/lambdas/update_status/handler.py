"""
update_status Lambda handler (Step Functions: UpdateStatus state).
FR-019: Update DynamoDB task record with final status and completed_at.
FR-021: Capture error_message on failure.
"""

from shared.logging_config import setup_logging
from shared.dynamodb_client import update_task_status
from shared.metrics import emit_metric

logger = setup_logging(__name__)


def handler(event, context):
    """
    Step Functions state handler for UpdateStatus.
    Updates the DynamoDB task record with the final status.
    """
    task_id = event.get("task_id")
    status = event.get("status", "completed")
    output_file = event.get("output_file")
    error_message = event.get("error_message")

    logger.info(
        "Updating task status",
        extra={"task_id": task_id, "status": status},
    )

    # FR-019: Update DynamoDB
    updated = update_task_status(
        task_id=task_id,
        status=status,
        output_file=output_file,
        error_message=error_message,
    )

    # Emit metrics
    if status == "completed":
        emit_metric("tasks_completed", 1)
    elif status == "failed":
        emit_metric("tasks_failed", 1)

    logger.info("Task status updated", extra={"task_id": task_id, "status": status})

    return {
        **event,
        "status": status,
        "updated_at": updated.get("updated_at"),
    }
