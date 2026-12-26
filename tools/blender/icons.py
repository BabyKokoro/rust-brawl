"""Cuts the app icons from a rendered logo.

Usage: python3 tools/blender/icons.py /tmp/logo.png
"""

import os
import sys

from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "ui")
logo = Image.open(sys.argv[1]).convert("RGB")


def rounded(size):
    big = size * 4
    mask = Image.new("L", (big, big))
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, big - 1, big - 1), int(big * 0.2), fill=255)
    icon = logo.resize((size, size), Image.LANCZOS)
    icon.putalpha(mask.resize((size, size), Image.LANCZOS))
    return icon


for size in (144, 512):
    rounded(size).save(os.path.join(OUT, f"icon_{size}.png"))
# Apple devices round the corners themselves and do not accept transparency.
logo.resize((180, 180), Image.LANCZOS).save(os.path.join(OUT, "icon_180.png"))
