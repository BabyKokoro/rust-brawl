"""Cuts the pictures of the drivers for the game from the ones that tools/blender/concepts_drivers renders.

Usage: python3 tools/ui/prepare_people.py folder
The folder holds r_raze.png and the others for the garage, and stand_raze.png and the others for the rest.
"""

import os
import sys

from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "ui")
SHAPE = 404 / 262  # The room for a face in the garage.
STAND = (480, 960)  # Everybody has the same scale, and the boots at the same height.
FACE = 160
HEADS = {"raze": (247, 4, 296), "slick": (237, 4, 280), "warden": (250, 2, 292), "magpie": (238, 2, 290)}  # Left, top and side in the portrait.


def save(picture, name):
    picture.save(os.path.join(OUT, f"{name}.webp"), quality=88, method=6)


def load(name):
    return Image.open(os.path.join(sys.argv[1], f"{name}.png")).convert("RGBA")


def portrait(who):
    picture = load(f"r_{who}")
    top = max(picture.getbbox()[1] - 12, 0)
    height = round(picture.width / SHAPE)
    save(picture.crop((0, top, picture.width, top + height)).resize((740, round(740 / SHAPE)), Image.LANCZOS), f"driver_{who}")


def standing(who):
    """With a soft shadow below the boots, because the stage of the lobby cannot cast one."""
    picture = load(f"stand_{who}")
    left, _, right, feet = picture.getbbox()
    width, height = picture.size
    middle = (left + right) // 2
    moved = Image.new("RGBA", picture.size)
    moved.paste(picture, (width // 2 - middle, round(height * 0.985) - feet))
    shadow = Image.new("L", picture.size)
    ImageDraw.Draw(shadow).ellipse((width * 0.16, height * 0.925, width * 0.84, height * 0.99), fill=190)
    ground = Image.new("RGBA", picture.size, (8, 6, 26, 255))
    ground.putalpha(shadow.filter(ImageFilter.GaussianBlur(width * 0.022)))
    ground.alpha_composite(moved)
    save(ground.resize(STAND, Image.LANCZOS), f"stand_{who}")


def face(who):
    left, top, side = HEADS[who]
    picture = Image.open(os.path.join(OUT, f"driver_{who}.webp")).convert("RGBA")
    save(picture.crop((left, top, left + side, top + side)).resize((FACE, FACE), Image.LANCZOS), f"face_{who}")


for who in ("raze", "slick", "warden", "magpie"):
    if os.path.exists(os.path.join(sys.argv[1], f"r_{who}.png")):
        portrait(who)
    standing(who)
    face(who)
