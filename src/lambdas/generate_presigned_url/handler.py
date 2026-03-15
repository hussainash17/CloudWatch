"""
generate_presigned_url Lambda handler.
FR-010: Upload mechanism for S3 uploads bucket
FR-011: Pre-signed URLs with configurable expiry
FR-012: Max file size limits at policy level
"""

import json
import os
import uuid

import boto3

from shared.logging_config import setup_logging
from shared.response_builder import success, error

logger = setup_logging(__name__)


def _get_s3_client():
    endpoint_url = os.environ.get("LOCALSTACK_ENDPOINT")
    return boto3.client(
        "s3",
        region_name=os.environ.get("AWS_REGION", "us-east-1"),
        endpoint_url=endpoint_url,
    )


def handler(event, context):
    """Lambda handler for POST /upload — generates a pre-signed S3 upload URL."""
    try:
        body_str = event.get("body", "{}")
        if isinstance(body_str, str):
            body = json.loads(body_str)
        else:
            body = body_str

        # Validate required fields
        filename = body.get("filename")
        if not filename:
            return error(400, "VALIDATION_ERROR", "Missing required field: filename")

        content_type = body.get("content_type", "application/octet-stream")

        # Generate unique key
        upload_id = str(uuid.uuid4())
        key = f"uploads/{upload_id}/{filename}"

        # Configuration
        bucket = os.environ.get("S3_UPLOADS_BUCKET", "cloudtasker-local-uploads")
        expiry = int(os.environ.get("PRESIGNED_URL_EXPIRY", "3600"))
        max_size_mb = int(os.environ.get("MAX_FILE_SIZE_MB", "100"))

        # FR-011: Generate pre-signed URL
        s3 = _get_s3_client()
        conditions = [
            ["content-length-range", 1, max_size_mb * 1024 * 1024],  # FR-012
        ]

        presigned_post = s3.generate_presigned_post(
            Bucket=bucket,
            Key=key,
            Fields={"Content-Type": content_type},
            Conditions=conditions + [{"Content-Type": content_type}],
            ExpiresIn=expiry,
        )

        logger.info("Pre-signed URL generated", extra={"key": key})

        return success(200, {
            "upload_url": presigned_post["url"],
            "fields": presigned_post["fields"],
            "key": key,
            "s3_uri": f"s3://{bucket}/{key}",
            "expires_in": expiry,
            "max_file_size_mb": max_size_mb,
        })

    except json.JSONDecodeError:
        return error(400, "VALIDATION_ERROR", "Invalid JSON in request body")
    except Exception as e:
        logger.exception("Unhandled error in generate_presigned_url")
        return error(500, "INTERNAL_ERROR", "An internal error occurred")
