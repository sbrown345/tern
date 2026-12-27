"""Level 3, The Drain: a dark hall that you cross three times. A machine as high as four people stands in it. The second time it isn't there, and then it is behind you. The third time it comes for you."""
from story import *

SHUT, TURNED = ["shut"], ["turned"]
HALL = (5, 3, 12, 12)

LEVEL = dict(
    tag="Drain", name="3  THE DRAIN",
    dim=(0.5, 0.5, 0.5), plates=(1, 1, 1), roof=1.5, lantern=(206, 220, 236), facing=117, pixels=30, ceiling=24,
    parts={"P": "drain", "B": "drainpipe", "G": "draingate", "Y": "drainway"}, coarse=("draingate",),
    # The hall has no roof. From west, south to east, north.
    shaft=HALL,
    giant=(8.5, 7.5, 225), models=("shin", "thigh", "foot", "arm", "hull"),
    map="""
PPPPPPPPPPPPPPPPPP
PPPPPPPP2PPPPBPPPP
PPPPB.......P....P
PPPPP............P
P..hP.......PP...P
1.~.P..~~~..PB...P
P.~.B..~~~..BPPPGP
B...P..~~~..P....P
P.@.P.......PX~~.P
P............YPPPP
P...P.......PPPPPP
PPBPPPBPPPBPPPPPPP
PPPPPPPPPPPPPPPPPP
PPPPPPPPPPPPPPPPPP
""",
    lamps=[],
    props={"1": ["wheel1", "wheel0"], "2": ["drain", "drainpatch"]},
    # The wheel at the inlet, then after the mechanic.
    flight=flight([(0, 2.7, 6.4, 308, 0), (1500, 2.3, 6.7, 308, 0), (2500, 1.35, 6.1, 117, 0), (2900, 1.35, 6.1, 117, 0)], glide=1300),
    things=dict(
        warm=dict(at=(8.5, 11.8, 0.8), glow=1.5, shown=False),
        flares=dict(at=(14.5, 8.5, 0.24), sprite="charges", facing=40, glow=1.3),
    ),
    script=[
        when(start, scene("opening"), listen(0), speak("drain")),
        when(enter(5, 3, 6, 6), scene("machine")),
        when(enter(13, 8, 14, 8), drum("flares"), thing("flares", 0)),
        # Nobody sees it go.
        when(enter(15, 8, 16, 8), gaze("gone"), prop("2", 1), thing("warm", 1), sound("LOCKED"), screen("GATE SHUT", 3200, "WHEEL AT THE INLET"), speak("gate"), mark("shut")),
        when(enter(11, 9, 12, 11), scene("gone"), needs=SHUT, unless=TURNED),
        # It comes down in the corner behind them.
        when(enter(5, 3, 8, 10), gaze("stalks", 10.4, 10.4), sound("STOMP"), shake(), say("DON'T LOOK AWAY"), speak("still"), needs=SHUT, unless=TURNED),
        when(press("1"), say("IT WON'T TURN YET"), sound("LOCKED"), unless=SHUT),
        when(press("1"), prop("1", 1), open_((16, 7)), mark("turned"), scene("behind"), needs=SHUT),
        when(enter(5, 3, 6, 5), say("SHOOT ITS LAMP"), needs=TURNED),
        when(enter(13, 10, 14, 10), gaze("gazes"), scene("shutout"), needs=TURNED),
        when(enter(13, 5, 16, 6), sound("FALLS")),
    ],
    scenes=dict(
        # The torch goes up it to the head, whose lamp comes on.
        machine=film(6400, [(0, HERE), (1100, 5.6, 4.2, 42, 0), (1700, 5.6, 4.2, 42, 0), (3200, 5.5, 4.1, 42, -0.42), (5700, 5.5, 4.1, 42, -0.42), (6400, HERE)],
                     [(3500, gaze("gazes")), (3500, sound("POWER"))]),
        gone=film(3000, [(0, HERE), (700, 10.8, 10.4, 225, 0), (2400, 10.5, 10.1, 225, 0), (3000, HERE)]),
        # Through the door, as it sets off.
        behind=film(4200, [(0, HERE), (1300, HERE), (1900, 3.2, 5.0, 108, 0), (3500, 3.2, 5.0, 108, 0), (4200, HERE)],
                    [(100, sound("DOOR")), (1500, gaze("hunts", 8.6, 7.6)), (1900, sound("POWER")), (3600, say("RUN FOR THE GATE"))]),
        shutout=film(2600, [(0, HERE), (500, 14.6, 10.5, 270, 0), (2000, 14.9, 10.5, 270, 0), (2600, HERE)], [(1500, sound("STOMP")), (1500, shake())]),
    ),
)
