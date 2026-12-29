"""Writes docs/tern-design.md and its picture. Every value is read from the game's own code. The screens are bench/screens.ts's.

uv run --with pillow --with numpy game/art/design.py out/screens
"""
import re
import subprocess
import sys
import tempfile
from html import escape
from pathlib import Path

from PIL import Image

from letters import FONTS, HERE, ICON, ICONS, NAME_SIZE, NAME_WEIGHT, STROKE, WIDE, icon

DOCS = HERE.parents[1] / "docs"
SOURCE = "".join((HERE.parent / "source" / f"{name}.mc").read_text() for name in ("Screens", "Menu", "Chart"))
CODE = dict(re.findall(r"^const (\w+) = (.+);", SOURCE, re.M))
COLOURS = {
    "Text": {"WHITE": "What is picked, and the bird", "LIT": "Headings and rows", "QUIET": "Second lines, counts and arrows", "FADED": "Levels that are not picked"},
    "Ground": {"GROUND": "Loading, and behind a picture", "SCRIM": "Over the game while a menu is open", "PANEL_GROUND": "Inside a sign", "PANEL": "A sign's edge and words"},
    "Pill and discs": {"SLATE": "The pill behind the picked row", "DISC": "A level's number", "DISC_PICKED": "The picked level's number"},
    "Green, for where you are and the way out": {"LIGHT_EDGE": "The current level, you and the exit on the map, a lit loading light", "LIGHT": "Fill under that green", "LIGHT_OUT": "A loading light that is off", "LIGHT_OUT_EDGE": "Its edge"},
    "In Controls, one for each thing a button or a finger does": {"WALKS": "Walk", "TURNS": "Turn", "WALKS_AND_TURNS": "Both at once", "SIDESTEPS": "Sidestep", "STEPS_BACK": "Step back", "FIRES": "Fire or use", "PAUSES": "Pause"},
    "In play only": {"GREEN": "A sleeper who is safe", "AMBER": "A sleeper who is not safe yet, and the Keeper's words"},
}
MAP = {"CHART_FLOOR": "Floor", "CHART_DOOR": "Door", "CHART_CRATE": "Crate", "CHART_WATER": "Water", "CHART_PIT": "Pit", "CHART_EXIT": "Exit"}
FACES = {"RobotoMono": "Roboto Mono", "Orbitron": "Orbitron"}
# What each font is for, and a sample.
TYPE = {
    "Body": ("Second lines, signs, levels", "Find both breakers"),
    "Strong": ("Pause menu, buttons, what is picked", "Exit to title"),
    "Row": ("Title menu", "Play Levels"),
    "Plate": ("Headings, in capitals", "LEVELS"),
    "Head": ("Loading, questions, captions", "2 Garden"),
    "Big": ("End screens", "End of the line."),
    "Figures": ("Health and loads", "100 24"),
}
ICON_NAMES = {"p": "Play", "l": "Load", "v": "Levels", "q": "Controls", "i": "About", "s": "Sound on", "m": "Sound off", "o": "Demo, and a level's name", "h": "You are here", "t": "Picked level"}
SCREENS = {"title": "Pill", "levels-other": "Levels", "map": "Map", "sign": "Sign", "saves-delete": "Card", "loading": "Loading lights"}


def colour(name):
    value = CODE[name][2:]
    return "#" + value[-6:], f" at {round(int(value[:2], 16) / 2.55)}%" if len(value) == 8 else ""


def pair(name):
    return ["#" + value for value in re.findall(r"0x(\w{6})", CODE[name])]


def row(name):
    return CODE[name].split(" / ")[0]


