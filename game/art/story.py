"""The words a level's script is written in, and how they become the numbers that Story.mc reads.

A script is a list of rules: `when(event, *acts, needs=[...], unless=[...])`. Each runs once, the first time its event comes with all it `needs` done and nothing done that it is `unless`. Places are squares: x from the west, y from the south.
"""
import json
import math

import plan as K

# In the order of the enums in Story.mc.
EVENTS = ["start", "enter", "press", "shot", "broke", "killed", "took", "landed", "arrived", "done", "round", "faces", "mended", "plugged", "frozen", "wiped", "clicked", "parted"]
ACTS = ["done", "prop", "thing", "lamps", "scene", "screen", "wake", "open", "arm", "sound", "say", "train", "pace", "crew", "listen", "slide", "space", "caption", "shake", "leave", "lose", "blink", "draw", "drum", "stand", "rush", "gaze", "alarm", "beam", "ghost", "blast", "flicker", "gale", "fall", "burst", "shutters", "petrel", "adrift", "stay", "speak", "visor", "metal", "freeze", "keeper", "blinded", "sail", "wipe", "dawn", "heart", "descend"]
CUES = ["EMPTY", "DOOR", "SPIT", "SHOT", "PAIN", "LOCKED", "SWAP", "PICKUP", "KILL", "HURT", "ROCKETS", "KEY", "POWER", "LAUNCH", "BOOM", "CLEAR", "DEAD", "DRIP", "FALLS", "HEART", "STOMP", "SERVO", "BREATH", "GASP", "RUB"]
# What the big machine does: it stands with its lamp out, turns its head, isn't there, walks while its lamp isn't in view, or walks.
GIANT = ["asleep", "gazes", "gone", "stalks", "hunts"]
# What the Keeper does in the Reactor: it hangs with its eye shut, looks for the player, looks at them, or makes way.
KEEPER = ["hangs", "seeks", "gazes", "yields"]
ITEMS = ["health", "cells", "key", "charges"]
DRUMS = ["bolts", "charges", "arc", "rivets", "flares", "linker"]
HERE = None
LINES = [*json.loads((K.APP / "voice" / "lines.json").read_text())]


def when(event, *acts, needs=(), unless=()):
    return event, acts, needs, unless


# Events. A prop is named by its letter, a thing, a scene or a group of machines by its name.
start = ("start",)
landed, arrived, returned = ("landed",), ("arrived", 1), ("arrived", 0)
# The liquid metal is in the leak, or is ice there.
plugged, frozen = ("plugged",), ("frozen",)
# The glass has been wiped, a gun that is locked was fired, or the first machine has made way.
wiped, clicked, parted = ("wiped",), ("clicked",), ("parted",)


def enter(x0, y0, x1=None, y1=None):
    return "enter", x0, y0, x0 if x1 is None else x1, y0 if y1 is None else y1


def press(prop):
    return "press", prop


def shot(prop):
    return "shot", prop


def broke(x, y):
    return "broke", (x, y)


def mended(x, y):
    """A machine has shut the hole there."""
    return "mended", (x, y)


def killed(group):
    """All of a group."""
    return "killed", group


def took(item):
    return "took", ITEMS.index(item)


def round_(n):
    """The player has come to the same room for the nth time."""
    return "round", n


def faces(degrees):
    """The player looks that way."""
    return "faces", degrees


def done(name):
    return "done", name


# What a rule does. `ms` is how long it takes, or how long it shows.
def act(name):
    return lambda *args: (name, *args)


mark, prop, thing, lamps, scene, wake, open_, arm, sound, say, train, pace, crew, listen, slide, space, shake, leave, lose, blink, draw, drum, stand, rush, gaze, alarm, beam, ghost, blast, flicker, gale, fall, burst, shutters, petrel, adrift, stay, speak, visor, metal, freeze, blinded, sail, wipe, dawn, heart, descend = (act(name) for name in ("done", "prop", "thing", "lamps", "scene", "wake", "open", "arm", "sound", "say", "train", "pace", "crew", "listen", "slide", "space", "shake", "leave", "lose", "blink", "draw", "drum", "stand", "rush", "gaze", "alarm", "beam", "ghost", "blast", "flicker", "gale", "fall", "burst", "shutters", "petrel", "adrift", "stay", "speak", "visor", "metal", "freeze", "blinded", "sail", "wipe", "dawn", "heart", "descend"))


# For `speak`: a sign has the same words, so no subtitle repeats them.
ON_SIGN = 1


def screen(words, ms, hint=""):
    """A sign: what it says, then where to go. It waits for a line that is being spoken."""
    return "screen", words, hint, ms


