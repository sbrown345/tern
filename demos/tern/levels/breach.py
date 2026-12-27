"""Level 8, The Breach: rooms with no doors left between them, round a hall that a bulkhead cuts in two. Every way is one that the player blows open, and machines shut it again."""
from story import *

LEVEL = dict(
    tag="Breach", name="8  THE BREACH",
    dim=(0.27, 0.28, 0.34), plates=(1, 1, 1), facing=0, pixels=28, ceiling=20, coarse=("ribs", "crack", "hull", "mended", "shelves"),
    small=("heavy",),
    # The hall goes up to the roof. The rooms beside it, and what is torn out of the hull, are as low as a room.
    roof=3.5, low=[(1, 1, 5, 11), (13, 1, 17, 11), (7, 11, 12, 12)],
    loft="loft", lofts={"ribs": "loftribs", "W": "loftwin"},
    map="""
PPPPPPPPPPPPPPPPPP
PPPPPP*******PPPPP
PPBPPP3HHHHH3PPBPP
P...P........P...P
B..rK..b.ob..Kh..B
P...P........P...P
P.d.P.dd.bd.dP..rP
PPPPPPPWPKPWPPPPPP
P...P.o......P...P
PPKPP........PPKPP
P...PB......BP...P
P...K...d....K..aP
P@..P......b.P.hrP
PPPPPPPPWPWPPPPPPP
""",
    lamps=[(2, 1, "amber"), (2, 9, "blue"), (6, 2, "amber"), (11, 5, "amber"), (15, 2, "amber"), (15, 8, "blue"), (9, 9, "green"), (6, 9, "amber"), (12, 9, "amber")],
    props={"3": ["air1", "panel"]},
    hull={(9, 11): "3"},
    looks={(7, 9): 180, (10, 9): 180, (6, 7): 180, (12, 7): 180, (8, 2): 270, (11, 1): 270},
    groups={(7, 9): "guards", (10, 9): "guards", (6, 7): "wings", (12, 7): "wings", (7, 7): "late", (9, 7): "late", (10, 7): "late", (2, 7): "menders", (8, 2): "menders", (11, 1): "scout"},
    mends="menders", scripted_end=True, outlook=0,
    flight=flight([(0, 3.4, 3.6, 215, 0), (900, 3.0, 3.2, 215, 0)], glide=1300),
    gives=dict(cells=30, charges=4),
    light=80,
    things={f"can{n}": dict(at=(x, y, 0.3), sprite="canister", facing=60 * n, shown=False) for n, (x, y) in enumerate([(7.6, 8.4), (11.2, 8.7), (8.4, 7.6), (10.7, 7.8), (6.4, 9.2)])},
    scenes=dict(
        # The air goes, and takes all that is loose with it, and then the player.
        torn=film(
            13000,
            eyes=[(0, 9.5, 7.8, 0, 0), (3400, 9.5, 7.9, 0, 0), (4600, 9.4, 8.8, 352, 0), (5500, 9.5, 10.2, 7, 0), (6200, 9.5, 11.6, 0, 0), (13000, 9.5, 11.6, 0, 0)],
            cues=[(0, screen("", 0)), (0, shake()), (0, flicker(2600)), (100, ghost("late", 0)), *[(100, thing(f"can{n}", 1)) for n in range(5)], *[(t, burst(x, 11)) for t, x in ((0, 9), (450, 8), (750, 10), (1100, 7), (1400, 11))], (300, gale(9.5, 12.7)), (1900, fall()), (1900, sound("DEAD")), (3300, lamps(20, 1500)), (6000, blink(200, 500, 500)), (6350, space(6650)), (8200, speak("alltwelve")), (13000, leave())],
        ),
    ),
    script=[
        when(start, scene("opening"), ghost("late", 1), speak("breach"), screen("NO WAY\nTHROUGH", 2600, "CUT THE CRACKED WALLS")),
        when(enter(5, 1, 12, 6), wake("scout")),
        when(enter(5, 8, 12, 10), rush("guards", 5), wake("wings"), wake("guards")),
        *[when(broke(x, 11), mark("torn")) for x in range(7, 12)],
        when(done("torn"), scene("torn")),
        when(killed("guards"), mark("clear"), screen("LAST WALL", 2600, "THE SLEEPERS ARE BEHIND IT"), speak("lastwall")),
    ],
)
