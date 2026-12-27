"""The parts and the levels. kit.py has what the letters mean."""
from pathlib import Path

from kit import *

APP = Path(__file__).resolve().parents[1]
OUT = APP.parents[1] / "out" / "kitbash"

PARTS = {"P": "panel", "S": "ribs", "M": "monitor", "V": "vent", "B": "brick", "T": "tank", "N": "rune", "c": "crate", "D": "door", "R": "door", "L": "door", "W": "bulwark", "F": "panel", "Q": "container", "K": "crack", "A": "vault", "E": "arch"}
# Parts that a difference of heights puts up, and not a letter.
CELLAR = ["vault", "arch", "ashlar", "footing", "flight", "rail", "vaults", "ashlars"]
# Of a hall two storeys high: the wall over the lower one, the same with a window, the gallery's railing and the side of the steps up to it.
HALL = ["nave", "lancet", "balusters", "flank", "naves", "runes", "railing", "cliff", "casement"]
# The side of a pit, which fades to black, from another part's renders.
DERIVED = {"chasm": "ledge"}
NAMES = [p for p in dict.fromkeys(PARTS.values()) if p not in CELLAR] + ["ledge", "girder", "lintel"] + CELLAR + HALL + [*DERIVED]
# Thin or high up, so they do without the largest pictures and the light ones. A level can name others as `coarse`, to save memory.
SLIGHT = ("girder", "lintel", "vaults", "ashlars", "flank", "naves", "runes", "railing", "cliff", "casement", "chasm")
# Some squares of one part in one picture, for where they are too far off to need one each.
PAIRS = {"vault": ("vaults", 2), "ashlar": ("ashlars", 2), "nave": ("naves", 3), "rune": ("runes", 3), "balusters": ("railing", 3)}
# In a hall also what is below and over the gallery's height, by the second.
CLIFFS = {"nave": ("cliff", 3), "lancet": ("casement", 1)}
# Three squares long, which is too coarse for the smallest pictures.
LONG = ("flank", "naves", "runes", "railing", "cliff")
# The app draws these itself, without pictures.
DRAWN = ("rail",)
# With holes in them, so they hide nothing. A flight's side has the shape of its steps, which hide what they do by themselves.
OPEN = ("girder", "rail", "flight", "balusters", "railing", "flank")
# With a window in them that an app shows something through. They hide what is behind them.
PANES = ()
# `zones` says how high each square is. A space is a room, and _ the open yard, both at 0. ^ is open and U a room, both at RAISED. n is a ramp that rises to the north, or a flight of steps in a level with a `roof`.
# A level with a `storey` has a second floor that high over some of the first. There a space is a square with a low ceiling and nothing over it, g one with the gallery over it, o one that is open to the top of the hall, and n the steps. `above` is the map of what is on the gallery. `windows` are the squares of wall with one over the gallery's height, `chains` the lamps that hang from the dark, and `beam` the light that falls from a window to a place on the floor.
# ◤ ◥ ◣ ◢ are squares cut in half by a wall at 45 degrees, solid where the letter is. `slant` is the letter of that wall's part, and `slants` those of single squares. Only the player can walk into their open half.
# v is a pit with no bottom, which nothing can walk into. `wire` is a zip line in a straight line over some of its squares: the first and the last square of the ride, and how high the rider's feet are in the middle of each square on the way.
# `tips` are the places where the view tips by itself, once each: west, south, east and north, how far down its middle goes for each square ahead (or up, if negative), and for how long in ms. The squares of a level with a wire or with these are baked for views that are tipped by as much as `STEEPEST_TIP`.
# `track` is the row of a train's track, its first square and its last, and `button` the square where START sends it off or calls it back.
# A `roof` is one ceiling so high over all of it, and `lantern` the colour of the light that the player carries, which is then the only one but for the braziers.
LEVELS = [
    dict(name="INTAKE", dim=(0.30, 0.32, 0.40), plates=(0.95, 0.93, 0.90), map="""
PPPVPPPPPPMMMMPPPP
P....PP.........PP
P.@..D....S..S..dP
P....PP.r........P
PVPPPPP..c.......P
MahPPPPPPP..PPPVPP
M..PPPPPPP..PPPPPP
M.......D.r....PPP
M.b.c.PPPP..b..RXP
MSS...PPPP.....PPP
P....PPPPP..c..aPP
P.k..PPPPP......dP
P.r..PPPPP~~~..h.P
PPPVPPPPPPPPPPMMPP
""", lamps=[(2, 11, "white"), (8, 11, "white"), (12, 10, "white"), (15, 11, "white"), (10, 7, "red"), (4, 6, "red"), (2, 2, "white"), (12, 5, "white"), (13, 2, "white"), (16, 5, "green"), (1, 7, "white")]),
    dict(name="THE YARD", dim=(0.26, 0.28, 0.36), night=(0.34, 0.37, 0.55), plates=(0.92, 0.93, 0.97), trap=(13, 8, 16, 10), coarse=("monitor", "crack"), pixels=32, map="""
WWWWWWWWWWWWPPMMPP
W..r..d...==R.P..P
W.........~~Fa...M
W.........~~F....M
W....QQ...~~F....M
W....QQb..~~F....P
W.d.......~~FPLPPP
W......QQo~~F....P
W..C...QQo~~Fob.oP
W..o....k.~~F..b.P
PPPPPDPPPKPPP....P
P...P..aK.hPP....P
P@..D..dP.rPPhX..P
PPPPPPPPPPPPPPPPPP
""", zones="""
                  
 ^^^^^^^^^^^UU UU 
 ^^_________ UUUU 
 n__________ UUUU 
 n__________ UUUU 
 n__________ UUUU 
 ___________  U   
 ___________ UUUU 
 __^________ UUUU 
 ___________ UUUU 
             UUUU 
             UUUU 
             UUUU 
                  
""", lamps=[(2, 2, "white"), (6, 1, "white"), (10, 1, "red"), (5, 5, "white"), (3, 8, "white"), (8, 9, "white"), (1, 11, "red"), (7, 12, "white"), (14, 11, "white"), (15, 9, "white"), (14, 7, "red"), (14, 4, "red"), (15, 1, "white"), (13, 2, "white")]),
    dict(name="GOO WORKS", dim=(0.24, 0.31, 0.27), plates=(0.86, 0.95, 0.84), map="""
BBBBBTTTBBBBBVBBBB
B@..BB.r......BB.B
B...D..~~~~~~..D.B
BBBBB..~~dd~~..B.B
BTTTB..~~~~~~..B.B
Bh.aB........b.B.B
B......BBBBBB..B.B
B.b..BTTBBBBBRBB.B
B...BBB....r..BBkB
BBDBBBB.S..S.dBBBB
B....BB........XXB
Ba.d.BB..c.b...XXB
B.hh.VB.r......TTB
BBBBBBBTTTTTBBBBBB
""", lamps=[(2, 11, "white"), (6, 12, "white"), (13, 11, "white"), (6, 8, "white"), (13, 8, "white"), (2, 6, "green"), (16, 10, "red"), (16, 6, "red"), (2, 2, "white"), (9, 4, "white"), (12, 2, "white"), (15, 3, "green")]),
    dict(name="THE CELLAR", dim=(0.5, 0.5, 0.5), plates=(1.0, 0.97, 0.92), roof=2.5, lantern=(255, 216, 164), facing=180, map="""
AAAAAAAAAAAAAAAAAA
A.@AAAAAAAAAAAAAAA
A.....fEAAAAAAAAAA
A......AAAAAAAAAAA
A......AAAAAAAAAAA
A......AAAAEAAAAAA
A...A..AAAA.b.dXAA
E.......dAA.~~~~AA
A..h....aAA.~~~~EA
Af.....A.EA.~f~~AA
AAAEAAAA..Aa~~~~AA
AAAAAAAfd...~~~~AA
AAAAAAAAAAAAAAEAAA
AAAAAAAAAAAAAAAAAA
""", zones="""
                  
 ^^               
 nn____           
 nn____           
 nn____           
 ______           
 ___ __    _____  
 ________  _____  
 ________  _____  
 ______ _  _____  
        __ _____  
       _________  
                  
                  
""", lamps=[]),
    dict(name="THE CORE", dim=(0.36, 0.23, 0.24), plates=(0.98, 0.84, 0.80), map="""
NNNNNNNNNNNNNNNNNN
N@.N..a....b..N.hN
Na.N..NNNNNN..D..N
N..D..Na.haN..N.aN
NNNN..N.dd.N..NbbN
NBBN..NNDNNN..NNNN
Nr....b..........N
N.c..h.......c.a.N
NNMMNNRNNNNMMNNN.N
NNNNa.......hNNN.N
N.~~..S.r.S..~NNkN
N.~~.....w...~rNNN
Nah.rS...XS...hNNN
NNNNNNNNNNNNNNNNNN
""", lamps=[(1, 11, "white"), (5, 11, "white"), (12, 11, "red"), (16, 11, "white"), (9, 10, "red"), (3, 7, "white"), (8, 6, "red"), (14, 6, "white"), (16, 4, "red"), (6, 4, "red"), (9, 2, "red"), (12, 2, "white"), (2, 1, "white")]),
    dict(name="THE HALL", dim=(0.30, 0.20, 0.21), plates=(0.95, 0.84, 0.80), storey=1.5, facing=0, map="""
NNNNNNNNNNNNNNNNNN
NNNNNNNNNNNNNNNNNN
NNN.a.........hNNN
NNN.........b..NNN
NNN............NNN
NNN............NNN
NNN.....w......NNN
NNN............NNN
NNN............NNN
NNN............NNN
NNN...........rNNN
NNNNNN.@.NNNNNNNNN
NNNNNN...NNNNNNNNN
NNNNNNNNNNNNNNNNNN
""", zones="""
                  
                  
   gggggggggggg   
   gggggggggggg   
   gggggggggggg   
   nnoooooooogg   
   nnoooooooogg   
   nnoooooooogg   
   oooooooooogg   
   oooooooooogg   
   oooooooooogg   
                  
                  
                  
""", above="""
                  
                  
   ............   
   .....d......   
   ............   
             ..   
             ..   
             d.   
             ..   
             ..   
             hX   
                  
                  
                  
""", windows=[(x, 12) for x in range(6, 12)], chains=[(5.5, 4.5, 2.55), (11.0, 7.0, 2.55)], beam=(9.0, 12.0, 3.4, 8.5, 4.9),
         lamps=[(4, 11, "red"), (9, 11, "red"), (14, 9, "red"), (14, 5, "red"), (7, 1, "white")]),
    # From here on: tests of the engine, in plain grey.
    dict(name="TEST TILT", dim=(0.36, 0.38, 0.42), night=(0.34, 0.37, 0.50), plates=(0.92, 0.93, 0.97), facing=0, coarse=("monitor",), pixels=32, map="""
WWWWWWWWWWWPPPPPPP
W...vvvvv..PMMMMPP
W...vvvvv..P....PP
W...vvvvv..D..X.PP
W...vvvvvdoP.b..PP
W.WWWWWWWWWPPPPPPP
W.WWWWWWWWWPPPPPPP
W.WWWWWWWWWPPPPPPP
W.WWWWWWWWWPPPPPPP
PDPPPPPPPPPPPPPPPP
P....rPPPPPPPPPPPP
P.....PPPPPPPPPPPP
P@...aPPPPPPPPPPPP
PPPPPPPPPPPPPPPPPP
""", zones="""
                  
 ^^^_______       
 ^^^_______       
 ^^^_______       
 ^^^_______       
 n                
 n                
 n                
 _                
                  
                  
                  
                  
                  
""", wire=((3, 10), (9, 10), (1.0, 0.78, 0.52, 0.2, 0.1, 0.04, 0.0)), tips=[(1, 2, 6, 4, -0.46, 2200), (12, 9, 16, 13, 0.36, 1800)],
         lamps=[(2, 2, "white"), (4, 3, "white"), (2, 11, "white"), (10, 11, "white"), (10, 9, "red"), (1, 5, "white"), (13, 10, "white"), (14, 11, "green")]),
    dict(name="TEST DIAGONAL", dim=(0.40, 0.42, 0.46), plates=(0.92, 0.93, 0.97), facing=135, slant="P", map="""
PPPPPPPPPPPPPPPPPP
PP◤...◥PPPPPPPPPPP
P◤.....◥PPPP◤...◥P
P...c...PPPP..X..P
P.@.....PPPP.d...P
P.......PPPPPPDPPP
P◣.....◥PPPP◤...◥P
PP◣......◥PP....rP
PPPPPP◣...◥P.◢◣..P
PPPPPPP◣...◥.◥◤.bP
PPPPPPPP◣........P
PPPPPPPPP◣..o..d.P
PPPPPPPPPP◣..a..◢P
PPPPPPPPPPPPPPPPPP
""", lamps=[(4, 10, "white"), (2, 7, "white"), (8, 6, "white"), (10, 3, "white"), (12, 6, "white"), (15, 2, "white"), (15, 6, "red"), (14, 10, "green")]),
    dict(name="TEST TRAIN", dim=(0.40, 0.42, 0.46), plates=(0.92, 0.93, 0.97), facing=180, track=(5, 1, 14), button=(6, 8), map="""
PPPPPPPPPPPPPPPPPP
P...PPPPPPPPPPPPPP
P.@.PPPPPPPPPPPPPP
P...PPPPPPPPPPPPPP
PPDPPPMPPPPPPPPPPP
P.......PP....XPPP
P.......PP.....PPP
P...d...PP...d.PPP
P.......K...b..PPP
P.......PP.....PPP
P..S....PP..a..PPP
P.......PP..b..PPP
PPPPPPPPPPPPPPPPPP
PPPPPPPPPPPPPPPPPP
""", lamps=[(2, 11, "white"), (2, 7, "white"), (6, 7, "white"), (4, 2, "white"), (6, 3, "red"), (12, 7, "white"), (11, 3, "white"), (14, 8, "green")]),
]
# The side of a train's closed wagon, its end and its back.
WAGON = ("container", "container", "container")
ICON = "monitor"
# Of each picture that isn't a wall's, in all its poses, how many pixels wide it is.
SPRITES = [(["drone0", "drone1"], 64), (["brute0", "brute1", "brute2"], 58), (["warden0", "warden1"], 88), (["health"], 36), (["ammo"], 36), (["key"], 24), (["barrel"], 48), (["gun"], 110), (["rockets"], 48), (["launcher0", "launcher1"], 128),
           (["rocket0", "rocket1"], 64), (["turned0", "turned1"], 64), ([f"boom{n}" for n in range(5)], 96), (["puff"], 32), ([f"brazier{n}" for n in range(3)], 72), (["lamp"], 64)]
HEIGHTS.update({"crate": EYE, "bulwark": 2.25, "ledge": 1.0, "girder": 1.0, "container": 1.0, "lintel": 0.75, "vault": 2.5, "vaults": 2.5, "arch": 2.5, "footing": 1.0, "flight": 1.0, "rail": 1.45, "nave": 2.5, "naves": 2.5, "lancet": 2.5, "balusters": EYE, "railing": EYE, "flank": 1.5, "cliff": 4.0, "casement": 4.0, "chasm": 1.0})
DETAIL.update({"vault": 4 / 3, "arch": 4 / 3})
WALLS = "PSMVBTNWFQAE"
