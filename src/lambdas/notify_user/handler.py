"""
notify_user Lambda handler (Step Functions: NotifyUser state).
FR-020: Publish notification to SNS on completion or failure.
FR-022: Publish to task-completed topic on success.
FR-023: Publish to task-failed topic on failure.
FR-024: Payload includes task_id, status, result_url, error_message.
"""

import json
import os

import boto3

from shared.logging_config import setup_logging

logger = setup_logging(__name__)


def _get_sns_client():
    endpoint_url = os.environ.get("LOCALSTACK_ENDPOINT")
    return boto3.client(
        "sns",
        region_name=os.environ.get("AWS_REGION", "us-east-1"),
        endpoint_url=endpoint_url,
    )


def handler(event, context):
    """
    Step Functions state handler for NotifyUser.
    Publishes to the appropriate SNS topic based on task status.
    """
    task_id = event.get("task_id")
    status = event.get("status", "completed")
    output_file = event.get("output_file")
    error_message = event.get("error_message")

    logger.info(
        "Sending notification",
        extra={"task_id": task_id, "status": status},
    )

    # Determine SNS topic
    if status == "failed":
        topic_arn = os.environ.get("SNS_FAILED_TOPIC_ARN")
    else:
        topic_arn = os.environ.get("SNS_COMPLETED_TOPIC_ARN")

    # FR-024: Build notification payload
    notification = {
        "task_id": task_id,
        "status": status,
    }

    if output_file:
        notification["result_url"] = output_file

    if error_message:
        notification["error_message"] = error_message

    # Publish to SNS
    sns = _get_sns_client()
    sns.publish(
        TopicArn=topic_arn,
        Subject=f"CloudTasker Task {status.upper()}: {task_id}",
        Message=json.dumps(notification, default=str),
    )

    logger.info("Notification sent", extra={"task_id": task_id, "topic": topic_arn})

    return {
        **event,
        "notification_sent": True,
    }
