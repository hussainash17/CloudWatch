"""
Processor registry for task-type-specific processing.
Maps task_type strings to processor instances.
"""

from processors.base import BaseProcessor
from processors.image_resize import ImageResizeProcessor

# Processor registry — add new processors here
_PROCESSORS: dict[str, BaseProcessor] = {
    "image_resize": ImageResizeProcessor(),
}


def get_processor(task_type: str) -> BaseProcessor | None:
    """Get the processor for a given task_type."""
    return _PROCESSORS.get(task_type)


def list_supported_types() -> list[str]:
    """List all registered task types."""
    return list(_PROCESSORS.keys())
