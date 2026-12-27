"""Models Tern's walls, props and the pictures of its opening, with the tools of MJ Kitbash.

blender -b --factory-startup --python demos/tern/art/render.py -- walls|relief|props|tiles [name ...]
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parents[1] / "kitbash" / "art")]
import plan as K

what, names = sys.argv[sys.argv.index("--") + 1], sys.argv[sys.argv.index("--") + 2:]
if what == "props":
    import props
    import things
    things.main(props.JOBS, names)
elif what == "tiles":
    import deck
    import lining
    import parts
    for of in (deck, lining):
        if not names or of.__name__ in names:
            of.tiles(parts.RAW)
else:
    import look
    import parts
    import relief
    known = [p for p in K.NAMES if p not in K.DRAWN and p not in K.DERIVED and (what == "walls" or p not in K.SLIGHT)]
    (parts if what == "walls" else relief).main(names or known, look.model)
