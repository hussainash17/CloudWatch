"""
process_task Lambda handler (Step Functions: ProcessTask state).
FR-017: Execute task-type-specific processing logic.
Uses a pluggable processor registry for extensibility.
"""

import os

from shared.logging_config import setup_logging
from processors import get_processor

logger = setup_logging(__name__)


def handler(event, context):
    """
    Step Functions state handler for ProcessTask.
    Delegates to the appropriate processor based on task_type.
    """
    task_id = event.get("task_id")
    task_type = event.get("task_type")
    local_path = event.get("local_path")
    parameters = event.get("parameters", {})

    logger.info("Processing task", extra={"task_id": task_id, "task_type": task_type})

    # Get the processor for this task type
    processor = get_processor(task_type)
    if not processor:
        raise ValueError(f"No processor registered for task_type: {task_type}")

    # Execute processing
    output_path = processor.process(
        input_path=local_path,
        parameters=parameters,
        task_id=task_id,
    )

    output_size = os.path.getsize(output_path) if os.path.exists(output_path) else 0
    logger.info(
        "Task processed",
        extra={"task_id": task_id, "output_path": output_path, "output_size": output_size},
    )

    return {
        **event,
        "output_local_path": output_path,
        "output_size": output_size,
    }
