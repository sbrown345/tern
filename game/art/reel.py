# /// script
# dependencies = ["pillow"]
# ///
"""Cuts the pictures of the end's film into strips that the watch unpacks one a frame. `hand.py` runs this after it has made the pictures, and it runs alone too: `uv run game/art/reel.py`."""
import io
import json
from pathlib import Path

from PIL import Image

APP = Path(__file__).resolve().parents[1]
FROM = APP / "resources" / "farewell"
TO = FROM / "reel"
# How long one strip may take to unpack: while the capsule shuts slowly, and while Tern flies away.
EARLY_MS, LATE_MS, LATE_FROM = 28.0, 8.0, "ternfar1"
# The early pictures are JPEGs, which take a quarter of the room. The late ones aren't, as a JPEG takes 2 ms longer to begin with. Garmin's compiler makes JPEGs about as large as this quality does.
QUALITY = 75
ROWS = 4
STRIPS_A_FUNCTION = 64
# So that no edge of the window shows as it shakes.
PORT_GROWS, PORT_SHAKES = 1.02, 4


def names():
    """In the order that the film needs them, as in Finale.mc."""
    tern, tern_far, petrel, petrel_far, *_ = json.loads((FROM / "poses.json").read_text())
    return ["port", "planet", *(f"tern{i}" for i in range(len(tern))), *(f"ternfar{i}" for i in range(len(tern_far))), *(f"petrelfar{i}" for i in reversed(range(len(petrel_far)))), *(f"petrel{i}" for i in range(len(petrel))), "petrelend", "rim"]


def packed(picture):
    out = io.BytesIO()
    picture.save(out, "PNG", optimize=True)
    return out.getvalue()


def jpeg_bytes(picture):
    out = io.BytesIO()
    solid = picture.convert("RGBA")
    Image.alpha_composite(Image.new("RGBA", solid.size, (0, 0, 0, 255)), solid).convert("RGB").save(out, "JPEG", quality=QUALITY)
    return len(out.getvalue())


def seen(picture):
    """Without what can't be seen: that takes as long to unpack as the rest. Returns its left too."""
    if picture.mode != "RGBA":
        return picture, 0
    alpha = picture.getchannel("A")
    left, _, right, _ = alpha.getbbox() or (0, 0, 1, 1)
    bare = Image.composite(picture, Image.new("RGBA", picture.size), alpha.point(lambda a: 255 if a else 0))
    return bare.crop((left, 0, right, picture.height)), left


def takes(picture, early):
    """In ms, from mj's profile: Resource.decodeJpeg or Resource.decodePng."""
    if early:
        return 3.67 + 0.6138e-3 * picture.width * picture.height + 1.455e-3 * jpeg_bytes(picture)
    return 1.45 + 0.386e-3 * picture.width * picture.height + 0.8019e-3 * len(packed(picture))


def main():
    TO.mkdir(exist_ok=True)
    for old in TO.glob("*.png"):
        old.unlink()
    early, sizes, rows = True, [], []
    for name in names():
        if name == LATE_FROM:
            early = False
        whole = Image.open((APP / "resources" / "kit" if name == "planet" else FROM) / f"{name}.png")
        if name == "port":
            # A picture drawn at its own size takes the watch half as long as a scaled one.
            edge = whole.width * (1 - 1 / PORT_GROWS) / 2
            whole = whole.transform((whole.width + 2 * PORT_SHAKES, whole.height), Image.Transform.AFFINE, (1 / PORT_GROWS, 0, edge - PORT_SHAKES / PORT_GROWS, 0, 1 / PORT_GROWS, edge), Image.Resampling.BILINEAR)
        top, lefts = 0, []
        while top < whole.height:
            foot = min(top + ROWS, whole.height)
            while foot < whole.height:
                more = min(foot + ROWS, whole.height)
                if takes(seen(whole.crop((0, top, whole.width, more)))[0], early) > (EARLY_MS if early else LATE_MS):
                    break
                foot = more
            strip, left = seen(whole.crop((0, top, whole.width, foot)))
            (TO / f"{len(rows)}.png").write_bytes(packed(strip))
            lefts.append(left)
            rows.append(f'    <bitmap id="Reel{len(rows)}" filename="reel/{len(rows)}.png" dithering="none" automaticPalette="false" packingFormat="{"jpg" if early else "png"}"/>')
            top = foot
        sizes.append([whole.width, whole.height, int(whole.mode == "RGBA"), *lefts])
    (FROM / "farewell.xml").write_text("<resources>\n<drawables>\n" + '    <bitmap id="FarOwn" filename="own.png" dithering="none" automaticPalette="false" packingFormat="jpg"/>\n' + "\n".join(rows) + '\n</drawables>\n<jsonData id="FarPoses" filename="poses.json"/>\n<jsonData id="ReelSizes" filename="reel.json"/>\n</resources>\n')
    (FROM / "reel.json").write_text(json.dumps(sizes, separators=(",", ":")))
    # monkeyc 9.3 breaks down over one (:extendedCode) function with all of them.
    parts = [range(at, min(at + STRIPS_A_FUNCTION, len(rows))) for at in range(0, len(rows), STRIPS_A_FUNCTION)]
    joined = "".join(f"    all.addAll(reelStrips{i}());\n" for i in range(1, len(parts)))
    lists = "".join(f"\n(:extendedCode)\nfunction reelStrips{i}() as Array<ResourceId> {{\n    return [{', '.join(f'Rez.Drawables.Reel{k}' for k in part)}] as Array<ResourceId>;\n}}\n" for i, part in enumerate(parts))
    (APP / "source" / "ReelStrips.mc").write_text(f"""// Written by art/reel.py.
import Toybox.Lang;

(:extendedCode)
function reelStrips() as Array<ResourceId> {{
    var all = reelStrips0();
{joined}    return all;
}}
{lists}""")
    print(len(rows), "strips of", len(sizes), "pictures")


if __name__ == "__main__":
    main()
