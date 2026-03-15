"""
validate_task Lambda handler (Step Functions: ValidateTask state).
FR-015: Verify S3 input file exists and task_type is supported.
"""

import os

import boto3

from shared.logging_config import setup_logging
from shared.validation import SUPPORTED_TASK_TYPES

logger = setup_logging(__name__)


def _get_s3_client():
    endpoint_url = os.environ.get("LOCALSTACK_ENDPOINT")
    return boto3.client(
        "s3",
        region_name=os.environ.get("AWS_REGION", "us-east-1"),
        endpoint_url=endpoint_url,
    )


def _parse_s3_uri(s3_uri: str) -> tuple[str, str]:
    """Parse s3://bucket/key into (bucket, key)."""
    path = s3_uri.replace("s3://", "")
    parts = path.split("/", 1)
    return parts[0], parts[1] if len(parts) > 1 else ""


def handler(event, context):
    """
    Step Functions state handler for ValidateTask.
    Verifies that the input file exists in S3 and the task type is supported.
    """
    task_id = event.get("task_id")
    task_type = event.get("task_type")
    input_file = event.get("input_file")

    logger.info("Validating task", extra={"task_id": task_id})

    # Validate task_type
    if task_type not in SUPPORTED_TASK_TYPES:
        raise ValueError(f"Unsupported task_type: {task_type}")

    # Validate S3 file exists
    s3 = _get_s3_client()
    bucket, key = _parse_s3_uri(input_file)

    try:
        s3.head_object(Bucket=bucket, Key=key)
    except s3.exceptions.ClientError as e:
        if e.response["Error"]["Code"] == "404":
            raise FileNotFoundError(f"Input file not found: {input_file}")
        raise

    logger.info("Task validated successfully", extra={"task_id": task_id})

    return {
        **event,
        "validation_status": "passed",
        "bucket": bucket,
        "key": key,
    }
