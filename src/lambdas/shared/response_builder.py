"""
HTTP response builder for CloudTasker API Lambda functions.
SRS §11.4 — Standardized error response format.
"""

import json


def success(status_code: int, body: dict) -> dict:
    """Build a success response for API Gateway proxy integration."""
    return {
        "statusCode": status_code,
        "headers": {
            "Content-Type": "application/json",
            "Access-Control-Allow-Origin": "*",
        },
        "body": json.dumps(body, default=str),
    }


def error(status_code: int, error_code: str, message: str) -> dict:
    """
    Build an error response for API Gateway proxy integration.
    Format: {"error": "<CODE>", "message": "<detail>"}
    """
    return {
        "statusCode": status_code,
        "headers": {
            "Content-Type": "application/json",
            "Access-Control-Allow-Origin": "*",
        },
        "body": json.dumps({"error": error_code, "message": message}),
    }
