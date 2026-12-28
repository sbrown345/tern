"""The Workshop, off the story's way: every drum, sleeping machines to try them on, and a store behind crates that only a link leads into."""
from story import *

LEVEL = dict(
    tag="Workshop", name="Wren's Workshop",
    dim=(0.30, 0.31, 0.35), plates=(1, 1, 1), facing=0, pixels=30, ceiling=24, coarse=("hull", "crate", "door", "crack"), apart="rah",
    map="""
PPPPPPPPPPPPPPPPPP
PPB..rah.BPPPPPPPP
PP.......PPPPPPPPP
PPcccccccPPPPPPPPP
P.........D...XPPP
V.d.....d.BP.PPPPP
P...B.B...PP.oPPPP
P.b.....o.PPooPPPP
V.........BPPPPPPP
P.o.......PPPPPPPP
PB...@..bPPPPPPPPP
PPPPPPPPPPPPPPPPPP
PPPPPPPPPPPPPPPPPP
PPPPPPPPPPPPPPPPPP
""",
    lamps=[(5, 12, "blue"), (2, 8, "amber"), (8, 8, "amber"), (5, 5, "amber"), (13, 9, "green")],
    things={}, light=60, armed=True,
    # Across the room before whoever comes in, to the canister that leaks, and back.
    worker=dict(at=(4.5, 5.6, 170), does=[("wait", 1), ("walk", 6.6, 5.6), ("walk", 7.97, 6.5), ("turn", 90), ("fix", 4000), ("turn", 210), ("ready", 1200), ("walk", 6.4, 5.1), ("walk", 4.5, 5.2), ("walk", 4.5, 5.6), ("turn", 170)]),
    gives=dict(cells=60, charges=9, drums=["bolts", "charges", "arc", "rivets", "flares", "linker"]),
    script=[when(start, say("Swipe up: next drum"))],
)
