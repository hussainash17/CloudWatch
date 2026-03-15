"""
store_result Lambda handler (Step Functions: StoreResult state).
FR-018: Write output to S3 results bucket and record output_file path.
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
    Step Functions state handler for StoreResult.
    Uploads processed output to S3 results bucket.
    """
    task_id = event.get("task_id")
    output_local_path = event.get("output_local_path")
    filename = event.get("filename", "output")

    logger.info("Storing result", extra={"task_id": task_id})

    bucket = os.environ.get("S3_RESULTS_BUCKET", "cloudtasker-local-results")
    output_key = f"results/{task_id}/{filename}"

    # Upload to S3 results bucket
    s3 = _get_s3_client()
    s3.upload_file(output_local_path, bucket, output_key)

    output_s3_uri = f"s3://{bucket}/{output_key}"

    logger.info(
        "Result stored",
        extra={"task_id": task_id, "output_file": output_s3_uri},
    )

    # Clean up temp file
    try:
        os.remove(output_local_path)
        local_input = event.get("local_path")
        if local_input and os.path.exists(local_input):
            os.remove(local_input)
    except OSError:
        pass

    return {
        **event,
        "output_file": output_s3_uri,
        "status": "completed",
    }
