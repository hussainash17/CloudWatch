"""
Image resize processor for CloudTasker.
Handles 'image_resize' task_type processing.
"""

import os
import shutil

from processors.base import BaseProcessor


class ImageResizeProcessor(BaseProcessor):
    """
    Processor for image resize tasks.

    Parameters:
        width (int): Target width in pixels
        height (int): Target height in pixels

    Note: This is a placeholder implementation. In production, this would
    use Pillow (PIL) or similar library for actual image processing.
    For LocalStack development, it simulates processing by copying the file.
    """

    def process(self, input_path: str, parameters: dict, task_id: str) -> str:
        """Process the image file (resize simulation)."""
        width = parameters.get("width", 400)
        height = parameters.get("height", 300)

        # Output path
        _, ext = os.path.splitext(input_path)
        output_path = f"/tmp/{task_id}_resized_{width}x{height}{ext}"

        # TODO: Replace with actual image processing (Pillow)
        # from PIL import Image
        # img = Image.open(input_path)
        # img = img.resize((width, height))
        # img.save(output_path)

        # Simulation: copy input to output
        shutil.copy2(input_path, output_path)

        return output_path
