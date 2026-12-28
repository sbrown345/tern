"""Level 1, Blackout Stores: shelves in the dark that you circle, and a loading bay."""
from story import *

# Every number that is a place is a square, counted from the south-west corner.
# Beside the mechanic, who sleeps on the floor by the bench, then round behind them as they sit up. The player opens their eyes and stands up.
INTO = flight([(0, 3.36, 2.27, 285, 0), (2500, 3.34, 2.42, 275, 0), (3900, 2.95, 3.5, 205, 0)], glide=1100, low=-0.37, up=1400, does=[("sleep", 1300), ("rise",)])
# The emergency lamps, in the order they come on: up the middle aisle, then by the stairs and on the way to the wall that breaks.
RED = [(5.5, 4.1), (4.1, 6.4), (6.9, 8.4), (1.12, 7.4), (9.88, 7.5), (11.5, 4.1)]

LEVEL = dict(
    tag="Stores", name="1 Blackout Stores",
    dim=(0.30, 0.31, 0.35), plates=(1, 1, 1), facing=180, pixels=28, ceiling=16, ashlar="panel", coarse=("ribs", "hull", "crate", "door", "crack", "footing", "flight"),
    # A hall and a loading bay with racks up to the roof. The workshop, the way between them and the lock are as low as a room.
    roof=3.5, low=[(1, 1, 10, 4), (10, 4, 12, 7), (12, 9, 17, 12), (16, 5, 17, 6)],
    # Its pictures fill all the room there is.
    unpaired=("panel", "loft"),
    loft="loft", lofts={"ribs": "loftribs", "shelves": "racks", "arrow": "racks", "W": "loftwin"},
    map="""
PPPPPPPPPPPPPPPPPP
PPPB1BPP2PPPPPPPPP
P.........BP...YPP
P.........PP...GXP
B.........PPBKBPPP
P..SJ..S..B..od.WP
Pd.S.a.S.dB..d..WP
B..S...S....B...3P
P..S.h....B....oHO
P.........P.....PP
B...PPB..BPP...BPP
P.@.PPPPPPPPPPPPPP
P...PPPPPPPPPPPPPP
PPPPPPPPPPPPPPPPPP
""",
    zones="""
                  
                  
 ^^^^^^___  ___   
 ^^^^^^___  _____ 
 n________    _   
 n________ _____  
 _________ _____  
 ___________ ___  
 _________ _____  
 _________ _____  
 ___   __   ___   
 ___              
 ___              
                  
""",
    alarm=RED,
    lamps=[(2, 10, "amber"), (7, 10, "amber"), (1, 6, "amber"), (8, 6, "amber"), (7, 3, "amber"), (12, 5, "amber"), (14, 7, "amber"), (13, 10, "green"), (2, 2, "amber")],
    props={"1": ["fuse1", "fuse0"], "2": ["screen"], "3": ["air1", "panel"]},
    hull={(16, 5): "3"},
    looks={(1, 7): 0, (9, 7): 200},
    groups={(14, 8): "first", (13, 7): "second"},
    flight=INTO,
    things=dict(
        bench=dict(at=(2.5, 1.2, 0.0), sprite="bench", solid=True),
        yours=dict(at=(2.33, 1.31, 0.45), sprite="cup", facing=300),
        wrens=dict(at=(2.68, 1.14, 0.45), sprite="cup", facing=70),
        gun=dict(at=(8.5, 3.5, 0.24), sprite="gunlying", facing=60, glow=1.5),
        **{f"red{n}": dict(at=(x, y, 1.15), sprite="eye1", size=0.2, glow=1.1, burns=2.4, shown=False) for n, (x, y) in enumerate(RED, 1)},
        sparks=dict(at=(4.5, 11.88, 1.86), sprite="spark0", frames=2, size=0.3, glow=1.7),
    ),
    light=100, armed=False,
    scenes=dict(
        opening=film(
            17800,
            eyes=[(0, 3.36, 2.27, 285, 0), (4800, INTO), (17800, HERE)],
            # A first knock wakes them, and the second takes the power.
            cues=[(0, space(4800)), (5700, sound("STOMP")), (5700, shake()), (5750, lamps(60, 80)), (5950, lamps(100, 200)),
                  (11800, shake()), (11800, sound("BOOM")), (11900, slide("yours", 0.2, 0.0, 800)), (12400, lamps(55, 60)), (12600, lamps(100, 60)), (12800, sound("POWER")), (12800, lamps(30, 500)), (13400, crew(4400)), (14600, speak("stores")), (15800, caption("Night 61", 2000))],
        ),
        # Black, then one red lamp after the other. The last ones show who came in meanwhile.
        blackout=film(
            11400,
            eyes=[(0, HERE), (1500, HERE), (2400, 5.3, 10.2, 180, 0), (8600, 5.4, 9.9, 180, 0), (9200, 8.5, 10.7, 0, 0), (11400, 8.5, 10.7, 0, 0)],
            cues=[(0, lamps(10, 60)), (0, sound("DEAD")), (100, shake()), (1000, stand("first", 5.6, 7.3, 0)), (1000, stand("second", 4.9, 5.4, 0)), *[(t, act) for n, t in enumerate((3300, 4300, 5300, 6300, 6300, 6300), 1) for act in (thing(f"red{n}", 1), sound("LOCKED"))], (6300, alarm(1)), (6300, lamps(20, 60)), (7300, sound("SERVO")), (7300, wake("second")), (8900, speak("stay", ON_SIGN)), (9100, screen("Stay where\nyou are", 2200, "You have air.")), (11400, listen(1))],
        ),
    ),
    script=[
        when(start, scene("opening"), listen(0)),
        when(enter(7, 3, 9, 4), arm(), thing("gun", 0), sound("KEY")),
        when(shot("1"), prop("1", 1), thing("sparks", 0), open_((15, 10)), mark("power"), scene("blackout")),
        # One comes up to the box, and the other waits below.
        when(enter(1, 4, 9, 8), wake("first"), needs=["power"]),
        # Somebody has put the power back.
        when(enter(12, 4, 15, 8), sound("POWER"), alarm(0), lamps(100, 900), *[thing(f"red{n}", 0) for n in range(1, 7)], needs=["power"]),
        when(enter(13, 10, 14, 11), screen("No power", 2600, "Fuse by the shelves"), sound("LOCKED"), speak("fuse"), unless=["power"]),
    ],
)
