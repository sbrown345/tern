"""Level 2, the Garden: a hall of plants round a lake, under a sky that is only paint. Two lamps have to shine on the vines over the gate."""
from story import *

GATE = (9.5, 11.95, 0.85)

LEVEL = dict(
    tag="Garden", name="2  GARDEN",
    haze=0.035, roofhaze=0.0, dim=(0.66, 0.70, 0.68), plates=(1, 1, 1), facing=20, pixels=28, ceiling=22, ashlar="panel",
    # In through a potting room as low as a man, then out under the sky. The way down to the drain is low again.
    roof=3.5, low=[(1, 1, 8, 4), (9, 1, 15, 4)],
    loft="mural", lofts={},
    parts={"P": "green", "c": "planter"}, coarse=("greens", "door", "ribs", "shelves", "panel"),
    # Which squares have a floor of its own, and where in them grass grows.
    lawns=[(4, 4, 15, 12)], grass=[(3.9, 9.7, 7.6, 12.1), (11.4, 9.7, 15.1, 12.1), (3.9, 3.9, 5.6, 5.8), (13.0, 3.9, 15.1, 5.8), (3.9, 5.2, 4.5, 7.8), (14.5, 5.2, 15.1, 7.8)],
    torn=[(11, 9)],
    map="""
PPPPPPPPPPPPPPPPPP
PPPPPPPPP9PPPPPPPP
PPPP...........PPP
PPPP...........PPP
PPPP..c.....c..PPP
PPP1..~~~~~~~..2PP
PPPP..~~~~~~~..PPP
PPPP..~~~~~~~..PPP
PPPP..c.....c..PPP
PPPP...........PPP
PPPPPP..PPPGPPPPPP
BB......BB....XBBB
BS.@....SBa..hBBBB
BBSSSBBBBBBBBBBBBB
""",
    lamps=[(5, 10, "sun"), (13, 10, "sun"), (5, 5, "sun"), (13, 5, "sun"), (9, 4, "sun"), (3, 2, "amber"), (6, 2, "green"), (11, 2, "green")],
    props={"1": ["sunlamp"], "2": ["sunlamp"], "9": ["vines1", "vines0"]},
    things=dict(
        bush1=dict(at=(6.5, 9.5, 0.86), sprite="bush"), bush2=dict(at=(12.5, 9.5, 0.86), sprite="bush"),
        bush3=dict(at=(6.5, 5.5, 0.86), sprite="bush"), bush4=dict(at=(12.5, 5.5, 0.86), sprite="bush"),
        tree1=dict(at=(4.5, 11.5, 0.62), sprite="tree", solid=True), tree2=dict(at=(14.5, 11.5, 0.62), sprite="tree", solid=True),
        ship=dict(at=(9.3, 11.93, 0.78), sprite="spark0", frames=2, size=0.07, glow=0.2, shown=False),
        sparks=dict(at=(11.5, 9.5, 3.4), sprite="spark0", frames=2, size=0.3, glow=1.4),
    ),
    flight=flight([(0, 1.5, 2.5, 95, 0)], glide=1100),
    light=100, armed=True,
    motes=(4, 4, 15, 12, 0.4, 2.4, 0.19, 0xFFF0C0),
    # At first each lamp shines on the lake.
    beams=[((4.05, 8.5, 0.98), (8.0, 6.6, 0.0), GATE), ((14.95, 8.5, 0.98), (11.0, 6.6, 0.0), GATE)],
    scenes=dict(
        # The vines let go once both lamps are on them. Then the Keeper puts the lamps and the sky out, and something moves among the stars.
        gate=film(12600, [(0, 9.5, 9.4, 0, 0), (2400, 9.5, 9.7, 0, 0), (4600, 9.5, 11.0, 0, 0), (12600, 9.5, 11.05, 0, 0)],
                  [(1700, prop("9", 1)), (1700, sound("SERVO")), (4600, beam(-1)), (4600, lamps(30, 500)), (4600, sound("DEAD")), (5200, thing("ship", 1)), (5200, slide("ship", 0.4, 0.06, 5000)), (6000, speak("ship")), (9900, sound("LOCKED")), (9900, speak("donotopen")), (9900, screen("DO NOT\nOPEN", 2600, "THE DRAIN LEADS ON")), (10300, thing("ship", 0)), (12500, lamps(60, 900)), (12500, open_((11, 3)))]),
        # Cuts, as nobody can see from over the lake.
        turn1=film(2800, [(0, 7.4, 4.6, 2, 0), (2800, 7.4, 4.6, 12, 0)], [(500, beam(0)), (500, sound("SERVO"))]),
        turn2=film(2800, [(0, 11.6, 4.6, 358, 0), (2800, 11.6, 4.6, 348, 0)], [(500, beam(1)), (500, sound("SERVO"))]),
    ),
    script=[
        when(start, scene("opening"), speak("garden")),
        when(enter(8, 10, 10, 11), screen("GATE\nOVERGROWN", 2800, "TURN BOTH LAMPS"), speak("vines"), unless=["both"]),
        when(press("1"), mark("one"), scene("turn1")),
        when(press("2"), mark("two"), scene("turn2")),
        when(done("two"), mark("both"), needs=["one"]),
        when(done("one"), mark("both"), needs=["two"]),
        when(enter(4, 4, 14, 11), scene("gate"), needs=["both"]),
    ],
)
