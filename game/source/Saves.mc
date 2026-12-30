import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

const SAVES_KEY = "saves";
// Goes up when `Story.keep` or a tape changes, as an older save then no longer fits.
const SAVE_VERSION = 1;
// Of the pictures of saves, which name pixels of the app's own. A save whose picture is of another version still loads.
const SAVE_PICTURE_VERSION = 3;
const MOST_SAVES = 10;
const SAVES_FULL = "Saves full";
enum { SAVE_ID, SAVE_LEVEL, SAVE_MS, SAVE_AT }
// The watch stores no value of more than 32 KB, and a number takes 5 bytes.
const PIECE_NUMBERS = 5000;
// So many entries of a tape are packed in a frame, and so many pictures looked for, as the watch stops a callback that runs too long.
const PACKS_AT_ONCE = 40;
const FOUND_AT_ONCE = 4;
// How long a frame goes on drawing the picture that is waited for, and one that may be next.
const DRAWS_FOR_MS = 160;
const EARLY_FOR_MS = 30;
const APPEARS_MS = 220;
// How many finished pictures stay on either side of the chosen one, at 0.4 MB each.
const KEEPS_ASIDE = 1;
const PICTURE_TRIES = 2;
// What an entry of a picture has, in the bits over its surface.
const HAS_PLACE = 1 << 16;
const HAS_BOX = 1 << 17;
const HAS_TINT = 1 << 18;
const HAS_MATRIX = 1 << 19;
const IS_SMOOTH = 1 << 20;

// Where a picture is from, over the number of which one.
enum { FROM_NOWHERE, FROM_SURFACE, FROM_SHEET, FROM_LIT, FROM_PLANE, FROM_SPRITE, FROM_MODEL, FROM_MESH, FROM_MAN, FROM_FIXED, FROM_LIGHT, FROM_MOTE, FROM_BEAM, FROM_AROUND }
enum { FIXED_SKY, FIXED_TREAD, FIXED_RISER, FIXED_RISERS, FIXED_PLANET, FIXED_PLANET_FAR, FIXED_PETREL_FAR, FIXED_PETREL_NEAR, FIXED_ROUND, FIXED_GLARE, FIXED_ICE }

function fixedPictures() as Array<ResourceId> {
    return [Rez.Drawables.sky, Rez.Drawables.tread, Rez.Drawables.riser, Rez.Drawables.risers, Rez.Drawables.Planet, Rez.Drawables.PlanetFar, Rez.Drawables.PetrelFar, Rez.Drawables.PetrelNear, Rez.Drawables.Round, Rez.Drawables.Glare, Rez.Drawables.LeakIce] as Array<ResourceId>;
}

function savedGames() as Array<Array<Number> > {
    var known = Application.Storage.getValue(SAVES_KEY);
    return known == null ? [] as Array<Array<Number> > : known as Array<Array<Number> >;
}

function pieceKey(id as Number, piece as Number) as String {
    return "p" + id + "." + piece;
}

function forgetSave(it as Array<Number>) as Void {
    var all = savedGames();
    for (var i = all.size() - 1; i >= 0; i--) {
        if (all[i][SAVE_ID] == it[SAVE_ID]) { all.remove(all[i]); }
    }
    // First, so that one that is only half gone is never offered.
    Application.Storage.setValue(SAVES_KEY, all as Application.Storage.ValueType);
    erase(it[SAVE_ID]);
}

function erase(id as Number) as Void {
    Application.Storage.deleteValue("s" + id);
    // The header is stored after the rest, so a save that ran out of room has none.
    Application.Storage.deleteValue(pieceKey(id, 0));
    for (var i = 1; Application.Storage.getValue(pieceKey(id, i)) != null; i++) { Application.Storage.deleteValue(pieceKey(id, i)); }
}

function stampOf(level as Level) as Number {
    var stamp = SAVE_VERSION * 31 + sheets().size();
    var story = level.story as Array;
    for (var i = 0; i < 4; i++) { stamp = stamp * 31 + (story[i] as Array).size(); }
    for (var i = 0; i < level.cells.size(); i++) {
        if (level.cells[i] != CELL_BARREL && level.cells[i] != CELL_FLOOR) { stamp = stamp * 31 + level.cells[i] + i; }
    }
    return stamp * 31 + level.monsters.size();
}