def caption(words, ms):
    return "caption", words, ms


def film(ms, eyes=(), cues=()):
    """A scene: where the camera is at each time (x, y, degrees from north, and how far the view tips), then what happens when. HERE is where the player stands, and the camera goes back there by itself at the end. A place can end with how much higher than the player's eyes it is."""
    return ms, eyes, cues


ALWAYS = 10 ** 7


class flight:
    """The camera out in the room behind the player, then into their eyes. `keys` are where it is before that, as in a film but by the time since the flight's own start, and it takes `glide` ms from the last of them. A player who sits opens their eyes so `low`, and takes `up` ms for that and to stand up. `does` is what the mechanic does meanwhile. A film takes in its `eyes`, and the level names it as its `flight`."""
    SHUT, DARK, OPEN = 90, 170, 330
    # How far behind the eyes all is dark. Nearer, the body would no longer be drawn.
    BEHIND = 0.32
    # A tip that nobody sees, for which the engine draws the floor out to the screen's sides. Lower down they show.
    WHOLE = 0.01

    def __init__(self, keys, glide=1200, low=0, up=0, does=(("ready", ALWAYS),)):
        self.keys, self.dark, self.low, self.up, self.does = keys, keys[-1][0] + glide, low, up, does
        self.ms = self.dark + self.DARK

    def eyes(self, start, at=0):
        _, x, y, *_ = self.keys[-1]
        x0, y0, facing = start
        by = self.BEHIND / math.hypot(x - x0, y - y0)
        return [(at + t, *key) for t, *key in self.keys] + [(at + self.dark, x0 + (x - x0) * by, y0 + (y - y0) * by, facing, 0)] + ([(at + self.ms, x0, y0, facing, self.WHOLE, self.low)] if self.up else []) + [(at + self.ms + self.up, HERE)]

    def cues(self, at=0):
        return [(at, thing("body", 1)), (at + self.dark - self.SHUT, blink(self.SHUT, self.DARK, self.up or self.OPEN)), (at + self.dark + 20, thing("body", 0)), (at + self.ms, draw())]


def began(level):
    """Where the player starts, and which way they face."""
    return next((x + 0.5, y + 0.5) for y, row in enumerate(K.rows(level)) for x, c in enumerate(row) if c == "@") + (level.get("facing", 90),)


def things(level):
    """Those of the level's own, then the player, if it has a flight into their eyes."""
    x, y, facing = began(level)
    return {**level.get("things", {}), **feeds(level), **({"body": dict(at=(x, y, 0.0), shown=False)} if "flight" in level else {})}


def feeds(level):
    """The screens that show what a camera sees, each a thing in the square before its wall, and who stands for the player in their pictures."""
    if "cameras" not in level:
        return {}
    return {**{name: dict(at=(f["at"][0] + 0.5, f["at"][1] + 0.5, 0.0), feed=i, shown=f.get("shown", True)) for i, (name, f) in enumerate(level["feeds"].items())}, "you": dict(at=(1.5, 1.5, 0.0), sprite="you", shown=False)}


# By the side of its square that a wall is on, as Gate.mc numbers them: where its left end is.
WALLS_OF = {"N": (0, 0, 1), "S": (1, 1, 0), "E": (2, 1, 1), "W": (3, 0, 0)}


def cameras(level, names):
    """Where each camera is and which way it looks, then each screen: its camera, its wall's left end and side, and from where to where it goes along that and how high. Last, which thing is the player."""
    if "cameras" not in level:
        return []
    out = []
    for f in level["feeds"].values():
        side, dx, dy = WALLS_OF[f["wall"]]
        out.append([[*level["cameras"]].index(f["camera"]), float(f["at"][0] + dx), float(f["at"][1] + dy), side, *map(float, f.get("box", (0.105, 0.895, 0.52, 1.33)))])
    return [[[float(x), float(y), z - K.EYE, round(math.radians(way % 360), 4), float(tip)] for x, y, z, way, tip in level["cameras"].values()], out, names.index("you")]


def machine(x, y, kind="", **more):
    return dict(x=x, y=y, kind=kind, **more)


def giant(level):
    """Where the big machine stands and which way, then of each of its limbs the model's number and how many pixels its joints are apart."""
    if "giant" not in level:
        return []
    return [*map(float, level["giant"][:2]), level["giant"][2], [[[*K.MODELS].index(n), round(K.sheets().joints(n, K.roles.LIMBS[n]["pitches"][0]), 3)] for n in K.LIMBS]]


def keeper(does):
    return "keeper", KEEPER.index(does)


