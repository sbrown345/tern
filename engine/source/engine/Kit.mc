import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

const SLANTS = 2 * MOST + 1;
const SHEETS = 3;
const SHEET_SLANTS = SLANTS / SHEETS;
const LIT_SLANTS = MOST / LIT_EVERY * 2 + 1;
// The smallest pictures have no steeper slant. Few walls so far off need one, and `Walls.face` cuts those into slices.
const SMALL = 2;
const SMALL_MOST = 4;
const MIDDLE = 1;

// A file's picture, decoded for as long as it is held. Without `get`, a draw that finds no room to decode it ends the app past any `catch`, and a buffer made for its copy can push it out again.
function opened(id as ResourceId) as WatchUi.BitmapResource {
    try {
        return (WatchUi.loadResource(id) as Graphics.BitmapReference).get() as WatchUi.BitmapResource;
    } catch (e instanceof Graphics.OutOfGraphicsMemoryException) {
        refusals++;
        var picture = (WatchUi.loadResource(id) as Graphics.BitmapReference).get() as WatchUi.BitmapResource;
        noteRefusal("picture", picture.getWidth(), picture.getHeight());
        return picture;
    }
}

var refusals as Number = 0;

(:debug)
function noteRefusal(what as String, wide as Number, tall as Number) as Void {
    System.println("R " + what + " " + wide + "x" + tall);
}

(:release)
function noteRefusal(what as String, wide as Number, tall as Number) as Void {}

// Asks twice, as Garmin's simulator now and then refuses a buffer that fits, and gives it at once when asked again.
function buffer(options as { :width as Number, :height as Number, :palette as Array<Graphics.ColorType>, :colorDepth as Number, :alphaBlending as Graphics.AlphaBlending }) as Graphics.BufferedBitmap {
    try {
        return Graphics.createBufferedBitmap(options).get() as Graphics.BufferedBitmap;
    } catch (e instanceof Graphics.OutOfGraphicsMemoryException) {
        refusals++;
        noteRefusal("buffer", options[:width] as Number, options[:height] as Number);
        return Graphics.createBufferedBitmap(options).get() as Graphics.BufferedBitmap;
    }
}

// A smaller copy of a picture, each pixel the mean of those it covers.
function shrunk(picture as Graphics.BufferedBitmap, wide as Number, tall as Number) as Graphics.BufferedBitmap {
    var out = $.buffer({:width => wide, :height => tall, :alphaBlending => Graphics.ALPHA_BLENDING_PARTIAL});
    var scale = new Graphics.AffineTransform();
    scale.scale(wide.toFloat() / picture.getWidth(), tall.toFloat() / picture.getHeight());
    out.getDc().drawBitmap2(0, 0, picture, {:transform => scale, :filterMode => Graphics.FILTER_MODE_BILINEAR});
    return out;
}

// Large buffers first, as each takes about as long to make as a small one.
(:debug)
const ROOM_SIDES = [[512, 256], [128, 128]] as Array<Array<Number> >;
// More than a pool of 8 MB holds, even of the small ones alone.
(:debug)
const ROOM_BUFFERS = 300;

(:debug)
function roomInKbByFillingPool() as Number {
    var all = [] as Array<Graphics.BufferedBitmap>;
    var bytes = 0;
    for (var i = 0; i < ROOM_SIDES.size(); i++) {
        var wide = ROOM_SIDES[i][0];
        var tall = ROOM_SIDES[i][1];
        try {
            // A release build refuses a loop without an end.
            while (all.size() < ROOM_BUFFERS) {
                all.add($.buffer({:width => wide, :height => tall, :colorDepth => 16}));
                bytes += 2 * wide * tall;
            }
        } catch (e instanceof Graphics.OutOfGraphicsMemoryException) {
            refusals--;
        }
    }
    return bytes / 1024;
}

// A picture of numbers under `many`, for `setPalette` to give their colours. Each number is stored as a colour that 16 bits keep apart.
// A watch draws it in here only if it is stored with a palette no longer than `many`, and `setPalette` takes only lists as long as that.
function numbered(id as ResourceId, many as Number) as Graphics.BufferedBitmap {
    var numbers = [] as Array<Number>;
    for (var i = 0; i < many; i++) { numbers.add((i >> 5) << 21 | (i >> 2 & 7) << 13 | (i & 3) << 6); }
    var picture = $.opened(id);
    var out = $.buffer({:width => picture.getWidth(), :height => picture.getHeight(), :palette => numbers});
    out.getDc().drawBitmap(0, 0, picture);
    return out;
}

