"""The Trial Room, off the story's way, where a new idea is tried before a place in the story gets it. Now: a charge that comes at the player among other threats, and a wall that can be blown open and is mended."""
from story import *

LEVEL = dict(
    tag="Trial", name="TRIAL ROOM",
    dim=(0.26, 0.28, 0.34), plates=(1, 1, 1), facing=0, pixels=30, ceiling=24, coarse=("crack", "mended"),
    map="""
PPPPPPPPPPPPPPPPPP
PPPPPPPPPPPPPPPPPP
P.........PPPPPPPP
P....b....PPPPPPPP
P..d....d.PPPPPPPP
P......o..PPPPPPPP
P.........PPPPPPPP
P.........P......P
P.........P......P
P.........P......P
P....@...rK....d.P
P.....r..XP......P
PPPPPPPPPPPPPPPPPP
PPPPPPPPPPPPPPPPPP
""",
    lamps=[(3, 10, "amber"), (8, 10, "amber"), (5, 7, "blue"), (2, 4, "amber"), (8, 4, "green"), (14, 4, "amber")],
    groups={(5, 10): "loader", (3, 9): "wings", (8, 9): "wings", (15, 3): "mender"},
    looks={(5, 10): 180, (3, 9): 180, (8, 9): 180},
    mends="mender",
    things={}, light=70, armed=True,
    cameras=dict(room=(1.35, 2.4, 1.3, 40, 0.34)),
    feeds=dict(big=dict(at=(5, 11), wall="N", camera="room"), side=dict(at=(9, 7), wall="E", camera="room")),
    motes=(1, 1, 10, 11, 0.3, 1.2, 0.33, 0xFFE2A8),
    gives=dict(cells=24, charges=2),
    script=[when(enter(1, 5, 9, 11), rush("loader", 3), wake("wings"))],
)
