"""Level 10, the Cold Store: the sleepers, a floor that mirrors them, and machines that make way. Nothing here can be fought. One screen is whole and finishes what the others began, and Wren is behind the frost."""
from story import *

BOTH = ["read", "wren"]

LEVEL = dict(
    tag="Cold", name="10 Cold Store",
    dim=(0.60, 0.64, 0.70), plates=(1, 1, 1), facing=0, pixels=30, ceiling=20, coarse=("cold", "own", "door", "deck"), roofhaze=0.05,
    # In by the rock's way, low and dark, to a white hall, and out by a low door.
    roof=3.5, low=[(1, 4, 5, 8), (12, 3, 17, 6)], polished=(5, 4, 12, 11),
    loft="coldup", lofts={"coldrib": "coldribup", "capsule": "capsuleup", "frozen1": "capsuleup", "frozen0": "capsuleup", "told1": "told1up", "own": "ownup"}, tiles="deck",
    parts={"P": "cold", "B": "coldrib", "V": "capsule", "J": "deck"},
    map="""
PPPPPPPPPPPPPPPPPP
PPPPPPPPPPPPPPPPPP
PPPPPPPV1VPPPPPPPP
JJJJP.......PPPPPP
JJJJP.......PPPPPP
JJJJB..d....3PPPPP
J.......b.b.2PPPPP
J.JJB....d..PPPPPP
J.JJP.......PJJJJJ
J@JJP.......G.J..J
JJJJJPPVVVPPJ...XJ
JJJJPPPPPPPPJJJJJJ
JJJJJJJJJJJJJJJJJJ
JJJJJJJJJJJJJJJJJJ
""",
    lamps=[(1, 5, "amber"), (6, 9, "white"), (10, 9, "white"), (6, 5, "white"), (10, 5, "white"), (8, 7, "white"), (14, 3, "amber")],
    props={"1": ["frozen1", "frozen0"], "2": ["told1", "told0"], "3": ["own"], "2up": ["told1up", "told0up"], "3up": ["ownup"]},
    locked=True,
    # They bar the way, and each has a place by a wall to go to.
    groups={q: "guard" for q in ((9, 6), (8, 7), (10, 7), (7, 8))}, looks={q: 270 for q in ((9, 6), (8, 7), (10, 7), (7, 8))},
    court=("guard", [(10.8, 9.8), (6.6, 4.8), (9.0, 4.8), (6.2, 9.8)]),
    # On the wall that the way in runs up to.
    ice=(1.5, 8),
    gives=dict(cells=0, charges=0),
    light=100,
    scenes=dict(
        # The station's one whole screen, sign by sign.
        read=film(
            21500,
            eyes=[(0, HERE), (900, 10.7, 7.5, 90, 0), (20300, 10.95, 7.5, 90, 0), (21500, HERE)],
            cues=[(300, prop("2", 1)), (300, prop("2up", 1)), (300, sound("POWER")),
                  (1100, screen("Stay where\nyou are", 4400, "You have air there")), (1300, speak("haveair", ON_SIGN)),
                  (6000, screen("Do not\nopen", 4600, "No air behind this door")), (6200, speak("noair", ON_SIGN)),
                  (11100, screen("Twelve left", 4300, "To keep breathing")), (11300, speak("keepbreathing", ON_SIGN)),
                  (16000, screen("Please stop", 4000)), (16200, speak("pleasestop", ON_SIGN)), (20000, arm(0))],
        ),
        wren=film(
            7200,
            eyes=[(0, HERE), (1000, 8.5, 9.3, 0, 0), (6000, 8.5, 9.0, 0, 0), (7200, HERE)],
            cues=[(600, speak("tosave")), (5600, mark("wren"))],
        ),
    ),
    script=[
        when(start, speak("coldstore")),
        when(parted, speak("theymove")),
        when(clicked, speak("wontfire")),
        when(press("2"), scene("read"), mark("read")),
        when(press("1"), wipe(), say("Wipe the frost")),
        when(wiped, prop("1", 1), speak("wren"), scene("wren")),
        when(press("3"), say("This one is empty"), sound("LOCKED")),
        *[when(done(n), speak("sheneeds"), open_((12, 4)), sound("DOOR"), screen("Send them to\nthe Petrel", 4200, "No power. Reactor below"), needs=BOTH) for n in BOTH],
    ],
)
