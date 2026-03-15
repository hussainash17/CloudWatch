"""
CloudWatch custom metrics emitter for CloudTasker.
NFR-010: Emit tasks_created, tasks_completed, tasks_failed, queue_depth.
"""

import os
import boto3


def _get_client():
    """Get CloudWatch client."""
    endpoint_url = os.environ.get("LOCALSTACK_ENDPOINT")
    return boto3.client(
        "cloudwatch",
        region_name=os.environ.get("AWS_REGION", "us-east-1"),
        endpoint_url=endpoint_url,
    )


def emit_metric(metric_name: str, value: float, unit: str = "Count") -> None:
    """
    Emit a custom CloudWatch metric.

    Supported metrics:
    - tasks_created: Incremented when a new task is submitted
    - tasks_completed: Incremented when a task finishes successfully
    - tasks_failed: Incremented when a task fails
    - queue_depth: Current SQS queue depth
    """
    try:
        client = _get_client()
        client.put_metric_data(
            Namespace="CloudTasker",
            MetricData=[
                {
                    "MetricName": metric_name,
                    "Value": value,
                    "Unit": unit,
                }
            ],
        )
    except Exception:
        # Metrics emission should never break the main flow
        pass
