"""
download_file Lambda handler (Step Functions: DownloadFile state).
FR-016: Retrieve the file from S3 and make it available for processing.
"""

import os

import boto3

from shared.logging_config import setup_logging

logger = setup_logging(__name__)


def _get_s3_client():
    endpoint_url = os.environ.get("LOCALSTACK_ENDPOINT")
    return boto3.client(
        "s3",
        region_name=os.environ.get("AWS_REGION", "us-east-1"),
        endpoint_url=endpoint_url,
    )


def handler(event, context):
    """
    Step Functions state handler for DownloadFile.
    Downloads the input file from S3 to /tmp for downstream processing.
    """
    task_id = event.get("task_id")
    bucket = event.get("bucket")
    key = event.get("key")

    logger.info("Downloading file", extra={"task_id": task_id})

    # Download to Lambda /tmp
    s3 = _get_s3_client()
    filename = os.path.basename(key)
    local_path = f"/tmp/{task_id}_{filename}"

    s3.download_file(bucket, key, local_path)

    file_size = os.path.getsize(local_path)
    logger.info(
        "File downloaded",
        extra={"task_id": task_id, "local_path": local_path, "size_bytes": file_size},
    )

    return {
        **event,
        "local_path": local_path,
        "filename": filename,
        "file_size": file_size,
    }
