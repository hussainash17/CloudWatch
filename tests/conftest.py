"""
Global test configuration and fixtures for CloudTasker.
"""

import os
import sys
import pytest

# Add src/lambdas to Python path for imports
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "src", "lambdas"))

# Set test environment variables
os.environ.setdefault("ENVIRONMENT", "test")
os.environ.setdefault("AWS_REGION", "us-east-1")
os.environ.setdefault("AWS_DEFAULT_REGION", "us-east-1")
os.environ.setdefault("AWS_ACCESS_KEY_ID", "test")
os.environ.setdefault("AWS_SECRET_ACCESS_KEY", "test")
os.environ.setdefault("DYNAMODB_TABLE", "cloudtasker-test-tasks")
os.environ.setdefault("SQS_QUEUE_URL", "http://localhost:4566/000000000000/test-queue")
os.environ.setdefault("S3_UPLOADS_BUCKET", "cloudtasker-test-uploads")
os.environ.setdefault("S3_RESULTS_BUCKET", "cloudtasker-test-results")
os.environ.setdefault("SNS_COMPLETED_TOPIC_ARN", "arn:aws:sns:us-east-1:000000000000:test-completed")
os.environ.setdefault("SNS_FAILED_TOPIC_ARN", "arn:aws:sns:us-east-1:000000000000:test-failed")
