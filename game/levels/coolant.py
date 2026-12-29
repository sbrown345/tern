"""Level 11, the coolant hall: a burst main, and the liquid metal that ran out of it. It takes the player's shape, and no shot stops it. It can be led to the break, and frozen there."""
from story import *

LEVEL = dict(
    tag="Coolant", name="11 Coolant",
    dim=(0.27, 0.31, 0.38), plates=(1, 1, 1), facing=90, pixels=28, ceiling=20, coarse=("deckrib", "door", "leakfull", "leakcold"),
    # In by a low room to a hall up to the roof, with a store on its one side and the way down on the other.
    roof=3.5, low=[(1, 1, 5, 5), (1, 7, 5, 11), (14, 3, 17, 11)],
    loft="deckup", lofts={"deckrib": "deckribup"}, tiles="deck",
    parts={"P": "deck", "B": "deckrib", "V": "coolpipe"},
    map="""
PPPPPPPPPPPPPPPPPP
PPPPPPPPPPPPPPPPPP
PPPPPVVVV3VVVVPPPP
P...P.........P..P
P.r.2.........P.hP
P.............P..P
P.a.P..B...B..P..P
PPPPP.........G..P
PPPPP.........P..P
P...P..B...B..P..P
P...D.........P..P
P.@.P.........PPXP
PPPPPPPBPPPBPPPPPP
PPPPPPPPPPPPPPPPPP
""",
    lamps=[(2, 3, "amber"), (2, 9, "amber"), (6, 9, "blue"), (12, 9, "blue"), (6, 4, "blue"), (12, 3, "blue"), (13, 6, "amber"), (16, 5, "amber"), (16, 9, "amber")],
    props={"2": ["deckswitch1", "deckswitch0"], "3": ["leak", "leakfull", "leakcold"]},
    # The way down is a lift, and this is the wall that goes by.
    descent=((17, 2, 7), [0x93A3CC, 0x93A3CC, 0xD3B99E, 0xFEEFDF, 0xFEEFDF], ["deck", "coolpipe"]),
    models=("silver",), silver=dict(at=(9, 7), leak=("3", (9, 10), "spray")),
    flight=flight([(0, 1.4, 3.5, 120, 0), (900, 1.5, 3.2, 105, 0)], glide=1200),
    gives=dict(cells=30, charges=3),
    light=88,
    things=dict(
        spray=dict(at=(9.5, 10.80, 0.62), sprite="steam0", size=0.8),
        chill1=dict(at=(9.2, 10.75, 0.5), sprite="steam0", size=1.1, shown=False),
        chill2=dict(at=(9.8, 10.75, 0.7), sprite="steam0", size=1.1, shown=False),
    ),
    scenes=dict(
        ride=film(
            5200,
            eyes=[(0, HERE), (700, 16.0, 4.5, 90, 0), (5200, 16.0, 4.5, 90, 0)],
            cues=[(700, sound("SERVO")), (900, descend()), (900, shake()), (1500, caption("To the reactor", 3000)), (4800, sound("LOCKED")), (5050, leave())],
        ),
        # The pool gets up.
        rises=film(
            5200,
            eyes=[(0, HERE), (900, 7.6, 5.6, 45, 0), (1700, 7.6, 5.6, 45, 0), (4300, 7.9, 5.9, 45, 0), (5200, HERE)],
            cues=[(0, screen("", 0)), (1500, metal(1)), (1500, sound("SERVO")), (2700, speak("myshape")), (5000, mark("risen"))],
        ),
        held=film(
            6800,
            eyes=[(0, HERE), (700, 9.5, 8.3, 0, 0), (4600, 9.5, 8.7, 0, 0), (6800, HERE)],
            cues=[(0, sound("DOOR")), (0, thing("chill1", 1)), (0, thing("chill2", 1)), (1500, sound("LOCKED")), (2100, lamps(100, 1400)), (2100, sound("POWER")), (2600, speak("itheld")), (4700, thing("chill1", 0)), (4700, thing("chill2", 0)), (5000, open_((14, 6))), (5600, screen("Coolant on", 2600, "The way down is open"))],
        ),
    ),
    script=[
        when(start, scene("opening"), screen("No coolant", 2600, "The main has burst"), speak("coolant")),
        # A link can lead to the store without the hall.
        when(enter(5, 3, 7, 6), mark("near")),
        when(enter(1, 3, 3, 6), mark("near")),
        when(done("near"), scene("rises")),
        # Not in the scene, as one that is cut short shows no signs.
        when(done("risen"), screen("Lead it to the leak", 5000, "Then shoot it there")),
        when(plugged, sound("LOCKED"), speak("tomend")),
        when(press("2"), freeze()),
        when(enter(15, 3, 16, 3), scene("ride")),
        when(frozen, prop("2", 1), scene("held")),
    ],
)
