"""Cuts the portraits of the drivers for the garage from the pictures of tools/blender/concepts_drivers.

Usage: python3 tools/ui/prepare_people.py folder-with-r_raze.png-and-the-others
"""

import os
import sys

from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "ui")
SHAPE = 404 / 262  # The room for a face in the garage.

for who in ("raze", "slick", "warden", "magpie"):
    picture = Image.open(os.path.join(sys.argv[1], f"r_{who}.png")).convert("RGBA")
    top = max(picture.getbbox()[1] - 12, 0)
    height = round(picture.width / SHAPE)
    face = picture.crop((0, top, picture.width, top + height)).resize((740, round(740 / SHAPE)), Image.LANCZOS)
    face.save(os.path.join(OUT, f"driver_{who}.webp"), quality=88, method=6)
