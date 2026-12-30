# /// script
# dependencies = ["numpy", "pillow", "scipy"]
# ///
"""Bakes Tern with the tools of MJ Kitbash.

uv run game/art/bake.py [part or level tag ...]
"""
import importlib.util
import sys
from pathlib import Path

import hand
import mesh
import plan
import trim

# Outside of the guard, as on a Mac each of the tools' own processes starts by running this file.
kit = importlib.util.spec_from_file_location("kitbake", plan.HERE.parents[1] / "engine" / "art" / "bake.py")
tools = importlib.util.module_from_spec(kit)
sys.modules["kitbake"] = tools
kit.loader.exec_module(tools)
# Fewer strips than Kitbash lays its floors and ceilings in: each is a draw, and there are up to three such planes in view.
tools.FLOOR_EDGES, tools.YARD_EDGES = tools.edges(7.5, 0.64, 0.145), tools.edges(11.0, 0.47, 0.155)
tools.CEILING_EDGES = tools.edges(7.5, 0.86, 0.25)

if __name__ == "__main__":
    hand.main()
    tools.main(sys.argv[1:])
    mesh.main()
    trim.main()
