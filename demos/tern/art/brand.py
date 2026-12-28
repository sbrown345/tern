"""Tern's pictures for its repository, as the Juice design has them, and the app's icon in the watch's menu. The words on them are HEADER_SAYS and SOCIAL_SAYS.

uv run --with pillow --with numpy demos/tern/art/brand.py
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from letters import BIRD, FINE, HERE, face

OUT = HERE.parents[2] / "assets" / "tern"
WHITE, LIT = (255, 255, 255), (238, 238, 238)
# Each line under the name: what it says, how large it is and its colour.
HEADER_SAYS = []
SOCIAL_SAYS = [("Night shift. Just me, and twelve sleepers.", 40, LIT), ("A game for the Garmin fēnix 9 Pro", 30, LIT)]
PICTURE_DOWN = 0.46
WASH_REACH = (0.68, 0.85)
WASH = [(0, (16, 21, 23, 0.78)), (0.58, (16, 21, 23, 0.48)), (1, (10, 14, 16, 0.76))]
NAME_APART = 0.22
ICON_WIDE, WATCH_ICON = 512, 65


def bird(wide, colour=WHITE):
    unit = wide * FINE / (2 * max(x for x, _ in BIRD))
    top = max(y for _, y in BIRD)
    big = Image.new("L", (wide * FINE, round((top - min(y for _, y in BIRD)) * unit)))
    ImageDraw.Draw(big).polygon([(big.width / 2 + s * x * unit, (top - y) * unit) for s, half in ((1, BIRD), (-1, BIRD[::-1])) for x, y in half], fill=255)
    return coloured(big.resize((wide, round(big.height / FINE)), Image.BOX), colour)


def coloured(mask, colour):
    made = Image.new("RGBA", mask.size, colour + (0,))
    made.putalpha(mask)
    return made


def words(say, family, weight, size, apart, colour):
    """A line of text, how far down its capitals start and how high they are."""
    f = face(family, weight, size * FINE)
    cap, over = -f.getbbox("H", anchor="ls")[1], round(size * 0.3) * FINE
    big = Image.new("L", (round(sum(f.getlength(c) + apart * size * FINE for c in say) - apart * size * FINE), over + cap + over))
    draw, x = ImageDraw.Draw(big), 0
    for c in say:
        draw.text((x, over + cap), c, font=f, fill=255, anchor="ls")
        x += f.getlength(c) + apart * size * FINE
    return coloured(big.resize((round(big.width / FINE), round(big.height / FINE)), Image.BOX), colour), over // FINE, round(cap / FINE)


def laid(on, it, x, y, blur=0, dark=0.0):
    if blur:
        shade = Image.new("L", on.size)
        shade.paste(it.getchannel("A"), (x, y + 2))
        on.alpha_composite(coloured(shade.filter(ImageFilter.GaussianBlur(blur / 2)).point(lambda v: round(v * dark)), (0, 0, 0)))
    on.alpha_composite(it, (x, y))


def station(wide, high):
    picture = Image.open(HERE / "ui" / "front.jpg").convert("RGB").resize((wide, wide), Image.LANCZOS)
    top = round((wide - high) * PICTURE_DOWN)
    a = np.asarray(picture.crop((0, top, wide, top + high))).astype(np.float32)
    y, x = np.mgrid[:high, :wide] + 0.5
    out = np.hypot((x / wide - 0.5) / WASH_REACH[0], (y / high - 0.5) / WASH_REACH[1])
    r, g, b, much = (np.interp(out, [s for s, _ in WASH], [c[i] for _, c in WASH])[..., None] for i in range(4))
    a = a * (1 - much) + np.concatenate([r, g, b], 2) * much
    return Image.fromarray(np.clip(a + 0.5, 0, 255).astype(np.uint8)).convert("RGBA")


def banner(wide, high, bird_wide, name_size, gap, says):
    made = station(wide, high)
    mark = bird(bird_wide)
    parts = [(mark, 0, mark.height, 12, 0.65), (*words("TERN", "Orbitron", 600, name_size, NAME_APART, LIT), 16, 0.75)]
    parts += [(*words(say, "RobotoMono", 400, size, -0.01, colour), 12, 0.85) for say, size, colour in says]
    y = (high - sum(tall for _, _, tall, _, _ in parts) - gap * (len(parts) - 1)) // 2
    for it, over, tall, blur, dark in parts:
        laid(made, it, (wide - it.width) // 2, y - over, blur, dark)
        y += tall + gap
    return made.convert("RGB")


def wordmark():
    mark = bird(300)
    name, over, cap = words("TERN", "Orbitron", 600, 96, 0.2, LIT)
    made = Image.new("RGBA", (mark.width + 52 + name.width, mark.height))
    made.alpha_composite(mark, (0, 0))
    made.alpha_composite(name, (mark.width + 52, (made.height - cap) // 2 - over))
    return made


def icon(wide):
    """The planet over the station, with the bird across it."""
    big = wide * 2
    picture = Image.open(HERE / "ui" / "front.jpg").convert("RGB").resize((big * 2, big * 2), Image.LANCZOS)
    left, top = round(big * 0.906), round(big * 0.094)
    made = picture.crop((left, top, left + big, top + big)).convert("RGBA")
    made.alpha_composite(Image.new("RGBA", made.size, (16, 21, 23, 87)))
    mark = bird(round(big * 0.877))
    made.alpha_composite(mark, ((big - mark.width) // 2, round(big * 0.332)))
    corners = Image.new("L", made.size)
    ImageDraw.Draw(corners).rounded_rectangle((0, 0, big - 1, big - 1), big * 0.2125, fill=255)
    made.putalpha(corners)
    return made.resize((wide, wide), Image.BOX)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    banner(1280, 320, 141, 56, 24, HEADER_SAYS).save(OUT / "header.png", optimize=True)
    banner(1280, 640, 236, 88, 36, SOCIAL_SAYS).save(OUT / "social.png", optimize=True)
    wordmark().save(OUT / "wordmark.png", optimize=True)
    icon(ICON_WIDE).save(OUT / "icon.png", optimize=True)
    icon(WATCH_ICON).save(HERE.parent / "resources" / "icon.png", optimize=True)