// The pictures one level needs, in buffers, which the watch draws several times faster than resources.
class Kit {
    // By size, then part, then slant. The largest are whole sheets of seven slants, as rows are padded to 64 bytes and a sheet wastes less.
    var pictures as Array<Array<Array<Graphics.BufferedBitmap> > > = [] as Array<Array<Array<Graphics.BufferedBitmap> > >;
    // For each slant, how many times farther its right edge is than its left one.
    var slants as Array<Float> = [] as Array<Float>;
    // By part, then slant: what light from the left catches, then from the right.
    var lit as Array<Array<Graphics.BufferedBitmap> > = [] as Array<Array<Graphics.BufferedBitmap> >;
    var planes as Array<Graphics.BufferedBitmap> = [] as Array<Graphics.BufferedBitmap>;
    var sky as Graphics.BufferedBitmap?;
    var sprites as Array<Graphics.BufferedBitmap> = [] as Array<Graphics.BufferedBitmap>;
    // By their place in MODELS.
    var models as Array<Graphics.BufferedBitmap?> = new Array<Graphics.BufferedBitmap?>[MODELS.size()];
    var cells as Array<Array<Numeric>?> = new Array<Array<Numeric>?>[MODELS.size()];
    // The top of a step, its front, and the fronts of two.
    var steps as Array<Graphics.BufferedBitmap> = [] as Array<Graphics.BufferedBitmap>;
    private var mHasSky as Boolean = false;
    private var mSteps as Boolean = false;
    private var mSprites as Number = 0;
    var done as Number = 0;
    private var mSheets as Array<ResourceId?> = sheets();
    private var mLitSheets as Array<ResourceId?> = litSheets();
    private var mWanted as Array<Number> = [] as Array<Number>;
    private var mAhead as Number = 0;
    // The level it holds, or is loading.
    var wanted as Number = -1;

    // By part, the steepest slant that its middle pictures have. Those are the largest it has unless it is one of the level's `close`.
    var steepest as Array<Number> = [] as Array<Number>;
    // By size, then part, how many of the steepest slants its first sheet leaves out.
    private var mLacks as Array<Array<Number> > = [] as Array<Array<Number> >;

    function initialize() {
        for (var k = -MOST; k <= MOST; k++) { slants.add(Math.pow(Math.E, k * STEP).toFloat()); }
        for (var size = 0; size < SHEET_WIDE.size(); size++) {
            var parts = [] as Array<Array<Graphics.BufferedBitmap> >;
            var lacks = [] as Array<Number>;
            for (var p = 0; p < TALLNESS.size(); p++) {
                parts.add([] as Array<Graphics.BufferedBitmap>);
                lacks.add(0);
            }
            pictures.add(parts);
            mLacks.add(lacks);
        }
        for (var p = 0; p < TALLNESS.size(); p++) {
            lit.add([] as Array<Graphics.BufferedBitmap>);
            steepest.add(MOST);
        }
    }

