"""
Unit tests for get_task_status Lambda handler.
Tests FR-006 through FR-009.
"""

import json
import os
import pytest

import boto3
from moto import mock_aws


@mock_aws
class TestGetTaskStatus:
    """Test suite for get_task_status Lambda handler."""

    def setup_method(self):
        """Set up DynamoDB table with test data."""
        self.dynamodb = boto3.resource("dynamodb", region_name="us-east-1")
        self.table = self.dynamodb.create_table(
            TableName=os.environ["DYNAMODB_TABLE"],
            KeySchema=[{"AttributeName": "task_id", "KeyType": "HASH"}],
            AttributeDefinitions=[
                {"AttributeName": "task_id", "AttributeType": "S"},
            ],
            BillingMode="PAY_PER_REQUEST",
        )

        # Seed a test task
        self.table.put_item(Item={
            "task_id": "test-task-123",
            "task_type": "image_resize",
            "status": "completed",
            "input_file": "s3://uploads/test.png",
            "output_file": "s3://results/test-task-123/test.png",
            "created_at": "2024-01-15T10:30:00Z",
            "completed_at": "2024-01-15T10:31:05Z",
        })

    def _make_event(self, task_id: str) -> dict:
        return {"pathParameters": {"task_id": task_id}}

    def test_existing_task_returns_200(self):
        """FR-006/FR-007: Returns task status with all fields."""
        from get_task_status.handler import handler

        response = handler(self._make_event("test-task-123"), None)

        assert response["statusCode"] == 200
        body = json.loads(response["body"])
        assert body["task_id"] == "test-task-123"
        assert body["status"] == "completed"
        assert body["result_url"] == "s3://results/test-task-123/test.png"
        assert body["created_at"] == "2024-01-15T10:30:00Z"
        assert body["completed_at"] == "2024-01-15T10:31:05Z"

    def test_unknown_task_returns_404(self):
        """FR-008: 404 for unrecognized task_id."""
        from get_task_status.handler import handler

        response = handler(self._make_event("nonexistent-task"), None)

        assert response["statusCode"] == 404
        body = json.loads(response["body"])
        assert body["error"] == "NOT_FOUND"

    def test_missing_task_id_returns_400(self):
        """Validates task_id parameter."""
        from get_task_status.handler import handler

        response = handler({"pathParameters": {"task_id": ""}}, None)

        assert response["statusCode"] == 400

    def test_pending_task_no_result_url(self):
        """Pending task should not include result_url or completed_at."""
        from get_task_status.handler import handler

        self.table.put_item(Item={
            "task_id": "pending-task",
            "status": "pending",
            "created_at": "2024-01-15T10:30:00Z",
        })

        response = handler(self._make_event("pending-task"), None)

        assert response["statusCode"] == 200
        body = json.loads(response["body"])
        assert body["status"] == "pending"
        assert "result_url" not in body
        assert "completed_at" not in body