// Saves a game over several frames: what the last one drew, then what the level has come to.
(:extendedCode)
class Saving {
    private var mId as Number;
    private var mEntry as Array<Number>;
    private var mState as Array?;
    var tape as Tape?;
    // When its frame was drawn, and which cameras are on the tape.
    var since as Number = 0;
    var filmed as Array<Number> = [] as Array<Number>;
    private var mView as TernView;
    private var mSheets as Number = sheets().size();
    private var mAt as Number = 0;
    private var mPiece as Array = [];
    private var mPieces as Number = 1;
    // Each picture that was drawn, where it is from, and how far into that it begins.
    private var mPictures as Array<Object> = [] as Array<Object>;
    private var mFrom as Array<Array<Number> > = [] as Array<Array<Number> >;
    // The colours of each, or none if they are its file's.
    private var mColours as Array<Array<Number> > = [] as Array<Array<Number> >;

    function initialize(view as TernView, state as Array, level as Number, ms as Number) {
        var all = savedGames();
        mId = all.size() == 0 ? 0 : all[all.size() - 1][SAVE_ID] + 1;
        mEntry = [mId, level, ms, Time.now().value()] as Array<Number>;
        mView = view;
        mState = state;
    }

    // Does one frame's share. Returns what there is to say once it is over, or nothing before.
    function advance() as String {
        try {
            var from = tape as Tape;
            var all = from.all;
            if (mAt < all.size()) {
                var known = mFrom.size();
                for (var i = 0; i < PACKS_AT_ONCE && mFrom.size() - known < FOUND_AT_ONCE && mAt < all.size() && mPiece.size() < PIECE_NUMBERS; i++) {
                    pack(all[mAt] as Array);
                    // The watch hasn't room for both.
                    all[mAt] = [];
                    mAt++;
                }
                if (mPiece.size() >= PIECE_NUMBERS || mAt == all.size()) {
                    store(pieceKey(mId, mPieces), mPiece);
                    mPieces++;
                    mPiece = [];
                }
                return "";
            }
            if (mState != null) {
                var sizes = [] as Array<Number>;
                for (var i = 0; i < from.surfaces.size(); i++) { sizes.add(from.surfaces[i].getWidth()).add(from.surfaces[i].getHeight()); }
                var origins = [] as Array<Number>;
                for (var i = 0; i < mFrom.size(); i++) { origins.add(mFrom[i][0]); }
                store(pieceKey(mId, 0), [SAVE_PICTURE_VERSION * 1000 + mSheets, origins, sizes, mPieces, mColours]);
                store("s" + mId, mState as Array);
                mState = null;
                return "";
            }
            store(SAVES_KEY, savedGames().add(mEntry) as Array);
            return "Saved";
        } catch (e instanceof Lang.StorageFullException) {
            erase(mId);
            return SAVES_FULL;
        }
    }

    private function store(key as String, what as Array) as Void {
        Application.Storage.setValue(key, what as Application.Storage.ValueType);
    }

    private function pack(one as Array) as Void {
        var what = one[0] as Number;
        var head = what | (one[1] as Number) << 8;
        var out = mPiece;
        if (what < TAPE_POLYGON) {
            out.add(head).addAll(one.slice(2, null));
        } else if (what == TAPE_POLYGON) {
            out.add(head).add(one.size() - 2).addAll(one.slice(2, null));
        } else {
            var which = numbered(one[2] as Object);
            var from = mFrom[which];
            if (from[0] >> 16 == FROM_NOWHERE) { return; }
            if (what == TAPE_BITMAP) {
                if (from[1] == 0 && from[2] == 0) {
                    out.add(head).add(which).add(one[3]).add(one[4]);
                    return;
                }
                one = [0, 0, 0, one[3], one[4], null, null, null, null, null, null, null];
                head += TAPE_PICTURE - TAPE_BITMAP;
            }
            packed(out, head, which, from, one);
        }
    }

