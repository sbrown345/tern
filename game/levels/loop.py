"""Level 6, The Loop: crew rooms that the station turns while you walk, until you go back. Then a room of screens that a row of tables cuts in two, so that only the linker leads across, and a hall whose traps are set off from there."""
from story import *

# What stands behind the player from the third time round. Only the screen shows it, until they look for themselves.
CAUGHT = (4.2, 3.6)
LINKS = screen("Linker", 5000, "Shoot two walls, walk through")

LEVEL = dict(
    tag="Loop", name="6 The Loop",
    dim=(0.30, 0.30, 0.34), plates=(1, 1, 1), facing=0, pixels=28, ceiling=20, coarse=("ribs", "door", "locker", "bunk", "table", "shelves", "crack"),
    small=("heavy",),
    # The beds and the way in are as low as a room, and so are the two ends of the hall. The rest goes up to the roof.
    roof=3.5, low=[(1, 1, 2, 6), (2, 3, 3, 4), (8, 3, 9, 4), (14, 3, 16, 4), (7, 9, 8, 10), (3, 1, 8, 2), (9, 1, 14, 2), (8, 6, 10, 13), (15, 6, 17, 13)],
    loft="loft", lofts={"ribs": "loftribs", "watcha": "watchup", "watchb": "watchup", "live1": "watchclue", "E": "watchclue"},
    parts={"c": "table", "Y": "locker", "J": "bunk", "Z": "watcha", "O": "watchb", "S": "shelves"},
    map="""
PZO3OZPPPPPPPPPPPP
Z......Z.....b...P
O......1...o.....P
Z......O...B..B..P
O......G.d....o..P
ZccccccZ.b.B..B..P
O......2...o.....P
O......O....b...XP
PGPPYYYPPYYYPPPPPP
P.P.....P.....PPPP
P@D.....D.....D.PP
P.6.....4.....5PPP
P.P.....P.....PPPP
PPPJJJJJPJJJJJPPPP
""",
    # Past the tables, where only a link leads.
    apart="bdGX",
    lamps=[(1, 2, "amber"), (5, 3, "amber"), (11, 3, "amber"), (3, 11, "amber"), (3, 7, "amber"), (9, 9, "blue"), (12, 11, "amber"), (13, 7, "amber"), (16, 7, "green")],
    props={"1": ["live1", "live0"], "2": ["live1", "live0"], "3": ["live0"], "4": ["live0"], "5": ["live0"], "6": ["live0"]},
    # Once past the second room's middle the player is back in the first, six squares west, with the doors as they were. Its doors from west to east.
    loop=dict(at=11.0, back=6, below=5, doors=[(2, 3), (8, 3), (14, 3)]),
    looks={(9, 8): 90},
    # The one at (9, 8) is moved to the crew rooms.
    groups={(9, 8): "behind", (13, 12): "north", (12, 6): "south", (9, 9): "wing"},
    patrols={"north": [(12.5, 12.5), (12.5, 9.8)], "south": [(12.5, 6.5), (12.5, 9.2)], "wing": [(9.5, 10.5), (13.5, 9.5), (9.5, 8.5)]},
    cameras=dict(
        crew=(3.2, 1.3, 1.25, 50, 0.2),
        north=(10.3, 12.7, 1.35, 140, 0.32), south=(10.3, 6.3, 1.35, 40, 0.32),
        watch=(1.3, 6.4, 1.6, 25, 0.25),
    ),
    feeds=dict(
        crewa=dict(at=(7, 2), wall="E", camera="crew"), crewb=dict(at=(13, 2), wall="E", camera="crew"),
        one=dict(at=(6, 11), wall="E", camera="north"), two=dict(at=(6, 7), wall="E", camera="south"), you3=dict(at=(3, 12), wall="N", camera="watch"),
    ),
    things=dict(
        linker=dict(at=(2.5, 7.25, 0.24), sprite="charges", facing=20, glow=1.3),
        chair1=dict(at=(6.4, 4.4, 0.26), sprite="chair", facing=200), down2=dict(at=(11.4, 4.2, 0.13), sprite="chairdown", facing=120),
        down1=dict(at=(5.4, 4.2, 0.13), sprite="chairdown", facing=120, shown=False), odd1=dict(at=(4.5, 1.6, 0.26), sprite="chair", facing=0, shown=False), odd2=dict(at=(10.5, 1.6, 0.26), sprite="chair", facing=0, shown=False),
        helmet=dict(at=(3.9, 9.0, 0.77), sprite="helmet", facing=340),
    ),
    flight=flight([(0, 1.25, 1.2, 8, 0), (700, 1.3, 1.45, 6, 0)], glide=1500),
    gives=dict(cells=24, charges=2),
    light=90,
    scenes=dict(
        # Up the wall to the clue, then to the screens that are live.
        # It ends before the linker, which the player then can't miss. Straight on from there a far wall holds a link, but the door and the buttons' screens hold none.
        screens=film(7400, [(0, HERE), (1100, 2.6, 7.6, 62, -0.22), (2900, 2.6, 7.6, 66, -0.22), (4300, 4.6, 7.5, 88, 0), (5800, 4.6, 7.5, 90, 0), (7400, 1.6, 6.2, 40, 0)], [(400, sound("POWER")), (1300, speak("twelve")), (3300, screen("Watch room", 2300, "Red buttons set off traps")), (7300, stay(1.6, 6.2, 40))]),
        helmet=film(5200, [(0, HERE), (900, 3.5, 10.1, 160, 0.12), (2200, 3.4, 10.1, 165, 0.05), (3400, 3.5, 10.9, 0, 0), (5200, 3.5, 11.0, 0, 0)],
                    [(1500, thing("helmet", 0)), (1500, sound("PICKUP")), (1700, speak("helmet")), (3000, screen("Out across\nthe Star Deck", 2200, "Through the hall")), (5000, open_((7, 9)))]),
    ),
    script=[
        when(start, scene("opening"), ghost("behind", 1), speak("loop")),
        when(enter(1, 4), screen("Watch room\nshut", 2200, "Try the crew rooms"), unless=["free"]),
        # What is in the second room has to be what is in the first once it has come round.
        when(round_(1), thing("chair1", 0), thing("down1", 1), thing("down2", 0), thing("odd2", 1), flicker(700), shake(), sound("SERVO"), speak("sameroom")),
        when(round_(2), thing("down1", 0), thing("odd1", 1), thing("odd2", 0), stand("behind", *CAUGHT, 90), mark("caught"), flicker(1100), shake(), sound("SERVO")),
        when(round_(3), thing("odd1", 0), flicker(700), shake(), sound("SERVO"), screen("Go back", 2600, "It turns the rooms"), speak("goback")),
        when(faces(270), ghost("behind", 0), wake("behind"), flicker(900), sound("HURT"), mark("seen"), needs=["caught"]),
        when(killed("behind"), mark("free"), open_((1, 5)), screen("Watch room\nopen", 2600, "West, then north")),
        when(enter(1, 6, 6, 7), scene("screens")),
        when(press("1"), prop("1", 1), blast(11, 11), sound("POWER")),
        when(press("2"), prop("2", 1), blast(11, 7), sound("POWER")),
        # Everything else in the near half of the room lies past these two squares.
        when(enter(2, 6, 2, 7), drum("linker"), thing("linker", 0), mark("linker"), LINKS),
        # For whoever turns back without a way across.
        when(enter(1, 6, 1, 7), LINKS, needs=["linker"], unless=["across"]),
        when(enter(1, 9, 6, 11), mark("across"), scene("helmet")),
        when(enter(8, 6, 15, 12), wake("north"), wake("south"), wake("wing")),
    ],
)