    // Lets go of what this level doesn't use, and lists what it still lacks.
    function want(n as Number, level as Level) as Void {
        wanted = n;
        done = 0;
        mWanted = [] as Array<Number>;
        planes = [] as Array<Graphics.BufferedBitmap>;
        mSteps = !level.flat && (level.cellar || level.tall);
        mHasSky = !level.flat && !mSteps;
        if (!mHasSky) { sky = null; }
        if (!mSteps) { steps = [] as Array<Graphics.BufferedBitmap>; }
        mSprites = level.tall || level.wire.size() > 0 ? $.sprites().size() : level.flames.size() > 0 ? SPRITE_LAMP : SPRITE_BRAZIER0;
        if (sprites.size() > mSprites) { sprites = sprites.slice(0, mSprites); }
        mAhead = grounds()[n].size() + (mHasSky ? 1 : 0);
        // The largest come first, while there is room for one more copy.
        for (var i = 0; i < models.size(); i++) {
            if (level.models.indexOf(i) < 0) {
                models[i] = null;
                cells[i] = null;
            } else if (models[i] == null) {
                mWanted.add(mSheets.size() + mLitSheets.size() + i);
            }
        }
        for (var p = 0; p < TALLNESS.size(); p++) {
            // A lantern's light falls along the steepest pictures themselves.
            var most = level.lantern != 0 || level.close.indexOf(p) >= 0 ? MOST : MIDDLE_MOST;
            if (most != steepest[p]) {
                pictures[MIDDLE][p] = [] as Array<Graphics.BufferedBitmap>;
                if (SMALL_FROM_MIDDLE) { pictures[SMALL][p] = [] as Array<Graphics.BufferedBitmap>; }
            }
            steepest[p] = most;
        }
        for (var size = 0; size < pictures.size(); size++) {
            for (var p = 0; p < TALLNESS.size(); p++) {
                if ((size == 0 ? level.close : level.parts).indexOf(p) < 0) {
                    pictures[size][p] = [] as Array<Graphics.BufferedBitmap>;
                } else if (size != SMALL || !SMALL_FROM_MIDDLE) {
                    for (var sheet = pictures[size][p].size() / SHEET_SLANTS; sheet < SHEETS; sheet++) {
                        var i = (size * TALLNESS.size() + p) * SHEETS + sheet;
                        if (mSheets[i] != null) { mWanted.add(i); }
                    }
                }
            }
        }
        for (var p = 0; p < TALLNESS.size(); p++) {
            if (level.close.indexOf(p) < 0) {
                lit[p] = [] as Array<Graphics.BufferedBitmap>;
            } else if (lit[p].size() == 0 && mLitSheets[p] != null) {
                mWanted.add(mSheets.size() + p);
            }
        }
    }

    function many() as Number {
        return mWanted.size() + mAhead + 1;
    }

    // Copies one more sheet, the floors and ceilings first, as those need the most room while they are copied. A step that runs out of memory can be tried again.
    function load() as Void {
        var many = mWanted.size();
        if (done < grounds()[wanted].size()) {
            planes.add(whole(grounds()[wanted][done]));
        } else if (done < mAhead) {
            if (sky == null) { sky = whole(Rez.Drawables.sky); }
        } else if (done < many + mAhead) {
            var i = mWanted[done - mAhead];
            if (i >= mSheets.size() + mLitSheets.size()) {
                i -= mSheets.size() + mLitSheets.size();
                models[i] = i == MIRROR_MODEL ? numbered(modelSheets()[i], 256) : whole(modelSheets()[i]);
                cells[i] = WatchUi.loadResource(modelCells()[i]) as Array<Numeric>;
                done++;
                return;
            }
            if (i >= mSheets.size()) {
                shine(i - mSheets.size());
                done++;
                return;
            }
            var size = i / SHEETS / TALLNESS.size();
            var part = i / SHEETS % TALLNESS.size();
            if (size == 0) {
                var sheet = whole(mSheets[i] as ResourceId);
                for (var k = 0; k < SHEET_SLANTS; k++) { pictures[0][part].add(sheet); }
            } else {
                var first = 0;
                var last = SHEET_SLANTS - 1;
                var most = size == SMALL ? SMALL_MOST : steepest[part];
                var from = i % SHEETS * SHEET_SLANTS - MOST;
                if (from < -most) { first = -most - from; }
                if (from + last > most) { last = most - from; }
                var sheet = $.opened(mSheets[i] as ResourceId);
                var lacks = 0;
                if (i % SHEETS == 0) {
                    lacks = SHEET_SLANTS - sheet.getWidth() / SHEET_WIDE[size];
                    mLacks[size][part] = lacks;
                }
                var made = cut(sheet, first - lacks, last - lacks, SHEET_WIDE[size], SHEET_TALL[size][part], 0);
                var small = size == MIDDLE && SMALL_FROM_MIDDLE ? smaller(made, from + first, part) : [] as Array<Graphics.BufferedBitmap>;
                for (var k = 0; k < SHEET_SLANTS; k++) { pictures[size][part].add(made[k < first ? 0 : k > last ? last - first : k - first]); }
                for (var k = 0; k < small.size(); k++) { pictures[SMALL][part].add(small[k]); }
            }
        } else {
            var ids = $.sprites();
            if (mSteps && steps.size() == 0) { steps = [whole(Rez.Drawables.tread), whole(Rez.Drawables.riser), whole(Rez.Drawables.risers)] as Array<Graphics.BufferedBitmap>; }
            while (sprites.size() < mSprites) { sprites.add(copied(ids[sprites.size()], SOFT_SPRITES.indexOf(sprites.size()) < 0 ? Graphics.ALPHA_BLENDING_PARTIAL : Graphics.ALPHA_BLENDING_FULL)); }
        }
        done++;
    }