    // The matrix counts from the corner of the whole picture that a cut one is from.
    private function packed(out as Array, head as Number, which as Number, from as Array<Number>, one as Array) as Void {
        var cut = from[1] != 0 || from[2] != 0 || from.size() > 3;
        var x = one[3] as Numeric;
        var y = one[4] as Numeric;
        if (x != 0 || y != 0) { head |= HAS_PLACE; }
        if (cut || one[7] != null) { head |= HAS_BOX; }
        if (one[9] != null) { head |= HAS_TINT; }
        if (one[10] != null && one[10] == Graphics.FILTER_MODE_BILINEAR) { head |= IS_SMOOTH; }
        if (one[11] != null) { head |= HAS_MATRIX; }
        out.add(head).add(which);
        if ((head & HAS_PLACE) != 0) { out.add(x).add(y); }
        if ((head & HAS_BOX) != 0) {
            var picture = mPictures[which] as Graphics.BufferedBitmap;
            var left = one[5] == null ? 0 : one[5] as Number;
            var top = one[6] == null ? 0 : one[6] as Number;
            out.add((left + from[1]) << 16 | (top + from[2])).add((one[7] == null ? picture.getWidth() - left : one[7] as Number) << 16 | (one[8] == null ? picture.getHeight() - top : one[8] as Number));
        }
        if ((head & HAS_TINT) != 0) { out.add(one[9]); }
        if ((head & HAS_MATRIX) == 0) { return; }
        var m = one[11] as Array<Float>;
        out.add(m[0]).add(m[1]).add(m[2] - m[0] * from[1] - m[1] * from[2]).add(m[3]).add(m[4]).add(m[5] - m[3] * from[1] - m[4] * from[2]);
    }

    private function numbered(picture as Object) as Number {
        var at = mPictures.indexOf(picture);
        if (at >= 0) { return at; }
        mPictures.add(picture);
        var from = mView.origin(picture, (tape as Tape).surfaces, mSheets);
        mFrom.add(from);
        var kind = from[0] >> 16;
        var colours = kind == FROM_FIXED || kind == FROM_MODEL ? (picture as Graphics.BufferedBitmap).getPalette() : null;
        mColours.add(colours == null ? [] as Array<Number> : colours as Array<Number>);
        return mPictures.size() - 1;
    }
}

(:extendedCode)
class Shown {
    var picture as Graphics.BufferedBitmap;
    private var mId as Number;
    private var mFrom as Array<Number> = [] as Array<Number>;
    private var mColours as Array<Array<Number> > = [] as Array<Array<Number> >;
    private var mHas as Array<Graphics.BufferedBitmap?> = [] as Array<Graphics.BufferedBitmap?>;
    private var mSurfaces as Array<Graphics.BufferedBitmap> = [] as Array<Graphics.BufferedBitmap>;
    private var mOnto as Array<Graphics.Dc> = [] as Array<Graphics.Dc>;
    private var mPieces as Number = 0;
    private var mNext as Number = 1;
    private var mDoneAt as Number = -APPEARS_MS;
    private var mPiece as Array = [];
    private var mAt as Number = 0;
    private var mLights as Array<Graphics.BufferedBitmap>?;
    private var mMatrix as Graphics.AffineTransform = new Graphics.AffineTransform();

    function initialize(id as Number, width as Number, height as Number) {
        mId = id;
        picture = $.buffer({:width => width, :height => height, :colorDepth => 16});
        var dc = picture.getDc();
        dc.setColor(0, 0);
        dc.clear();
        var head = Application.Storage.getValue(pieceKey(id, 0)) as Array?;
        if (head == null || head[0] != SAVE_PICTURE_VERSION * 1000 + sheets().size()) { return; }
        mFrom = head[1] as Array<Number>;
        for (var i = 0; i < mFrom.size(); i++) { mHas.add(null); }
        var sizes = head[2] as Array<Number>;
        mOnto.add(dc);
        for (var i = 0; i < sizes.size(); i += 2) {
            mSurfaces.add($.buffer({:width => sizes[i], :height => sizes[i + 1], :alphaBlending => Graphics.ALPHA_BLENDING_PARTIAL}));
            mOnto.add(mSurfaces[i / 2].getDc());
        }
        mPieces = head[3] as Number;
        mColours = head[4] as Array<Array<Number> >;
    }

    function done() as Boolean {
        return mNext >= mPieces && mAt >= mPiece.size();
    }