def great(level):
    """The middle of the core that the Keeper hangs round, and the numbers of its head's model and its neck's."""
    return [*map(float, level["keeper"]), *([*K.MODELS].index(n) for n in ("greathead", "greatneck"))] if "keeper" in level else []


def sunside(level):
    import gantry
    return gantry.told(level)


# What a mechanic in a room can do: wait for so many breaths, walk to a place, turn to so many degrees, or fix something, hold the tool ready or sleep on the floor for so many ms, or wake and sit up.
DOES = ["wait", "walk", "turn", "fix", "ready", "sleep", "rise"]


def worker(level, things):
    """Where a mechanic is, which way they face, what they do over and over, and which thing they are there for as long as it shows, or -1. Whoever a flight goes into holds the tool ready, unless the flight says what they do."""
    if "flight" in level:
        at, does, body = began(level), level["flight"].does, things.index("body")
    elif "worker" in level:
        at, does, body = level["worker"]["at"], level["worker"]["does"], -1
    else:
        return []
    return [float(at[0]), float(at[1]), math.radians(at[2]), [[DOES.index(what), *map(float, more)] for what, *more in does], body]


def descent(level):
    """The east wall that slides by on the way down: its x, its first y and the one after its last. Then the light on each of its squares, as it looks before it moves, and the parts that go by."""
    if "descent" not in level:
        return []
    at, lights, parts = level["descent"]
    return [*at, *lights, *map(K.NAMES.index, parts)]


def ice(level):
    """The middle of the wall that frost creeps over, which faces south, and its y."""
    assert not ("ice" in level and "descent" in level), f"{level['name']}: Story.show draws only one of ice and a descent"
    if "ice" in level:
        assert level["ice"][0] % 1 == 0.5, f"{level['name']}: ice is drawn square by square, so its middle has to be the middle of one"
    return [*map(float, level.get("ice", ()))]


def silver(level, props):
    """The square where the liquid metal lies, its model's number, the square before the leak that it can fill, which prop that is, and which thing sprays from it."""
    if "silver" not in level:
        return []
    leak = level["silver"].get("leak")
    return [*level["silver"]["at"], [*K.MODELS].index("silver"), list(leak[1]) if leak else [], [*props].index(leak[0]) if leak else -1, [*level["things"]].index(leak[2]) if leak else -1]


def motes(level):
    """The box that specks drift in, from west, south to east, north, how low and high, how many clouds of them to a square, and their colour. Then the lamps' beams: where each lamp is, and what it shines on before it is turned and after."""
    if "motes" not in level:
        return []
    *box, low, high, many, colour = level["motes"]
    return [*box, float(low), float(high), float(many), colour, [[float(k) for at in b for k in at] for b in level.get("beams", ())]]


