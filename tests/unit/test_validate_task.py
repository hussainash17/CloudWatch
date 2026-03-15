"""
Unit tests for validate_task Lambda handler.
Tests FR-015.
"""

import json
import os
import pytest

import boto3
from moto import mock_aws


@mock_aws
class TestValidateTask:
    """Test suite for validate_task Lambda handler."""

    def setup_method(self):
        """Set up S3 bucket with test file."""
        self.s3 = boto3.client("s3", region_name="us-east-1")
        self.s3.create_bucket(Bucket="uploads")
        self.s3.put_object(Bucket="uploads", Key="test.png", Body=b"fake-image-data")

    def test_valid_task_passes(self):
        """Valid task with existing S3 file passes validation."""
        from validate_task.handler import handler

        event = {
            "task_id": "test-123",
            "task_type": "image_resize",
            "input_file": "s3://uploads/test.png",
        }

        result = handler(event, None)

        assert result["validation_status"] == "passed"
        assert result["bucket"] == "uploads"
        assert result["key"] == "test.png"

    def test_missing_file_raises_error(self):
        """Missing S3 file raises FileNotFoundError."""
        from validate_task.handler import handler

        event = {
            "task_id": "test-123",
            "task_type": "image_resize",
            "input_file": "s3://uploads/nonexistent.png",
        }

        with pytest.raises(Exception):
            handler(event, None)

    def test_unsupported_task_type_raises_error(self):
        """Unsupported task_type raises ValueError."""
        from validate_task.handler import handler

        event = {
            "task_id": "test-123",
            "task_type": "unsupported_type",
            "input_file": "s3://uploads/test.png",
        }

        with pytest.raises(ValueError, match="Unsupported"):
            handler(event, None)