    // Of 1.
    function part() as Float {
        return mPieces < 2 ? 1.0 : (mNext - 2 + (mPiece.size() == 0 ? 1.0 : mAt.toFloat() / mPiece.size())) / (mPieces - 1);
    }

    // How dark it still is, as it appears once it is whole: 255 to 0.
    function dark() as Number {
        var ms = System.getTimer() - mDoneAt;
        return ms >= APPEARS_MS ? 0 : 255 - 255 * ms / APPEARS_MS;
    }

    function settled() as Boolean {
        return dark() == 0;
    }

    function advance(forMs as Number) as Void {
        var from = System.getTimer();
        while (!done() && System.getTimer() - from < forMs) {
            if (mAt >= mPiece.size()) {
                mPiece = Application.Storage.getValue(pieceKey(mId, mNext)) as Array;
                mNext++;
                mAt = 0;
                return;
            }
            for (var i = 0; i < 8 && mAt < mPiece.size(); i++) { draw(); }
        }
        if (!done()) { return; }
        mDoneAt = System.getTimer();
        mPiece = [];
        mAt = 0;
        mHas = [] as Array<Graphics.BufferedBitmap?>;
        mSurfaces = [] as Array<Graphics.BufferedBitmap>;
        mOnto = [] as Array<Graphics.Dc>;
        mLights = null;
    }

    private function draw() as Void {
        var a = mPiece;
        var i = mAt + 1;
        var head = a[mAt] as Number;
        var what = head & 255;
        var dc = mOnto[head >> 8 & 255];
        if (what >= TAPE_BITMAP) {
            place(dc, a, i, head, what);
            return;
        }
        if (what == TAPE_POLYGON) {
            var points = [] as Array<Graphics.Point2D>;
            var many = a[i] as Number;
            for (var k = 1; k <= many; k += 2) { points.add([a[i + k], a[i + k + 1]] as Graphics.Point2D); }
            dc.fillPolygon(points);
            mAt = i + 1 + many;
            return;
        }
        if (what >= TAPE_RECTANGLE) {
            shape(dc, what, a[i] as Numeric, a[i + 1] as Numeric, a[i + 2] as Numeric, what == TAPE_CIRCLE || what == TAPE_RING ? 0 : a[i + 3] as Numeric);
            mAt = i + (what == TAPE_CIRCLE || what == TAPE_RING ? 3 : 4);
            return;
        }
        mAt = i + 1;
        if (what == TAPE_COLOR) {
            dc.setColor(a[i] as Number, a[i + 1] as Number);
            mAt++;
        } else if (what == TAPE_FILL) {
            dc.setFill(a[i] as Number);
        } else if (what == TAPE_STROKE) {
            dc.setStroke(a[i] as Number);
        } else if (what == TAPE_PEN) {
            dc.setPenWidth(a[i] as Numeric);
        } else if (what == TAPE_BLEND) {
            dc.setBlendMode(a[i] as Graphics.BlendMode);
        } else if (what == TAPE_CLIP) {
            dc.setClip(a[i] as Numeric, a[i + 1] as Numeric, a[i + 2] as Numeric, a[i + 3] as Numeric);
            mAt += 3;
        } else {
            mAt = i;
            if (what == TAPE_CLEAR) { dc.clear(); } else { dc.clearClip(); }
        }
    }

    private function shape(dc as Graphics.Dc, what as Number, x as Numeric, y as Numeric, wide as Numeric, tall as Numeric) as Void {
        if (what == TAPE_RECTANGLE) {
            dc.fillRectangle(x, y, wide, tall);
        } else if (what == TAPE_LINE) {
            dc.drawLine(x, y, wide, tall);
        } else if (what == TAPE_CIRCLE) {
            dc.fillCircle(x, y, wide);
        } else if (what == TAPE_RING) {
            dc.drawCircle(x, y, wide);
        } else if (what == TAPE_ELLIPSE) {
            dc.fillEllipse(x, y, wide, tall);
        } else {
            dc.drawEllipse(x, y, wide, tall);
        }
    }

