"""
Unit tests for create_task Lambda handler.
Tests FR-001 through FR-005.
"""

import json
import os
import pytest
from unittest.mock import patch, MagicMock

import boto3
from moto import mock_aws


@mock_aws
class TestCreateTask:
    """Test suite for create_task Lambda handler."""

    def setup_method(self):
        """Set up DynamoDB table and SQS queue mocks."""
        # DynamoDB
        self.dynamodb = boto3.resource("dynamodb", region_name="us-east-1")
        self.table = self.dynamodb.create_table(
            TableName=os.environ["DYNAMODB_TABLE"],
            KeySchema=[{"AttributeName": "task_id", "KeyType": "HASH"}],
            AttributeDefinitions=[
                {"AttributeName": "task_id", "AttributeType": "S"},
            ],
            BillingMode="PAY_PER_REQUEST",
        )

        # SQS
        self.sqs = boto3.client("sqs", region_name="us-east-1")
        queue = self.sqs.create_queue(QueueName="test-queue")
        os.environ["SQS_QUEUE_URL"] = queue["QueueUrl"]

    def _make_event(self, body: dict) -> dict:
        return {"body": json.dumps(body)}

    def test_valid_submission_returns_201(self):
        """FR-005: Returns 201 Created with task_id and status pending."""
        from create_task.handler import handler

        event = self._make_event({
            "task_type": "image_resize",
            "input_file": "s3://uploads/test.png",
            "parameters": {"width": 400, "height": 300},
        })

        response = handler(event, None)

        assert response["statusCode"] == 201
        body = json.loads(response["body"])
        assert "task_id" in body
        assert body["status"] == "pending"
        assert "created_at" in body

    def test_missing_task_type_returns_400(self):
        """FR-002: Validates required field task_type."""
        from create_task.handler import handler

        event = self._make_event({
            "input_file": "s3://uploads/test.png",
        })

        response = handler(event, None)

        assert response["statusCode"] == 400
        body = json.loads(response["body"])
        assert body["error"] == "VALIDATION_ERROR"
        assert "task_type" in body["message"]

    def test_missing_input_file_returns_400(self):
        """FR-002: Validates required field input_file."""
        from create_task.handler import handler

        event = self._make_event({
            "task_type": "image_resize",
        })

        response = handler(event, None)

        assert response["statusCode"] == 400
        body = json.loads(response["body"])
        assert body["error"] == "VALIDATION_ERROR"
        assert "input_file" in body["message"]

    def test_unsupported_task_type_returns_400(self):
        """FR-002: Validates task_type is supported."""
        from create_task.handler import handler

        event = self._make_event({
            "task_type": "unsupported_type",
            "input_file": "s3://uploads/test.png",
        })

        response = handler(event, None)

        assert response["statusCode"] == 400
        body = json.loads(response["body"])
        assert "Unsupported" in body["message"]

    def test_invalid_json_returns_400(self):
        """Handles malformed JSON body."""
        from create_task.handler import handler

        event = {"body": "not-json"}

        response = handler(event, None)

        assert response["statusCode"] == 400

    def test_task_persisted_to_dynamodb(self):
        """FR-003: Task metadata persisted to DynamoDB."""
        from create_task.handler import handler

        event = self._make_event({
            "task_type": "image_resize",
            "input_file": "s3://uploads/test.png",
            "parameters": {"width": 400},
        })

        response = handler(event, None)
        task_id = json.loads(response["body"])["task_id"]

        # Verify DynamoDB record
        item = self.table.get_item(Key={"task_id": task_id})["Item"]
        assert item["task_type"] == "image_resize"
        assert item["status"] == "pending"
        assert item["input_file"] == "s3://uploads/test.png"

    def test_task_enqueued_to_sqs(self):
        """FR-004: Task published to SQS queue."""
        from create_task.handler import handler

        event = self._make_event({
            "task_type": "image_resize",
            "input_file": "s3://uploads/test.png",
            "parameters": {"width": 400},
        })

        handler(event, None)

        # Verify SQS message
        messages = self.sqs.receive_message(
            QueueUrl=os.environ["SQS_QUEUE_URL"],
            MaxNumberOfMessages=1,
        )
        assert len(messages.get("Messages", [])) == 1