def story(level, props, doors):
    flies = level.get("flight")
    scenes, groups = level.get("scenes", {}), level.get("groups", {})
    if flies:
        # Its own opening, unless the level's takes it in from some time on.
        ms, eyes, cues = scenes.get("opening", film(flies.ms, [(0, flies)]))
        at = next(t for t, *key in eyes if key[0] is flies)
        eyes = [e for t, *key in eyes for e in (flies.eyes(began(level), at) if key[0] is flies else [(t, *key)])]
        scenes = {**scenes, "opening": (ms, eyes, sorted([*cues, *flies.cues(at)], key=lambda c: c[0]))}
    things_here = things(level)
    thing_names, prop_names, scene_names, group_names = [*things_here], [*props], [*scenes], [*dict.fromkeys(groups.values())]
    sprites = [n for names, _ in K.SPRITES for n in names]
    marks, screens = [], []

    def number(names, name, what):
        assert name in names, f"{level['name']}: no {what} called {name}"
        return names.index(name)

    def marked(name):
        if name not in marks:
            marks.append(name)
        return marks.index(name)

    def event(e):
        name, *args = e
        if name in ("press", "shot"):
            args = [number(prop_names, args[0], "prop")]
        elif name in ("broke", "mended"):
            args = [doors.index(args[0])]
        elif name == "killed":
            args = [number(group_names, args[0], "group")]
        elif name == "done":
            args = [marked(args[0])]
        return [EVENTS.index(name), *args, *[0] * (4 - len(args))]

    def acted(a):
        name, *args = a
        if name == "done":
            args = [marked(args[0])]
        elif name == "prop":
            args = [number(prop_names, args[0], "prop"), args[1]]
        elif name in ("thing", "slide"):
            args = [number(thing_names, args[0], "thing"), *args[1:]]
        elif name == "scene":
            args = [number(scene_names, args[0], "scene")]
        elif name == "rush":
            args = [number(group_names, args[0], "group"), args[1], *map(float, args[2:] or (0, 0))]
        elif name in ("wake", "pace", "ghost"):
            args = [number(group_names, args[0], "group"), *args[1:]]
        elif name == "stand":
            args = [number(group_names, args[0], "group"), float(args[1]), float(args[2]), args[3]]
        elif name in ("gale", "stay"):
            args = [*map(float, args)]
        elif name == "open":
            args = [doors.index(args[0])]
        elif name == "burst":
            args = [doors.index((args[0], args[1]))]
        elif name == "drum":
            args = [DRUMS.index(args[0])]
        elif name == "gaze":
            args = [GIANT.index(args[0]), *map(float, args[1:] or (0, 0))]
        elif name == "sound":
            args = [CUES.index(args[0])]
        elif name == "speak":
            args = [LINES.index(args[0]), *args[1:]]
        elif name == "screen":
            screens.append(args[:2])
            args = [len(screens) - 1, args[2]]
        return [ACTS.index(name), *args]

    def filmed(s):
        ms, eyes, cues = s
        assert ms >= max([t for t, *_ in cues] + [e[0] for e in eyes] + [0]), f"{level['name']}: a scene ends before all of it"
        return [ms, [[float(t), *(map(float, e))] if e[0] is not HERE else [float(t)] for t, *e in eyes], [[t, *acted(a)] for t, a in cues]]

    where = [(x, y) for y, row in enumerate(K.rows(level)) for x, c in enumerate(row) if c in K.MONSTERS]
    assert all(q in where for q in groups), f"{level['name']}: a group with no machine at {[q for q in groups if q not in where]}"
    rules = [[*event(e), sum(1 << marked(n) for n in needs), [acted(a) for a in acts], sum(1 << marked(n) for n in unless)] for e, acts, needs, unless in ([when(start, scene("opening"))] if flies and not any(e == start for e, *_ in level["script"]) else []) + level["script"]]
    # The things: x, y and how high, their first picture and how many, their size, how wide they glow, whether they show at first, whether they are in the way, which way they face and how strongly they light the walls red. A model's number is 100 more than its place, a mesh's 200, a camera's screen's 300.
    out = [[*map(float, t["at"]), 100 + [*K.MODELS].index(t["sprite"]) if t.get("sprite") in K.MODELS else 300 + t["feed"] if "feed" in t else 200 + K.MESHES.index(t["sprite"]) if t.get("sprite") in K.MESHES else sprites.index(t["sprite"]) if t.get("sprite") else -1, t.get("frames", 1), float(t.get("size", 0.5)), float(t.get("glow", 0)), int(t.get("shown", True)), int(t.get("solid", False)), t.get("facing", 180), float(t.get("burns", 0))] for t in things_here.values()]
    made = [filmed(s) for s in scenes.values()]
    assert len(marks) < 31, "too many marks"
    gives = level.get("gives", {})
    return [out, [[x, y, own, states] for own, states, x, y in props.values()], rules, made, screens, [group_names.index(groups[q]) if q in groups else -1 for q in where],
            [level.get("light", 100), int(level.get("armed", True)), gives.get("cells", 0), gives.get("charges", 0), [[doors.index(d), prop_names.index(p)] for d, p in level.get("hull", {}).items()], [*map(float, level["ride"])] if "ride" in level else [], 1 << marked(level["needs_wire"]) if "needs_wire" in level else 0, group_names.index(level["deaf"]) if "deaf" in level else -1, [DRUMS.index(d) for d in gives.get("drums", [])], giant(level), motes(level), cameras(level, thing_names), [float(level["loop"]["at"]), float(level["loop"]["back"]), float(level["loop"]["below"]), [doors.index(d) for d in level["loop"]["doors"]]] if "loop" in level else [],
             [[group_names.index(g), [float(k) for at in way for k in at]] for g, way in level.get("patrols", {}).items()], group_names.index(level["mends"]) if "mends" in level else -1, level.get("outlook", -1), float(level.get("outlook_up", -0.1)), [*map(float, level.get("deck", ()))], [level["then"], [i for i, t in enumerate(things_here.values()) if t.get("then")], [i for i, t in enumerate(things_here.values()) if t.get("now")]] if "then" in level else [], silver(level, props), great(level), sunside(level), [group_names.index(level["court"][0]), [float(k) for at in level["court"][1] for k in at]] if "court" in level else [], bool(level.get("locked")), [*map(float, level.get("pane", ()))], worker(level, thing_names), descent(level), ice(level)]]
