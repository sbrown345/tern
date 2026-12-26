"""Level 3, The Drain: a dark tunnel that you walk twice. A machine stands in it the first time."""
from story import *

SHUT = ["shut"]

LEVEL = dict(
    tag="Drain", name="3  THE DRAIN",
    dim=(0.5, 0.5, 0.5), plates=(1, 1, 1), roof=1.5, lantern=(206, 220, 236), facing=90, pixels=30, ceiling=24,
    parts={"P": "drain", "B": "drainpipe", "G": "draingate", "Y": "drainway"}, coarse=("draingate",), apart="b",
    # Over the first pool: from west, south to east, north.
    shaft=(7, 7, 11, 12),
    map="""
PPPPPPPPPPPPPPPPPP
PPPPPPPP2PPPBPPPPP
P....PP........PPP
1.~~.PB........PPP
P.~~.PP.~~~PP..PPP
B.......~~~PB....P
P..@....~~~PPPPPGP
PPPPBPPPPPPPP....P
PPPPPPPPPPPPYX~~.P
PPPPPPPPPPPPPPPPPP
PPbPPPPPPPPPPPPPPP
PPPPPPPPPPPPPPPPPP
PPPPPPPPPPPPPPPPPP
PPPPPPPPPPPPPPPPPP
""",
    lamps=[],
    props={"1": ["wheel1", "wheel0"], "2": ["drain", "drainpatch"]},
    groups={(2, 3): "first"},
    # The wheel at the inlet, then after the mechanic.
    flight=flight([(0, 2.3, 8.5, 311, 0), (1500, 1.9, 8.8, 311, 0), (2500, 1.35, 7.9, 100, 0), (2900, 1.35, 7.9, 100, 0)], glide=1300),
    things=dict(
        machine=dict(at=(9.5, 8.5, 0.0), sprite="giant"),
        warm=dict(at=(8.5, 11.8, 0.8), glow=1.5, shown=False),
        flares=dict(at=(14.5, 8.5, 0.24), sprite="charges", facing=40, glow=1.3),
    ),
    script=[
        when(start, scene("opening"), listen(0)),
        when(enter(7, 7, 7, 11), scene("machine")),
        when(enter(13, 8, 14, 8), drum("flares"), thing("flares", 0)),
        # Nobody sees it go.
        when(enter(15, 8, 16, 8), thing("machine", 0), prop("2", 1), thing("warm", 1), sound("LOCKED"), screen("GATE SHUT", 3200, "WHEEL AT THE INLET"), mark("shut")),
        when(enter(7, 9, 10, 11), scene("gone"), needs=SHUT),
        when(press("1"), say("IT WON'T TURN YET"), sound("LOCKED"), unless=SHUT),
        when(press("1"), prop("1", 1), open_((16, 7)), scene("behind"), needs=SHUT),
        when(killed("first"), say("THE GATE IS OPEN")),
        when(enter(13, 5, 16, 6), sound("FALLS")),
    ],
    scenes=dict(
        # The torch goes up a leg to the head, whose lamp comes on.
        machine=film(6400, [(0, HERE), (1100, 7.4, 10.9, 140, 0), (1700, 7.4, 10.9, 140, 0), (3200, 7.4, 11.3, 160, -0.4), (5700, 7.4, 11.3, 160, -0.4), (6400, HERE)],
                     [(3500, gaze()), (3500, sound("POWER"))]),
        gone=film(3000, [(0, HERE), (700, 9.3, 10.4, 332, 0), (2400, 9.0, 10.7, 332, 0), (3000, HERE)]),
        behind=film(3800, [(0, HERE), (1300, HERE), (1750, 1.5, 10.4, 122, 0), (3400, 1.5, 10.4, 122, 0), (3800, 1.5, 10.4, 122, 0)],
                    [(100, sound("DOOR")), (2300, stand("first", 4.6, 8.5, 302)), (2300, sound("POWER")), (3700, wake("first"))]),
    ),
)
