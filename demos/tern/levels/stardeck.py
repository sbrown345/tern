"""Level 7, the Star Deck: a dark room with one side of glass. Two breakers roll its shutters up, and the ship that was to fetch everybody goes by."""
from story import *

DRIFTS = [("cup", 4.6, 6.3), ("cup", 4.9, 6.5), ("canister", 7.3, 10.6), ("canister", 11.4, 9.6), ("helmet", 9.6, 7.8), ("canister", 6.4, 5.6), ("cup", 12.6, 6.4), ("canister", 9.8, 5.6)]
HIGH = {"cup": 0.09, "canister": 0.3, "helmet": 0.09}

LEVEL = dict(
    tag="Stardeck", name="7  STAR DECK",
    dim=(0.24, 0.27, 0.36), plates=(1, 1, 1), facing=0, pixels=28, ceiling=20, coarse=("deckrib", "door", "glassl", "glassr"),
    # The way in and the two bays are as low as a room.
    roof=3.5, low=[(1, 1, 17, 5), (1, 9, 3, 10), (15, 9, 17, 10), (15, 6, 17, 7)],
    loft="deckup", lofts={"deckrib": "deckribup", "deckpipe": "deckpipeup", "glassl": "glasslup", "glassr": "glassrup"}, glass=("glassl", "glassr"), tiles="deck",
    parts={"P": "deck", "B": "deckrib", "V": "deckpipe"},
    map="""
PPPPPPPPPPPPPPPPPP
PPP************PPP
PPP..d...d..d..PPP
PPV............VPP
P1..............2P
PPP..B......B..PPP
PPV.r.......h..VPP
PPP............GXP
PPP............PPP
PPPPBPPPDPPPPBPPPP
PPPP.a.....r..PPPP
PPPV..........VPPP
PPPP....@.....PPPP
PPPPPPPPPPPPPPPPPP
""",
    lamps=[(5, 2, "amber"), (12, 2, "amber"), (2, 9, "amber"), (15, 9, "amber"), (16, 6, "green"), (4, 5, "blue"), (13, 5, "blue")],
    alarm=[(x + 0.5, 11.5, "planet") for x in range(3, 15, 2)] + [(x + 0.5, 9.5, "planet") for x in (4, 7, 10, 13)] + [(2.5, 9.5, "amber"), (15.5, 9.5, "amber"), (16.5, 6.5, "green"), (5.5, 2.5, "amber"), (12.5, 2.5, "amber")], alarm_dim=1.6,
    props={"1": ["deckswitch1", "deckswitch0"], "2": ["deckswitch1", "deckswitch0"]},
    groups={(5, 11): "shoal", (9, 11): "shoal", (12, 11): "shoal"},
    outlook=0, outlook_up=0.34, deck=(3, 15, 12),
    flight=flight([(0, 6.0, 1.5, 60, 0), (900, 6.4, 1.4, 30, 0)], glide=1200),
    gives=dict(cells=30, charges=3),
    light=70,
    things={f"loose{n}": dict(at=(x, y, HIGH[what]), sprite=what, facing=70 * n) for n, (what, x, y) in enumerate(DRIFTS)},
    scenes=dict(
        # The sun comes up behind the ship. The machines hang at the glass, and are only shapes against the planet.
        window=film(
            14300,
            eyes=[(0, HERE), (1500, 9.0, 7.6, 0, 0), (5600, 9.0, 8.0, 0, 0), (8200, 9.0, 6.2, 0, 0), (9800, 9.0, 6.4, 0, 0), (12300, 8.7, 6.4, 8, 0), (14300, 8.7, 6.4, 0, 0)],
            cues=[(0, ghost("shoal", 0)), (0, sound("POWER")), (0, screen("", 0)), (600, shutters(3200)), (2600, dawn(6200)), (4700, alarm(1)), (4700, lamps(100, 2600)), (6600, petrel()), (7400, speak("petrel")), (10400, speak("notstopping")), (10800, lamps(50, 2600)), (13100, shake()), (13100, sound("BOOM")), (13300, adrift()), (13300, stay(8.7, 6.4, 0)), (14300, wake("shoal"))],
        ),
    ),
    script=[
        when(start, scene("opening"), ghost("shoal", 1), screen("STAR DECK", 2400, "FIND BOTH BREAKERS"), speak("stardeck")),
        when(press("1"), prop("1", 1), sound("LOCKED"), mark("west")),
        when(press("2"), prop("2", 1), sound("LOCKED"), mark("east")),
        when(done("west"), speak("onemore"), unless=["east"]),
        when(done("east"), speak("onemore"), unless=["west"]),
        when(done("west"), scene("window"), mark("lit"), needs=["east"]),
        when(done("east"), scene("window"), mark("lit"), needs=["west"]),
        when(killed("shoal"), open_((15, 6)), sound("DOOR"), screen("DOOR OPEN", 2400, "THE SUN GAVE IT POWER"), speak("sunlight")),
    ],
)
