"""Level 5, The Tram: a yard with one track, a dark shed, and a gap that only the train crosses."""
from story import *

LEVEL = dict(
    tag="Tram", name="5  THE TRAM",
    dim=(0.26, 0.28, 0.34), plates=(1, 1, 1), facing=90, pixels=32, ceiling=24, coarse=("ribs", "door", "cabnose", "cabback", "shelves", "crack"),
    small=("heavy",),
    map="""
PPPPPPPPPPPPPPPPPP
PPP1PPPPPPPPPPPPPP
P.....PPPPPPPPPPPP
P.SS.hPPPPPPPPPPPP
PPPPDPW3WPPBPPBPPP
P...d.....Pvvv..rP
P.B...B...Pvvv.d.P
P.........2vvv.d.P
P.........Kvvv...P
P.........Pvvv...P
P.B...B...Pvvv.o.P
P..@..a.b.Pvvvb.XP
PPPPPWPPPPPBPPBYPP
PPPPPPPPPPPPPPPPPP
""",
    # The station is a hall, and the gulf is as high. The shed and the far platform's end are as low as a room.
    roof=3.5, low=[(1, 9, 6, 12), (14, 2, 17, 5)],
    loft="loft", lofts={"ribs": "loftribs", "W": "loftwin"},
    track=(5, 1, 16), button=(9, 6), ride=(2.4, 3.4),
    lamps=[(3, 7, "amber"), (8, 7, "amber"), (4, 3, "amber"), (8, 3, "amber"), (15, 6, "amber"), (15, 3, "green"), (1, 10, "blue")],
    props={"1": ["lever0", "lever1"], "2": ["button0", "button1"], "3": ["screen"]},
    looks={(4, 8): 90, (8, 2): 270, (15, 7): 270, (15, 6): 270, (14, 2): 330},
    groups={(4, 8): "yard", (8, 2): "hauler", (15, 7): "chasers", (15, 6): "chasers", (14, 2): "mender"},
    flight=flight([(0, 1.35, 2.35, 30, 0), (900, 1.35, 2.6, 92, 0)], glide=1200),
    gives=dict(cells=24, charges=2),
    light=62,
    things=dict(
        rivets=dict(at=(4.5, 10.5, 0.24), sprite="charges", facing=70, glow=1.3),
        weld=dict(at=(10.9, 5.1, 0.8), glow=1.3, shown=False),
    ),
    scenes=dict(
        smash=film(
            10200,
            eyes=[(0, HERE), (700, 7.4, 6.45, 262, 0), (1500, 7.4, 6.45, 262, 0), (2900, 7.4, 6.45, 110, 0), (5399, 7.4, 6.45, 95, 0), (5400, 14.3, 7.5, 204, 0), (7999, 14.3, 7.5, 204, 0), (8000, 7.5, 7.7, 0, 0), (10200, 7.5, 7.7, 0, 0)],
            # What the train broke, a machine beyond starts to mend.
            cues=[(300, train(5.0)), (6000, rush("mender", 0, 11.0, 5.05)), (6800, thing("weld", 1)), (7900, speak("nohull")), (8100, screen("LINE\nCLOSED", 2200, "HULL GONE AHEAD."))],
        ),
    ),
    script=[
        when(start, scene("opening"), speak("tram")),
        when(enter(4, 10), drum("rivets"), thing("rivets", 0)),
        when(press("1"), prop("1", 1), prop("2", 1), sound("POWER"), lamps(100, 700), mark("power"), wake("hauler")),
        when(press("2"), scene("smash"), mark("smashed"), needs=["power"]),
        when(done("smashed"), pace("chasers"), wake("chasers")),
        # Its next one is for the hole that they ride out of.
        when(enter(12, 5), rush("mender", 2), needs=["smashed"]),
    ],
)
