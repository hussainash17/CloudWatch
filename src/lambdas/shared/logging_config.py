"""
Structured JSON logging configuration for CloudTasker Lambda functions.
NFR-009: All Lambda invocations MUST emit structured JSON logs to CloudWatch.
"""

import json
import logging
import sys


class JSONFormatter(logging.Formatter):
    """Format log records as JSON for CloudWatch structured logging."""

    def format(self, record):
        log_entry = {
            "timestamp": self.formatTime(record),
            "level": record.levelname,
            "logger": record.name,
            "message": record.getMessage(),
            "function": record.funcName,
            "line": record.lineno,
        }

        # Include exception info if present
        if record.exc_info and record.exc_info[0]:
            log_entry["exception"] = self.formatException(record.exc_info)

        # Include extra fields
        if hasattr(record, "task_id"):
            log_entry["task_id"] = record.task_id

        if hasattr(record, "task_type"):
            log_entry["task_type"] = record.task_type

        return json.dumps(log_entry, default=str)


def setup_logging(name: str, level: int = logging.INFO) -> logging.Logger:
    """
    Configure structured JSON logging for a Lambda function.
    Returns a configured logger instance.
    """
    logger = logging.getLogger(name)
    logger.setLevel(level)

    # Avoid adding duplicate handlers
    if not logger.handlers:
        handler = logging.StreamHandler(sys.stdout)
        handler.setFormatter(JSONFormatter())
        logger.addHandler(handler)

    return logger
