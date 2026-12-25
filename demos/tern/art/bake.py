# /// script
# dependencies = ["numpy", "pillow", "scipy"]
# ///
"""Bakes Tern with the tools of MJ Kitbash.

uv run demos/tern/art/bake.py [part or level tag ...]
"""
import importlib.util
import sys
from pathlib import Path

import plan

# Outside of the guard, as on a Mac each of the tools' own processes starts by running this file.
kit = importlib.util.spec_from_file_location("kitbake", plan.HERE.parents[1] / "kitbash" / "art" / "bake.py")
tools = importlib.util.module_from_spec(kit)
sys.modules["kitbake"] = tools
kit.loader.exec_module(tools)

if __name__ == "__main__":
    tools.main(sys.argv[1:])
    tools.thing(["planet"], 300)
    tools.thing(["station"], 220)