    // For a tape: which sheet one of its pictures is from, then from which of its pixels, right and down. Null if it isn't one of its own.
    (:saves)
    function origin(picture as Object) as Array<Number>? {
        for (var size = 0; size < pictures.size(); size++) {
            for (var part = 0; part < pictures[size].size(); part++) {
                var at = (pictures[size][part] as Array).indexOf(picture);
                if (at < 0) { continue; }
                var sheet = at / SHEET_SLANTS;
                var i = (size * TALLNESS.size() + part) * SHEETS + sheet;
                if (size == 0) { return [i, 0, 0] as Array<Number>; }
                var most = size == SMALL ? SMALL_MOST : steepest[part];
                var slant = at - MOST;
                if (slant < -most) { slant = -most; }
                return [i, (slant + MOST - sheet * SHEET_SLANTS - (sheet == 0 ? mLacks[SMALL_FROM_MIDDLE ? MIDDLE : size][part] : 0)) * SHEET_WIDE[size], 0] as Array<Number>;
            }
        }
        for (var part = 0; part < lit.size(); part++) {
            var at = (lit[part] as Array).indexOf(picture);
            if (at >= 0) { return [mSheets.size() + part, at % LIT_SLANTS * LIT_WIDE, at / LIT_SLANTS * LIT_TALL[part]] as Array<Number>; }
        }
        return null;
    }

    // The smallest pictures for the slants of one sheet, from its middle ones, the first of which has the slant `from`.
    private function smaller(made as Array<Graphics.BufferedBitmap>, from as Number, part as Number) as Array<Graphics.BufferedBitmap> {
        var out = [] as Array<Graphics.BufferedBitmap>;
        var last = null as Number?;
        for (var k = 0; k < SHEET_SLANTS; k++) {
            var slant = (pictures[SMALL][part].size() / SHEET_SLANTS) * SHEET_SLANTS - MOST + k;
            slant = slant < -SMALL_MOST ? -SMALL_MOST : slant > SMALL_MOST ? SMALL_MOST : slant;
            out.add(slant == last ? out[k - 1] : $.shrunk(made[slant - from], SHEET_WIDE[SMALL], SHEET_TALL[SMALL][part]));
            last = slant;
        }
        return out;
    }

    private function shine(part as Number) as Void {
        var sheet = $.opened(mLitSheets[part] as ResourceId);
        var tall = LIT_TALL[part];
        var left = cut(sheet, 0, LIT_SLANTS - 1, LIT_WIDE, tall, 0);
        lit[part] = left.addAll(cut(sheet, 0, LIT_SLANTS - 1, LIT_WIDE, tall, tall));
    }

    // Some of the pictures side by side in a sheet, from the row `top`.
    private function cut(sheet as WatchUi.BitmapResource, first as Number, last as Number, wide as Number, tall as Number, top as Number) as Array<Graphics.BufferedBitmap> {
        var made = [] as Array<Graphics.BufferedBitmap>;
        for (var k = first; k <= last; k++) {
            var picture = $.buffer({:width => wide, :height => tall, :alphaBlending => Graphics.ALPHA_BLENDING_PARTIAL});
            picture.getDc().drawBitmap(-k * wide, -top, sheet);
            made.add(picture);
        }
        return made;
    }

    private function whole(id as ResourceId) as Graphics.BufferedBitmap {
        return copied(id, Graphics.ALPHA_BLENDING_PARTIAL);
    }

    private function copied(id as ResourceId, edges as Graphics.AlphaBlending) as Graphics.BufferedBitmap {
        var picture = $.opened(id);
        var out = $.buffer({:width => picture.getWidth(), :height => picture.getHeight(), :alphaBlending => edges});
        out.getDc().drawBitmap(0, 0, picture);
        return out;
    }
}
