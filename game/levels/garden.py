"""Level 2, the Garden: a hall of plants round a lake, long since gone wild. A visor shows it as it was, and where its two lamps are. They have to shine on the vines over the gate."""
from story import *

GATE = (9.5, 11.95, 0.85)

LEVEL = dict(
    tag="Garden", name="2 Garden",
    haze=0.035, roofhaze=0.0, dim=(0.56, 0.72, 0.74), plates=(1, 1, 1), facing=20, pixels=28, ceiling=22, ashlar="panel",
    # In through a potting room as low as a man, then out under the sky. The way down to the drain is low again.
    roof=3.5, low=[(1, 1, 8, 4), (9, 1, 15, 4)],
    loft="gloom", lofts={},
    parts={"P": "wild", "c": "wildbed"}, coarse=("greens", "door", "ribs", "shelves", "panel", "wilds", "planter"), then="214 days ago",
    # Which squares have a floor of its own, and where in them grass grows.
    lawns=[(4, 4, 15, 12)], grass=[(3.9, 9.7, 7.6, 12.1), (11.4, 9.7, 15.1, 12.1), (3.9, 3.9, 5.6, 5.8), (13.0, 3.9, 15.1, 5.8), (3.9, 5.2, 4.5, 7.8), (14.5, 5.2, 15.1, 7.8)],
    torn=[(11, 9)], pane=(9.5, 12, 0, 0.84, 0.42, 0.1),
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
    lamps=[(5, 10, "dusk"), (13, 10, "dusk"), (5, 5, "dusk"), (13, 5, "dusk"), (9, 4, "dusk"), (3, 2, "amber"), (6, 2, "green"), (11, 2, "green")],
    # As it was.
    alarm=[(5.5, 10.5, "sun"), (13.5, 10.5, "sun"), (5.5, 5.5, "sun"), (13.5, 5.5, "sun"), (9.5, 4.5, "sun"), (3.5, 2.5, "amber"), (6.5, 2.5, "sun"), (11.5, 2.5, "sun")], alarm_dim=1.45,
    props={"1": ["ivylamp", "sunlamp"], "2": ["ivylamp", "sunlamp"], "9": ["vines1", "vines0"]},
    things=dict(
        bush1=dict(at=(6.5, 9.5, 0.86), sprite="bush"), bush2=dict(at=(12.5, 9.5, 0.86), sprite="bush"),
        bush3=dict(at=(6.5, 5.5, 0.86), sprite="bush"), bush4=dict(at=(12.5, 5.5, 0.86), sprite="bush"),
        tree1=dict(at=(4.5, 11.5, 0.62), sprite="tree", solid=True), tree2=dict(at=(14.5, 11.5, 0.62), sprite="tree", solid=True),
        visor=dict(at=(7.4, 5.1, 0.17), sprite="helmet", facing=200),
        # The machines looked after the beds.
        keeper1=dict(at=(5.4, 7.6, 1.15), sprite="flyer", size=0.4, facing=270, shown=False, then=True), keeper2=dict(at=(12.4, 6.6, 1.05), sprite="flyer", size=0.4, facing=170, shown=False, then=True),
        ship=dict(at=(9.3, 11.93, 0.78), sprite="spark0", frames=2, size=0.07, glow=0.2, shown=False),
        sparks=dict(at=(11.5, 9.5, 3.4), sprite="spark0", frames=2, size=0.3, glow=1.4, now=True),
    ),
    flight=flight([(0, 1.5, 2.5, 95, 0)], glide=1100),
    light=100, armed=True,
    motes=(4, 4, 15, 12, 0.4, 2.4, 0.14, 0xFFF0C0),
    # At first each lamp shines on the lake.
    beams=[((4.05, 8.5, 0.98), (8.0, 6.6, 0.0), GATE), ((14.95, 8.5, 0.98), (11.0, 6.6, 0.0), GATE)],
    scenes=dict(
        # The vines let go once both lamps are on them. Then the Keeper puts the lamps and the sky out, and something moves among the stars.
        gate=film(12600, [(0, 9.5, 9.4, 0, 0), (2400, 9.5, 9.7, 0, 0), (4600, 9.5, 11.0, 0, 0), (12600, 9.5, 11.05, 0, 0)],
                  [(0, visor(0)), (1700, prop("9", 1)), (1700, sound("SERVO")), (4600, beam(-1)), (4600, lamps(30, 500)), (4600, sound("DEAD")), (5200, thing("ship", 1)), (5200, slide("ship", 0.4, 0.06, 5000)), (6000, speak("ship")), (9900, sound("LOCKED")), (9900, speak("donotopen", ON_SIGN)), (9900, screen("Do not\nopen", 2600, "The Drain leads on")), (10300, thing("ship", 0)), (12500, lamps(60, 900)), (12500, open_((11, 3)))]),
        # The room turns into what it was, from its top down.
        visor=film(6400, [(0, HERE), (900, 7.9, 4.7, 312, -0.2), (1500, 7.9, 4.7, 312, -0.2), (2500, 8.6, 4.4, 5, 0), (6400, 9.6, 4.6, -8, 0)],
                   [(900, speak("visor")), (1300, thing("visor", 0)), (1300, sound("PICKUP")), (3300, visor(1)), (3300, sound("SERVO")), (4100, speak("summer")), (6400, say("Swipe up: visor off"))]),
        # Cuts, as nobody can see from over the lake.
        turn1=film(2800, [(0, 7.4, 4.6, 2, 0), (2800, 7.4, 4.6, 12, 0)], [(0, visor(0)), (500, beam(0)), (500, sound("SERVO")), (2800, say("Swipe down: visor"))]),
        turn2=film(2800, [(0, 11.6, 4.6, 358, 0), (2800, 11.6, 4.6, 348, 0)], [(0, visor(0)), (500, beam(1)), (500, sound("SERVO"))]),
    ),
    script=[
        when(start, scene("opening"), speak("garden")),
        when(enter(8, 10, 10, 11), screen("Gate\novergrown", 2800, "Find both lamps"), speak("vines"), unless=["both"]),
        when(enter(6, 4, 10, 5), mark("worn"), scene("visor")),
        when(enter(4, 6, 4, 8), speak("ivy"), needs=["worn"], unless=["one"]),
        when(press("1"), prop("1", 1), mark("one"), scene("turn1")),
        when(press("2"), prop("2", 1), mark("two"), scene("turn2")),
        when(done("two"), mark("both"), needs=["one"]),
        when(done("one"), mark("both"), needs=["two"]),
        when(enter(4, 4, 14, 11), scene("gate"), needs=["both"]),
    ],
)
