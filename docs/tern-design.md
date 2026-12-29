# How Tern looks

![Tern's colours, type, icons and screens](tern-design.png)

Sizes are pixels on a 466 px round screen. The game scales them to other watches. [`design.py`](../game/art/design.py) writes this page from the game's code, so change the code and run it again.

## Colours

| | Value | Used for |
| --- | --- | --- |
| **Text** | | |
| `WHITE` | `#FFFFFF` | What is picked, and the bird |
| `LIT` | `#EEEEEE` | Headings and rows |
| `QUIET` | `#AEB8BC` | Second lines, counts and arrows |
| `FADED` | `#A5B0B4` | Levels that are not picked |
| **Ground** | | |
| `GROUND` | `#151B1E` | Loading, and behind a picture |
| `SCRIM` | `#151B1E` at 84% | Over the game while a menu is open |
| `PANEL_GROUND` | `#101517` at 78% | Inside a sign |
| `PANEL` | `#A9BCC1` | A sign's edge and words |
| **Pill and discs** | | |
| `SLATE` | `#7F8C8E` | The pill behind the picked row |
| `DISC` | `#465054` | A level's number |
| `DISC_PICKED` | `#404B4D` | The picked level's number |
| **Green, for where you are and the way out** | | |
| `LIGHT_EDGE` | `#A8F0C6` | The current level, you and the exit on the map, a lit loading light |
| `LIGHT` | `#294440` | Fill under that green |
| `LIGHT_OUT` | `#263333` | A loading light that is off |
| `LIGHT_OUT_EDGE` | `#47625A` | Its edge |
| **In Controls, one for each thing a button or a finger does** | | |
| `WALKS` | `#23704A` | Walk |
| `TURNS` | `#285F9C` | Turn |
| `WALKS_AND_TURNS` | `#1F7480` | Both at once |
| `SIDESTEPS` | `#8C5A14` | Sidestep |
| `STEPS_BACK` | `#7A438F` | Step back |
| `FIRES` | `#C2452E` | Fire or use |
| `PAUSES` | `#7F8C8E` | Pause |
| **In play only** | | |
| `GREEN` | `#60F088` | A sleeper who is safe |
| `AMBER` | `#FFB040` | A sleeper who is not safe yet, and the Keeper's words |

In menus, use green only to say where you are or where to go. In Controls it is walking. The pill is never green.

On the map:

| | Fill | Edge |
| --- | --- | --- |
| Floor | `#2D3538` | `#576367` |
| Door | `#7F8C8E` | `#AEB8BC` |
| Crate | `#465054` | `#576367` |
| Water | `#2E415A` | `#526E92` |
| Pit | `#0C1113` | `#2B3437` |
| Exit | `#294440` | `#A8F0C6` |

## Type

| | Face | Weight | Size | Used for |
| --- | --- | --- | --- | --- |
| Body | Roboto Mono | 400 | 24 | Second lines, signs, levels |
| Strong | Roboto Mono | 700 | 24 | Pause menu, buttons, what is picked |
| Row | Roboto Mono | 700 | 26 | Title menu |
| Plate | Orbitron | 400 | 24 | Headings, in capitals |
| Head | Orbitron | 400 | 28 | Loading, questions, captions |
| Big | Orbitron | 400 | 34 | End screens |
| Figures | Orbitron | 600 | 26 | Health and loads |
| Name | Orbitron | 600 | 36 | TERN, under the bird |

Orbitron is for headings, names and figures. Roboto Mono is for everything you read or pick. Both are under the SIL Open Font License, in [`fonts`](../game/art/fonts).

## Icons

Each is drawn in a 24 px square with a 1.75 px line. [`letters.py`](../game/art/letters.py) has them all.

## Parts

- **Pill.** 46 px high on the title and 41 in the pause menu, with round ends and 26 or 24 px beside the words. It slides to the next row in 140 ms.
- **Rows.** 56 px apart on the title, 54 on the levels, 47 in the pause menu, or 43 when it is full.
- **Sign.** Up to 320 px wide, with corners of 14 and lines 29 apart. The first line is bold.
- **Card.** A line in Orbitron, then what each button does.
- **Loading lights.** 12 lights of 14 by 12 px, 5 apart.

## Pictures for the repository

[`brand.py`](../game/art/brand.py) makes the header, the social preview, the wordmark and the icon in [`assets/tern`](../assets/tern), and the app's icon in the watch's menu. The words on them are at its top.