    private function place(dc as Graphics.Dc, a as Array, i as Number, head as Number, what as Number) as Void {
        var it = get(a[i] as Number);
        i++;
        if (what == TAPE_BITMAP) {
            dc.drawBitmap(a[i] as Numeric, a[i + 1] as Numeric, it);
            mAt = i + 2;
            return;
        }
        var x = 0 as Numeric;
        var y = 0 as Numeric;
        var how = {:filterMode => (head & IS_SMOOTH) != 0 ? Graphics.FILTER_MODE_BILINEAR : Graphics.FILTER_MODE_POINT};
        if ((head & HAS_PLACE) != 0) {
            x = a[i] as Numeric;
            y = a[i + 1] as Numeric;
            i += 2;
        }
        if ((head & HAS_BOX) != 0) {
            var corner = a[i] as Number;
            var size = a[i + 1] as Number;
            how.put(:bitmapX, corner >> 16);
            how.put(:bitmapY, corner & 0xFFFF);
            how.put(:bitmapWidth, size >> 16);
            how.put(:bitmapHeight, size & 0xFFFF);
            i += 2;
        }
        if ((head & HAS_TINT) != 0) {
            how.put(:tintColor, a[i] as Number);
            i++;
        }
        if ((head & HAS_MATRIX) != 0) {
            mMatrix.setMatrix([a[i] as Float, a[i + 1] as Float, a[i + 2] as Float, a[i + 3] as Float, a[i + 4] as Float, a[i + 5] as Float]);
            how.put(:transform, mMatrix);
            i += 6;
        }
        dc.drawBitmap2(x, y, it, how);
        mAt = i;
    }

    private function get(which as Number) as Graphics.BufferedBitmap {
        var known = mHas[which];
        if (known == null) {
            var from = mFrom[which] >> 16;
            var colours = mColours[which];
            if (colours.size() == 0) {
                known = made(from, mFrom[which] & 0xFFFF);
            } else {
                known = $.numbered(idOf(from, mFrom[which] & 0xFFFF), colours.size());
                known.setPalette(colours);
            }
            mHas[which] = known;
        }
        return known;
    }

    private function made(from as Number, which as Number) as Graphics.BufferedBitmap {
        if (from == FROM_SURFACE) { return mSurfaces[which]; }
        if (from == FROM_LIGHT) {
            if (mLights == null) { mLights = (new Lights()).pictures(); }
            return (mLights as Array<Graphics.BufferedBitmap>)[which];
        }
        if (from == FROM_MOTE) { return cloud(which); }
        if (from == FROM_BEAM) { return (new Beams([] as Array<Array<Float> >)).picture; }
        if (from == FROM_AROUND) { return (new Impostor(WatchUi.loadResource(aroundData()[which >> 12]) as Array, aroundPictures(which >> 12), [0.0, 0.0, 0.0, 0.0] as Array<Float>)).show(which & 255, which >> 8 & 15); }
        var soft = from == FROM_SPRITE && SOFT_SPRITES.indexOf(which) >= 0 || from == FROM_FIXED && which == FIXED_GLARE;
        if (from == FROM_SHEET && which >= SMALL * SHEETS * TALLNESS.size()) {
            var middle = made(from, which - SHEETS * TALLNESS.size());
            return $.shrunk(middle, middle.getWidth() / SHEET_WIDE[MIDDLE] * SHEET_WIDE[SMALL], SHEET_TALL[SMALL][which / SHEETS % TALLNESS.size()]);
        }
        var it = $.opened(idOf(from, which));
        var out = $.buffer({:width => it.getWidth(), :height => it.getHeight(), :alphaBlending => soft ? Graphics.ALPHA_BLENDING_FULL : Graphics.ALPHA_BLENDING_PARTIAL});
        out.getDc().drawBitmap(0, 0, it);
        return out;
    }

    private function idOf(from as Number, which as Number) as ResourceId {
        if (from == FROM_SHEET) { return sheets()[which] as ResourceId; }
        if (from == FROM_LIT) { return litSheets()[which] as ResourceId; }
        if (from == FROM_PLANE) { return grounds()[which >> 8][which & 255]; }
        if (from == FROM_SPRITE) { return $.sprites()[which]; }
        if (from == FROM_MODEL) { return modelSheets()[which]; }
        if (from == FROM_MESH) { return meshes()[2 * which + 1]; }
        if (from == FROM_MAN) { return manFrames(which / MAN_FILES)[which % MAN_FILES]; }
        return fixedPictures()[which];
    }
}
