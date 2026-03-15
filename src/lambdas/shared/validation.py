"""
Input validation for CloudTasker API requests.
FR-002: Validate required fields: task_type, input_file, parameters.
"""

SUPPORTED_TASK_TYPES = [
    "image_resize",
    "document_convert",
    "report_generate",
    "data_transform",
]


def validate_task_payload(body: dict) -> str | None:
    """
    Validate the task submission payload.
    Returns an error message string if validation fails, None if valid.
    """
    if not body:
        return "Request body is empty"

    # Required fields
    if "task_type" not in body:
        return "Missing required field: task_type"

    if "input_file" not in body:
        return "Missing required field: input_file"

    # task_type validation
    if body["task_type"] not in SUPPORTED_TASK_TYPES:
        return f"Unsupported task_type: {body['task_type']}. Supported types: {', '.join(SUPPORTED_TASK_TYPES)}"

    # input_file format validation
    input_file = body["input_file"]
    if not isinstance(input_file, str) or not input_file.startswith("s3://"):
        return "input_file must be a valid S3 URI (s3://bucket/key)"

    # parameters validation (optional but must be dict if provided)
    if "parameters" in body and not isinstance(body["parameters"], dict):
        return "parameters must be a JSON object"

    return None


def validate_task_id(task_id: str) -> str | None:
    """
    Validate task_id format.
    Returns an error message if invalid, None if valid.
    """
    if not task_id:
        return "task_id is required"

    if len(task_id) < 8:
        return "Invalid task_id format"

    return None
