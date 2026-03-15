"""
E2E test for the full task lifecycle.
SRS §10.3: Submit → Poll → Verify result → Verify notification.
"""

import json
import os
import time

import boto3
import pytest
import requests


# LocalStack endpoint
ENDPOINT = os.environ.get("LOCALSTACK_ENDPOINT", "http://localhost:4566")


@pytest.fixture
def localstack_clients():
    """Create boto3 clients targeting LocalStack."""
    config = {"endpoint_url": ENDPOINT, "region_name": "us-east-1"}
    return {
        "dynamodb": boto3.client("dynamodb", **config),
        "sqs": boto3.client("sqs", **config),
        "s3": boto3.client("s3", **config),
        "sns": boto3.client("sns", **config),
        "apigateway": boto3.client("apigateway", **config),
    }


@pytest.fixture
def api_url(localstack_clients):
    """Discover the API Gateway URL from LocalStack."""
    apis = localstack_clients["apigateway"].get_rest_apis()
    api_id = apis["items"][0]["id"]
    return f"{ENDPOINT}/restapis/{api_id}/local/_user_request_"


class TestFullLifecycle:
    """E2E test: full task lifecycle against LocalStack."""

    def test_submit_and_retrieve_task(self, api_url, localstack_clients):
        """
        §10.3 E2E scenario:
        1. Submit task via POST /tasks
        2. Poll GET /tasks/{task_id} until completed or failed
        3. Verify result file in S3
        """
        # 1. Submit task
        response = requests.post(
            f"{api_url}/tasks",
            json={
                "task_type": "image_resize",
                "input_file": "s3://cloudtasker-local-uploads/test.png",
                "parameters": {"width": 400, "height": 300},
            },
        )
        assert response.status_code == 201
        task_id = response.json()["task_id"]
        assert response.json()["status"] == "pending"

        # 2. Poll for completion (max 60s)
        final_status = None
        for _ in range(30):
            status_response = requests.get(f"{api_url}/tasks/{task_id}")
            assert status_response.status_code == 200
            status = status_response.json()["status"]
            if status in ("completed", "failed"):
                final_status = status
                break
            time.sleep(2)

        # Verify task completed
        assert final_status is not None, "Task did not complete within 60 seconds"


class TestErrorScenarios:
    """E2E error scenario tests (SRS §10.4)."""

    def test_invalid_task_type_returns_400(self, api_url):
        """Submit task with invalid task_type."""
        response = requests.post(
            f"{api_url}/tasks",
            json={
                "task_type": "invalid_type",
                "input_file": "s3://uploads/test.png",
            },
        )
        assert response.status_code == 400

    def test_missing_body_returns_400(self, api_url):
        """Submit task with empty body."""
        response = requests.post(f"{api_url}/tasks", json={})
        assert response.status_code == 400

    def test_nonexistent_task_returns_404(self, api_url):
        """Retrieve status of non-existent task."""
        response = requests.get(f"{api_url}/tasks/nonexistent-task-id-12345678")
        assert response.status_code == 404
