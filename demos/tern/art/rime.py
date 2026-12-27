"""The Cold Store's walls: white shells round the sleepers' capsules, two high, under frost.

tpy demos/tern/art/rime.py   paints what shows behind the glass, for the renders
"""
import math
from pathlib import Path

OUT = Path(__file__).resolve().parents[3] / "out" / "tern" / "rime"
# The glass of a capsule: left, foot, right and top.
GLASS = (0.25, 0.34, 0.75, 1.24)
UPPER = 1.66
SCREEN = (0.14, 0.58, 0.86, 2.86)
TOLD = ["STAY", "WHERE", "YOU ARE", "", "YOU HAVE", "AIR", "", "DO NOT", "OPEN", "", "NO AIR", "BEYOND"]


def paint():
    import numpy as np
    from PIL import Image, ImageDraw, ImageFilter, ImageFont
    OUT.mkdir(parents=True, exist_ok=True)
    wide, tall = 400, 720
    yy, xx = np.mgrid[0:tall, 0:wide]
    u, v = xx / wide - 0.5, yy / tall
    chance = np.random.default_rng(5)

    def noise(size):
        small = chance.random((max(2, tall // size), max(2, wide // size)))
        return np.asarray(Image.fromarray((small * 255).astype(np.uint8)).resize((wide, tall), Image.BICUBIC)) / 255

    def saved(a, name):
        Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(OUT / f"{name}.png")

    def sleeper(turn, broad):
        """Someone behind ice: only a head and shoulders that keep the light back."""
        picture = Image.new("L", (wide, tall), 0)
        d = ImageDraw.Draw(picture)
        x = wide / 2 + turn
        d.ellipse((x - 68, 150, x + 68, 330), fill=255)
        d.rectangle((x - 34, 290, x + 34, 400), fill=255)
        d.rounded_rectangle((wide / 2 - broad, 372, wide / 2 + broad, 900), 90, fill=255)
        return np.asarray(picture.filter(ImageFilter.GaussianBlur(17))) / 255

    ice = 0.5 * noise(60) + 0.3 * noise(18) + 0.2 * noise(5)
    rim = np.clip(np.maximum(abs(u) * 2, abs(v - 0.5) * 2) ** 3 * 1.1 + 0.55 * (ice - 0.5), 0, 1)
    glow = np.array([0.50, 0.78, 0.94]) * (0.95 - 0.35 * abs(v - 0.35))[..., None]
    white = np.array([0.90, 0.96, 1.0])
    for name, turn, broad in (("sleeper", -6, 138), ("other", 9, 122)):
        dark = sleeper(turn, broad)[..., None]
        seen = glow * (1 - 0.72 * dark) + np.array([0.10, 0.09, 0.09]) * dark
        saved(seen * (1 - 0.8 * rim[..., None]) + white * 0.86 * rim[..., None], name)
    thick = np.clip(0.72 + 0.5 * (ice - 0.5) + 0.3 * rim, 0, 1)[..., None]
    dark = np.clip(sleeper(0, 128) * 1.5, 0, 1)[..., None]
    frozen = (glow * (1 - 0.6 * dark)) * (1 - thick) + (1 - 0.28 * dark) * white * (0.72 + 0.4 * (ice - 0.5))[..., None] * thick
    saved(frozen, "frozen")
    face = OUT / "wren.png"
    if face.exists():
        near = Image.open(face).convert("RGB")
        side = min(near.size)
        near = np.asarray(near.crop(((near.width - side) // 2, 0, (near.width + side) // 2, side)).resize((wide, wide), Image.LANCZOS)) / 255
        seen = np.zeros((tall, wide, 3)) + 0.12
        seen[60:60 + wide] = near
        clear = np.clip(1.35 - ((u / 0.40) ** 2 + ((v - 0.36) / 0.27) ** 2) + 0.7 * (ice - 0.5), 0, 1)
        clear = np.asarray(Image.fromarray((clear * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(4)))[..., None] / 255
        saved(frozen * (1 - clear) + seen * 1.1 * clear, "wiped")
    else:
        saved(frozen * 0.9, "wiped")
    font = ImageFont.truetype(str(sorted((Path(__file__).resolve().parent).rglob("*.ttf"))[0]), 74) if [*Path(__file__).resolve().parent.rglob("*.ttf")] else ImageFont.load_default(74)
    for lit in (0, 1):
        picture = Image.new("RGB", (432, 1368), (10, 13, 17))
        d = ImageDraw.Draw(picture)
        for i, row in enumerate(TOLD):
            colour = ((255, 170, 60) if i % 7 < 3 else (255, 236, 205)) if lit else (58, 42, 26)
            d.text((216, 90 + i * 108), row if lit or i % 7 < 3 else "", fill=colour, font=font, anchor="mm")
        if lit:
            soft = picture.filter(ImageFilter.GaussianBlur(14))
            picture = Image.fromarray(np.clip(np.asarray(picture).astype(int) + (np.asarray(soft) * 0.7).astype(int), 0, 255).astype(np.uint8))
        picture.save(OUT / f"told{lit}.png")


if __name__ == "__main__":
    paint()
else:
    import bpy
    import deck as D
    import shop as S
    from shop import ball, bolt, box, disc, pipe, plate, ring, slab

    HIGH = D.HIGH

    def pane(name, at, strength=1.0):
        """What shines through a sheet of glass there, from a picture."""
        made = f"{name}-{at[1]:.2f}"
        if made not in S.MADE:
            n = S.Nodes(made)
            x0, z0, x1, z1 = at
            split = n.add("SeparateXYZ", Vector=n.where)
            place = n.add("CombineXYZ", X=n.math("DIVIDE", n.math("SUBTRACT", split.outputs["X"], x0), x1 - x0), Y=n.math("DIVIDE", n.math("SUBTRACT", split.outputs["Z"], z0), z1 - z0))
            picture = n.add("TexImage", Vector=place.outputs[0])
            picture.image = bpy.data.images.load(str(OUT / f"{name}.png"))
            n.put(n.shader, "Base Color", picture.outputs[0])
            n.put(n.shader, "Roughness", 0.25)
            n.put(n.shader, "Emission Color", picture.outputs[0])
            n.put(n.shader, "Emission Strength", strength)
            S.MADE[made] = n.material
        return made

    def back():
        box(0, 1, 0, HIGH, 0.125, 0.14, "black", 0)
        box(0, 1, 0, 0.16, -0.005, 0.13, "frame", 0.012)
        box(0, 1, 0.055, 0.095, -0.014, 0.0, "bluelight", 0.004)
        box(0, 1, 0.16, HIGH, 0.09, 0.13, "frame", 0)
        box(0, 1, HIGH - 0.16, HIGH, -0.005, 0.13, "frame", 0.012)
        box(0, 1, 1.45, 1.55, 0.0, 0.12, "frame", 0.012)

    def cold():
        """Smooth white shells, with nothing to hold on to."""
        back()
        for z0, z1 in ((0.18, 1.43), (1.57, HIGH - 0.18)):
            plate(0.012, 0.988, z0, z1, 0.012, 0.11, "snow", 0.09, 0.030)
        for z in (0.80, 2.45):
            box(0.10, 0.90, z - 0.012, z + 0.012, 0.004, 0.05, "frame", 0.004)

    def coldrib():
        back()
        for x0, x1 in ((0.012, 0.22), (0.78, 0.988)):
            for z0, z1 in ((0.18, 1.43), (1.57, HIGH - 0.18)):
                plate(x0, x1, z0, z1, 0.03, 0.11, "snow", 0.05, 0.020)
        slab([(0.24, 0), (0.76, 0), (0.70, 0.36), (0.70, 2.70), (0.84, HIGH), (0.16, HIGH), (0.30, 2.70), (0.30, 0.36)], -0.02, 0.12, "snow", 0.030)
        box(0.47, 0.53, 0.42, 2.66, -0.032, 0.0, "bluelight", 0.010)
        for z in (0.24, 1.50, 2.84):
            box(0.36, 0.64, z, z + 0.05, -0.034, 0.0, "frame", 0.008)

    def pod(z, picture, lamp="green"):
        """One capsule: a white shell with a dark rim round its glass, and the sleeper's lamp below."""
        x0, z0, x1, z1 = GLASS
        plate(0.06, 0.94, z + 0.19, z + 1.40, -0.03, 0.11, "snow", 0.20, 0.040)
        plate(x0 - 0.055, x1 + 0.055, z + z0 - 0.055, z + z1 + 0.055, -0.052, 0.0, "frame", 0.17, 0.014)
        at = (x0, z + z0, x1, z + z1)
        plate(x0, x1, z + z0, z + z1, -0.060, 0.0, pane(picture, at), 0.13, 0.006)
        for x in (0.11, 0.89):
            pipe([(x, -0.02, z + 0.34), (x, -0.02, z + 1.24)], 0.016, "steel")
        if lamp:
            disc(0.86, z + 0.27, 0.030, -0.045, 0.0, "frame", 0.004)
            ball((0.86, -0.046, z + 0.27), (0.020, 0.014, 0.020), lamp)

    def capsules(below="sleeper", above="other"):
        back()
        pod(0.0, below)
        pod(UPPER, above)

    def own():
        """The one that stands open and lit, with nobody in it."""
        back()
        plate(0.06, 0.94, 0.19, 1.40, -0.03, 0.11, "snow", 0.20, 0.040)
        plate(0.19, 0.81, 0.27, 1.31, -0.052, 0.0, "frame", 0.18, 0.014)
        plate(0.23, 0.77, 0.31, 1.27, -0.056, 0.0, "warm", 0.15, 0.006)
        for i in range(5):
            plate(0.31, 0.69, 0.39 + i * 0.16, 0.52 + i * 0.16, -0.072, 0.0, "quilt", 0.05, 0.030)
        plate(0.36, 0.64, 1.08, 1.21, -0.090, 0.0, "quilt", 0.05, 0.030)
        plate(0.70, 0.98, 0.24, 1.35, -0.19, -0.15, "snow", 0.10, 0.016)
        plate(0.20, 0.80, 1.80, 2.60, -0.02, 0.0, "frame", 0.08, 0.012)
        plate(0.24, 0.76, 1.84, 2.56, -0.03, 0.0, "warm", 0.06, 0.006)

    def told(lit):
        back()
        for x0, x1 in ((0.0, 0.10), (0.90, 1.0)):
            plate(x0 + 0.004, x1 - 0.004, 0.18, HIGH - 0.18, 0.0, 0.11, "snow", 0.02, 0.016)
        x0, z0, x1, z1 = SCREEN
        plate(x0 - 0.06, x1 + 0.06, 0.30, z1 + 0.10, -0.04, 0.05, "frame", 0.08, 0.020)
        plate(x0, x1, z0, z1, -0.052, 0.0, pane(f"told{lit}", SCREEN, 1.2 if lit else 0.8), 0.03, 0.006)
        plate(0.24, 0.76, 0.36, 0.50, -0.085, 0.0, "steel", 0.04, 0.010)
        disc(0.5, 0.43, 0.045, -0.105, 0.0, "green" if lit else "hot", 0.008)

    BUILDS = {"cold": cold, "coldrib": coldrib, "capsule": capsules, "frozen1": lambda: capsules("frozen"), "frozen0": lambda: capsules("wiped"), "own": own, "told1": lambda: told(0), "told0": lambda: told(1)}

    def model(part):
        S.materials()
        S.painted("snow", (0.86, 0.89, 0.92), (0.60, 0.66, 0.72), 0.25, 0.10, 0.010)
        S.painted("quilt", (0.88, 0.80, 0.68), (0.60, 0.50, 0.40), 0.1, 0.2, 0.010)
        S.metal("frame", (0.30, 0.34, 0.40), (0.62, 0.68, 0.74), (0.3, 0.5), 0.6, 0.4)
        S.light("warm", (1.0, 0.72, 0.38), 1.3)
        if "sun" in bpy.data.objects:
            D.light()
        if part.startswith("hall"):
            D.pair(BUILDS[part[4:]])
        elif part.endswith("up"):
            D.raised(BUILDS[{"frozenup": "capsule"}.get(part, part[:-2])], -D.LOW)
        else:
            BUILDS[part]()
