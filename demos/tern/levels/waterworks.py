"""Level 4, Waterworks: a flooded hall split by a pit, with a ledge on one side and a dry bank on the other."""
from story import *

LEVEL = dict(
    tag="Waterworks", name="4  WATERWORKS",
    dim=(0.27, 0.30, 0.36), plates=(1, 1, 1), facing=45, pixels=30, ceiling=20, ashlar="panel",
    # In from a low pump room to a hall with the water at its feet, and out by ways as low as a room.
    roof=3.5, low=[(1, 2, 5, 5), (11, 2, 17, 5)],
    loft="loft", lofts={"ribs": "loftribs", "W": "loftwin"},
    parts={"Z": "crack"}, coarse=("crack", "pipes", "flight", "footing", "hull"),
    small=("heavy",),
    map="""
PPPPPPPPPPPPPPPPPP
PP1VPPPWPPWBPPWPPP
P....vvvvv......PP
P....vvvvv.....dZP
P....vvvvv......PP
P....vvvvv.....bPP
P..PPVVVVV......PP
P..PP~~~~~.r..b.PP
P..PP~~~~~......PP
2....~~~~~PYKPV.VP
P..@.~~~~~PP.PP.3P
P....~~~~~PPXPP.HO
PPPPPPPPPPPPPPPPPP
PPPPPPPPPPPPPPPPPP
""",
    zones="""
                  
                  
 ^^^^___________  
 ^^^^___________  
 ^^^^___________  
 ^^^^___________  
 nn       ______  
 nn  ___________  
 nn  ___________  
 _________  _  _  
 _________  _  _  
 _________  _  __ 
                  
                  
""",
    wire=((4, 10), (10, 10), (1.0, 0.78, 0.52, 0.2, 0.1, 0.04, 0.0)),
    lamps=[(2, 9, "amber"), (2, 6, "amber"), (1, 2, "amber"), (7, 5, "amber"), (8, 2, "blue"), (12, 10, "amber"), (13, 6, "amber"), (12, 3, "green"), (15, 3, "blue")],
    props={"1": ["valve1", "valve0"], "2": ["valve1", "valve0"], "3": ["air1", "panel"], "Z": ["crack", "mended"]},
    hull={(16, 2): "3"},
    looks={(15, 10): 90, (15, 8): 270, (14, 6): 180},
    groups={(15, 8): "heavies", (14, 6): "heavies", (15, 10): "mender"},
    # Far off across the hall's corner, then round to the mechanic's back.
    flight=flight([(0, 1.3, 2.4, 5, 0), (300, 1.3, 2.4, 5, 0), (1300, 1.6, 2.5, 55, 0)], glide=1100),
    things=dict(
        jet1=dict(at=(4.9, 10.85, 1.0), sprite="steam0", size=1.1),
        jet2=dict(at=(4.9, 10.15, 1.0), sprite="steam0", size=1.1),
        shut=dict(at=(4.3, 10.5, 1.9), sprite="grip0", size=0.5),
        free=dict(at=(4.3, 10.5, 1.9), sprite="grip1", size=0.5, shown=False),
        # On the bank where the zip line lands, before the heavies.
        arc=dict(at=(11.6, 9.3, 0.24), sprite="charges", facing=30, glow=1.3),
        weld=dict(at=(15.85, 10.5, 0.8), sprite="spark0", frames=2, size=0.3, glow=1.4),
    ),
    gives=dict(cells=24),
    script=[
        when(enter(1, 9, 4, 11), scene("steam"), speak("waterworks")),
        when(enter(11, 8, 12, 9), drum("arc"), thing("arc", 0)),
        when(landed, scene("mended")),
        when(press("1"), prop("1", 1), sound("LOCKED"), mark("one"), scene("first")),
        when(press("2"), prop("2", 1), sound("LOCKED"), mark("two"), scene("second")),
        when(done("two"), mark("clear"), needs=["one"]),
        when(done("one"), mark("clear"), needs=["two"]),
        when(done("clear"), thing("shut", 0), thing("free", 1)),
    ],
    scenes=dict(
        # The machine that was welding gets its plate on, and takes no notice of who watches.
        mended=film(4300, [(0, HERE), (800, 14.2, 9.4, 58, 0), (3500, 14.2, 9.4, 58, 0), (4300, HERE)], [(2100, prop("Z", 1)), (2100, thing("weld", 0)), (2100, sound("LOCKED"))]),
        # The handle behind the steam, then the two valves that let it out.
        steam=film(5600, [(0, HERE), (700, 2.9, 10.4, 88, 0), (1900, 2.9, 10.4, 88, 0), (2700, 2.5, 10.3, 0, 0), (3500, 2.5, 10.3, 0, 0), (4300, 1.9, 4.6, 272, 0), (5000, 1.9, 4.6, 272, 0), (5600, HERE)]),
        first=film(2700, [(0, HERE), (600, 2.9, 10.4, 88, 0), (2100, 2.9, 10.4, 88, 0), (2700, HERE)], [(1000, sound("DOOR")), (1000, thing("jet1", 0))]),
        second=film(2700, [(0, HERE), (600, 2.9, 10.4, 88, 0), (2100, 2.9, 10.4, 88, 0), (2700, HERE)], [(1000, sound("DOOR")), (1000, thing("jet2", 0))]),
    ),
    # The zip line can't be taken before this.
    needs_wire="clear",
    # It mends a hole, and minds nothing else.
    deaf="mender",
)
