"""Adds up the graphics memory that Star Deck's pictures would take, with each row padded as the watch pads it.

uv run --no-project demos/tern/art/star/budget.py
"""
import math

import plan as K

ROW, SURFACE = 64, 136
# Without the largest pictures, and without the smallest.
NO_LARGE, NO_SMALL = ("head", "railing", "flight", "shutter"), ("jambl", "jambr", "sill", "head", "flight", "shutter")


def buffer(wide, high, bytes_=2):
    return math.ceil(wide * bytes_ / ROW) * ROW * high + SURFACE


def walls():
    out = {}
    for part, tall in K.HEIGHTS.items():
        total = 0
        for size, wide in enumerate(K.SIZES):
            if size == 0 and part in NO_LARGE or size == 2 and part in NO_SMALL:
                continue
            high = math.ceil(tall * K.ROWS_PER_SQUARE[size])
            total += 3 * buffer(wide * 7, high) if size < 2 else 21 * buffer(wide, high)
        out[f"wall: {part}"] = total
    return out


ROWS = {
    **walls(),
    "floor, 56 pixels a square": buffer(588, 588),
    "ceiling, 40 pixels a square": buffer(420, 420),
    "gallery floor, 48 pixels a square": buffer(168, 168),
    "three plans that the floors are turned into": 3 * buffer(240, 186),
    "planet": buffer(400, 400),
    "gun, one light, soft edges": buffer(236, 222, 4),
    "pedestals, 2 x 7 sides": 14 * buffer(80, 93),
    "bench, 16 sides": 16 * buffer(128, 28),
    "telescope, 16 pictures": 16 * buffer(88, 80),
    "lamp and mug": buffer(96, 64) + 8 * buffer(48, 37),
    "halos, floor shine": sum(buffer(n, n) for n in (48, 96, 176, 48, 96)) + buffer(64, 64, 4) + buffer(32, 64, 4),
}

if __name__ == "__main__":
    for name, size in ROWS.items():
        print(f"{name:48} {size / 1e6:6.3f} MB")
    print(f"{'in all':48} {sum(ROWS.values()) / 1e6:6.3f} MB")
