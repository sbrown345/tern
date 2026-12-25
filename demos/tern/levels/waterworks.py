"""Level 4, Waterworks: a flooded hall split by a pit, with a ledge on one side and a dry bank on the other."""
from story import *

LEVEL = dict(
    tag="Waterworks", name="4  WATERWORKS",
    dim=(0.27, 0.30, 0.36), plates=(1, 1, 1), roof=2.5, facing=45, pixels=30, ceiling=24,
    parts={"P": "tall", "B": "tallribs", "V": "tallpipes", "K": "tallcrack", "Z": "tallcrack"}, coarse=("ashlar", "tallcrack", "tallribs", "tallpipes", "flight", "footing", "hull"),
    map="""
PPPPPPPPPPPPPPPPPP
PP1VPPPPPPPBPPPPPP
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
    props={"1": ["valve1", "valve0"], "2": ["valve1", "valve0"], "3": ["air1", "tall"]},
    hull={(16, 2): "3"},
    looks={(15, 10): 90, (15, 8): 270, (14, 6): 180},
    groups={(15, 8): "heavies", (14, 6): "heavies", (15, 10): "mender"},
    # Far off across the hall's corner, then round to the mechanic's back.
    flight=flight([(0, 1.3, 2.4, 5, 0), (300, 1.3, 2.4, 5, 0), (1300, 1.6, 2.5, 55, 0)], glide=1100),
    things=dict(
        jet1=dict(at=(4.95, 10.75, 1.55), sprite="steam0", frames=2, size=1.1),
        jet2=dict(at=(5.35, 10.25, 1.75), sprite="steam0", frames=2, size=1.1),
        weld=dict(at=(15.85, 10.5, 0.8), sprite="spark0", frames=2, size=0.3, glow=1.4),
    ),
    gives=dict(cells=24),
    script=[
        when(press("1"), prop("1", 1), thing("jet1", 0), sound("LOCKED"), mark("one")),
        when(press("2"), prop("2", 1), thing("jet2", 0), sound("LOCKED"), mark("two")),
        when(done("two"), mark("clear"), needs=["one"]),
        when(done("one"), mark("clear"), needs=["two"]),
    ],
    # The zip line can't be taken before this.
    needs_wire="clear",
    # It mends a hole, and minds nothing else.
    deaf="mender",
)