def page():
    lines = ["# How Tern looks", "", "![Tern's colours, type, icons and screens](tern-design.png)", "",
             f"Sizes are pixels on a {WIDE} px round screen. The game scales them to other watches. [`design.py`](../game/art/design.py) writes this page from the game's code, so change the code and run it again.",
             "", "## Colours", "", "| | Value | Used for |", "| --- | --- | --- |"]
    for group, names in COLOURS.items():
        lines.append(f"| **{group}** | | |")
        lines += [f"| `{name}` | `{''.join(colour(name)[:1])}`{colour(name)[1]} | {use} |" for name, use in names.items()]
    lines += ["", "In menus, use green only to say where you are or where to go. In Controls it is walking. The pill is never green.", "", "On the map:", "", "| | Fill | Edge |", "| --- | --- | --- |"]
    lines += [f"| {use} | `{pair(name)[0]}` | `{pair(name)[1]}` |" for name, use in MAP.items()]
    lines += ["", "## Type", "", "| | Face | Weight | Size | Used for |", "| --- | --- | --- | --- | --- |"]
    lines += [f"| {name} | {FACES[family]} | {weight} | {size} | {TYPE[name][0]} |" for name, (family, weight, size, *_) in FONTS.items()]
    lines += [f"| Name | Orbitron | {NAME_WEIGHT} | {NAME_SIZE} | TERN, under the bird |", "",
              "Orbitron is for headings, names and figures. Roboto Mono is for everything you read or pick. Both are under the SIL Open Font License, in [`fonts`](../game/art/fonts).",
              "", "## Icons", "", f"Each is drawn in a {ICON} px square with a {STROKE} px line. [`letters.py`](../game/art/letters.py) has them all.",
              "", "## Parts", "",
              f"- **Pill.** {CODE['TITLE_PILL']} px high on the title and {CODE['PAUSE_PILL']} in the pause menu, with round ends and {CODE['TITLE_ASIDE']} or {CODE['PAUSE_ASIDE']} px beside the words. It slides to the next row in {CODE['PILL_SLIDES_MS']} ms.",
              f"- **Rows.** {row('TITLE_ROW')} px apart on the title, {row('LEVEL_ROW')} on the levels, {row('PAUSE_ROW')} in the pause menu, or {row('FULL_PAUSE_ROW')} when it is full.",
              f"- **Sign.** Up to {CODE['PLATE_WIDE']} px wide, with corners of {CODE['PLATE_ROUND']} and lines {CODE['PLATE_LINE']} apart. The first line is bold.",
              "- **Card.** A line in Orbitron, then what each button does.",
              f"- **Loading lights.** {CODE['LIGHTS']} lights of {CODE['LIGHT_WIDE']} by {CODE['LIGHT_HIGH']} px, {CODE['LIGHT_APART']} apart.",
              "", "## Pictures for the repository", "",
              "[`brand.py`](../game/art/brand.py) makes the header, the social preview, the wordmark and the icon in [`assets/tern`](../assets/tern), and the app's icon in the watch's menu. The words on them are at its top."]
    return "\n".join(lines) + "\n"


def picture(screens, folder):
    def swatch(fill, edge, name, use):
        return f'<div><i style="background:{fill};border-color:{edge}"></i><b>{name}</b><span>{escape(use)}</span></div>'

    colours = "".join(f"<h3>{group}</h3><div class=s>" + "".join(swatch(colour(n)[0], "#2b3437", "".join(colour(n)), use) for n, use in names.items()) + "</div>" for group, names in COLOURS.items())
    colours += "<h3>On the map</h3><div class=s>" + "".join(swatch(*pair(n), pair(n)[0], use) for n, use in MAP.items()) + "</div>"
    type_ = "".join(f"<div class=t><p style=\"font:{weight} {size}px {family};letter-spacing:{apart}px\">{TYPE[name][1]}</p>{FACES[family]} {weight}, {size} px. {TYPE[name][0]}</div>" for name, (family, weight, size, _, apart, _) in FONTS.items())
    icons = ""
    for letter, name in ICON_NAMES.items():
        mask = icon(ICONS[letter])
        white = Image.new("L", mask.size, 255)
        Image.merge("RGBA", (white, white, white, mask)).save(folder / f"{letter}.png")
        icons += f'<div><img src="{letter}.png">{name}</div>'
    shown = "".join(f'<figure><img src="file://{(screens / name).resolve()}.png">{says}</figure>' for name, says in SCREENS.items())
    faces = "".join(f"@font-face{{font-family:{family};font-weight:100 900;src:url(file://{HERE}/fonts/{family}.ttf)}}" for family in FACES)
    (folder / "page.html").write_text(f"""<meta charset=utf8><style>{faces}
body{{margin:0;padding:34px 40px;width:1520px;background:#101517;color:#aeb8bc;font:14px RobotoMono}}h2{{font:400 26px Orbitron;color:#eee;margin:0 0 14px}}h3{{font:700 14px RobotoMono;color:#eee;margin:18px 0 8px}}
.g{{display:grid;grid-template-columns:900px 560px;gap:60px}}.s,.i{{display:grid;grid-template-columns:repeat(4,1fr);gap:12px;font-size:12px}}.s i{{display:block;height:40px;border-radius:8px;border:2px solid;margin-bottom:6px}}.s b{{display:block;color:#eee;font-size:14px}}
.t{{margin-bottom:12px;font-size:12px}}.t p{{margin:0 0 3px;color:#eee}}.i img{{display:block;margin-bottom:5px}}.v{{display:flex;gap:16px;margin-top:30px}}figure{{margin:0;text-align:center}}figure img{{display:block;width:238px;border-radius:50%;margin-bottom:8px}}</style>
<div class=g><div><h2>Colours</h2>{colours}</div><div><h2>Type</h2>{type_}<h2 style="margin-top:26px">Icons</h2><div class=i>{icons}</div></div></div><div class=v>{shown}</div>""")
    subprocess.run(["chromium", "--headless=new", "--mute-audio", "--hide-scrollbars", "--allow-file-access-from-files", f"--user-data-dir={folder}/browser", "--window-size=1600,1590",
                    f"--screenshot={folder}/page.png", f"file://{folder}/page.html"], check=True, capture_output=True)
    Image.open(folder / "page.png").convert("RGB").quantize(256).save(DOCS / "tern-design.png", optimize=True)


if __name__ == "__main__":
    (DOCS / "tern-design.md").write_text(page())
    with tempfile.TemporaryDirectory() as folder:
        picture(Path(sys.argv[1]), Path(folder))
