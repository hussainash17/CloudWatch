"""
Abstract base processor for CloudTasker task processing.
All task-type processors must inherit from this class.
"""

from abc import ABC, abstractmethod


class BaseProcessor(ABC):
    """Base class for task processors."""

    @abstractmethod
    def process(self, input_path: str, parameters: dict, task_id: str) -> str:
        """
        Process the input file and return the path to the output file.

        Args:
            input_path: Path to the downloaded input file in /tmp
            parameters: Task-specific configuration parameters
            task_id: Unique task identifier for output naming

        Returns:
            Path to the processed output file in /tmp
        """
        pass
