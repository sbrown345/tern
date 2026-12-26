"""Level 1, Blackout Stores: shelves in the dark that you circle, and a loading bay."""
from story import *

# Every number that is a place is a square, counted from the south-west corner.
INTO = flight([(0, 1.45, 4.4, 158, 0), (900, 1.55, 4.3, 158, 0)], glide=1400)

LEVEL = dict(
    tag="Stores", name="1  BLACKOUT STORES",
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
P..SJ..S..B..o..WP
Pd.S.a.S.dB.....WP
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
    lamps=[(2, 10, "amber"), (7, 10, "amber"), (1, 6, "amber"), (8, 6, "amber"), (7, 3, "amber"), (12, 5, "amber"), (14, 7, "amber"), (13, 10, "green"), (2, 2, "amber")],
    props={"1": ["fuse1", "fuse0"], "2": ["screen"], "3": ["air1", "panel"]},
    hull={(16, 5): "3"},
    looks={(1, 7): 0, (9, 7): 200},
    # Over the mechanic's shoulder at the bench, with the way north still ahead.
    flight=INTO,
    things=dict(
        bench=dict(at=(2.5, 1.2, 0.0), sprite="bench", solid=True),
        yours=dict(at=(2.33, 1.31, 0.45), sprite="cup", facing=300),
        wrens=dict(at=(2.68, 1.14, 0.45), sprite="cup", facing=70),
        gun=dict(at=(8.5, 3.5, 0.24), sprite="gunlying", facing=60, glow=1.5),
        sparks=dict(at=(4.5, 11.88, 1.86), sprite="spark0", frames=2, size=0.3, glow=1.7),
    ),
    light=100, armed=False,
    scenes=dict(
        opening=film(
            15000,
            eyes=[(0, 1.45, 4.4, 158, 0), (5600, INTO), (15000, HERE)],
            cues=[(0, space(5600)), (9000, shake()), (9000, sound("BOOM")), (9100, slide("yours", 0.2, 0.0, 800)), (9600, lamps(55, 60)), (9800, lamps(100, 60)), (10000, sound("POWER")), (10000, lamps(30, 500)), (10600, crew(4400)), (13000, caption("NIGHT 61", 2000))],
        ),
        lamps=film(
            7600,
            eyes=[(0, HERE), (600, 4.5, 10.3, 90, 0), (1700, 4.5, 10.3, 90, 0), (2500, 2.0, 10.4, 180, 0), (3300, 2.0, 10.4, 180, 0), (4200, 8.6, 10.3, 160, 0), (4900, 8.6, 10.3, 160, 0), (5500, 8.5, 10.7, 0, 0), (7600, 8.5, 10.7, 0, 0)],
            cues=[(300, lamps(50, 120)), (300, sound("POWER")), (2000, lamps(70, 120)), (2000, sound("DOOR")), (3700, lamps(100, 120)), (3700, sound("DOOR")), (5400, screen("STAY WHERE\nYOU ARE", 2300, "YOU HAVE AIR.")), (7600, listen(1))],
        ),
    ),
    script=[
        when(start, scene("opening"), listen(0)),
        when(enter(7, 3, 9, 4), arm(), thing("gun", 0), sound("KEY")),
        when(shot("1"), prop("1", 1), thing("sparks", 0), open_((15, 10)), mark("power"), scene("lamps")),
        when(enter(13, 10, 14, 11), screen("NO POWER", 2600, "FUSE BY THE SHELVES"), sound("LOCKED"), unless=["power"]),
    ],
)
