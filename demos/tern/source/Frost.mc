import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

// As art/leakice.py has them.
const FROST_STEPS = 31;
const FROST_LEANS = 8;
const FROST_NUMBERS = FROST_STEPS * FROST_LEANS + 1;
const FROST_GROWS_MS = 2600;
const FROST_WIDE = 2.6;
const FROST_LOW = 0.04;
const FROST_TOP = 1.84;
const FROST_SQUARES_A_GLINT = 0.14;
const FROST_SLICES = 2;
// It crosses this many squares of the wall, which are drawn one by one as others can stand before each.
const FROST_SQUARES = 3;
const FROST_EDGE = 0xF6FCFF;
const FROST_GLINT = 0xDCEEFA;
const FROST_ROW = 8;
// Nearest to the leak first: it gets thinner further out.
const FROST_COLOURS = [
    [0x5B7996, 0x7595B0, 0x9AB9CF, 0xB3CDDE, 0x8CACC4, 0x6787A3, 0x7F9FB9, 0x55738E],
    [0x55718C, 0x6B88A2, 0x8AA6BC, 0xA0B8C9, 0x7E9CB3, 0x5F7C97, 0x7391AA, 0x506B86],
    [0x4E6781, 0x607992, 0x7891A7, 0x8A9FB1, 0x6F89A0, 0x567089, 0x668098, 0x4A627C],
    [0x475C75, 0x546A82, 0x677C92, 0x738699, 0x60768C, 0x4D637C, 0x596F87, 0x445971]
] as Array<Array<Number> >;

// Ice that grows over a wall which faces north, and glitters as one walks by. Its picture says when each pixel freezes.
(:extendedCode)
class Frost {
    private var mNumbers as Graphics.BufferedBitmap;
    private var mPlate as Graphics.BufferedBitmap;
    private var mMiddle as Float;
    private var mFoot as Float;
    private var mWide as Number;
    private var mTall as Number;
    // The first row of the picture that is under the ceiling.
    private var mCut as Number;
    private var mSeen as Number = -1;
    private var mGlint as Number = 0;
    private var mRows as Array<Array<Number> > = [] as Array<Array<Number> >;
    // What it looks like once it has grown, for each glint seen so far.
    private var mGrown as Array<Array<Number>?> = new Array<Array<Number>?>[FROST_LEANS];
    private var mEdge as Array<Number> = [] as Array<Number>;
    private var mClear as Array<Number> = [] as Array<Number>;
    private var mMatrix as Graphics.AffineTransform = new Graphics.AffineTransform();
    private var mLook as Strip;

    function initialize(numbers as Graphics.BufferedBitmap, middle as Float, foot as Float, ceiling as Float) {
        mNumbers = numbers;
        mMiddle = middle;
        mFoot = foot;
        mWide = numbers.getWidth();
        mTall = numbers.getHeight();
        mCut = ceiling < FROST_TOP ? Math.ceil((FROST_TOP - ceiling) / (FROST_TOP - FROST_LOW) * mTall).toNumber() : 0;
        for (var i = 0; i < FROST_COLOURS.size(); i++) { mRows.add(FROST_COLOURS[i].slice(null, null)); }
        for (var i = 0; i < FROST_LEANS; i++) {
            mEdge.add(FROST_EDGE);
            mClear.add(Graphics.COLOR_TRANSPARENT);
        }
        mPlate = Graphics.createBufferedBitmap({:width => mWide, :height => mTall, :alphaBlending => Graphics.ALPHA_BLENDING_PARTIAL}).get() as Graphics.BufferedBitmap;
        mLook = {:bitmapX => 0, :bitmapY => mCut, :bitmapWidth => 0, :bitmapHeight => mTall - mCut, :transform => mMatrix, :tintColor => 0xFFFFFF, :filterMode => Graphics.FILTER_MODE_BILINEAR};
    }

    // For a tape.
    function picture() as Graphics.BufferedBitmap {
        return mNumbers;
    }

    private function freeze(age as Number, from as Float) as Void {
        var now = age >= FROST_GROWS_MS ? FROST_STEPS + 1 : age * FROST_STEPS / FROST_GROWS_MS;
        var glint = (from / FROST_SQUARES_A_GLINT).toNumber() % FROST_LEANS;
        var seen = now * FROST_LEANS + glint;
        // On tape it is painted again, and the plate in hand isn't.
        if (seen == mSeen && tape == null) { return; }
        mSeen = tape == null ? seen : -1;
        var colours = now > FROST_STEPS ? mGrown[glint] : null;
        if (colours == null) {
            colours = coloursAt(now, glint);
            if (now > FROST_STEPS) { mGrown[glint] = colours; }
        }
        mNumbers.setPalette(colours);
        var on = paper(mPlate);
        on.setColor(Graphics.COLOR_TRANSPARENT, Graphics.COLOR_TRANSPARENT);
        on.clear();
        on.drawBitmap(0, 0, mNumbers);
    }

    private function coloursAt(now as Number, glint as Number) as Array<Number> {
        var rows = mRows;
        for (var i = 0; i < rows.size(); i++) {
            rows[i][mGlint] = FROST_COLOURS[i][mGlint];
            rows[i][glint] = FROST_GLINT;
        }
        mGlint = glint;
        var colours = [Graphics.COLOR_TRANSPARENT] as Array<Number>;
        var until = now > FROST_STEPS ? FROST_STEPS : now - 1;
        for (var i = 0; i < until; i++) { colours.addAll(rows[i / FROST_ROW]); }
        if (now <= FROST_STEPS) {
            colours.addAll(mEdge);
            colours.addAll(mEdge);
            for (var i = now + 1; i < FROST_STEPS; i++) { colours.addAll(mClear); }
        }
        return colours.slice(0, FROST_NUMBERS);
    }

    // Of its squares, the one at `which`. `age` is for how long it has been freezing, in milliseconds.
    function draw(dc as Graphics.Dc, walls as Walls, which as Number, age as Number) as Void {
        if (walls.y >= mFoot || walls.flip < 0) { return; }
        var begins = which + (FROST_WIDE - FROST_SQUARES) / 2;
        var at = walls.stand(mMiddle - FROST_WIDE / 2, mFoot, 0, 1, begins < 0 ? 0.0 : begins, begins + 1 > FROST_WIDE ? FROST_WIDE : begins + 1);
        if (at == null) { return; }
        freeze(age, walls.x);
        var x0 = at[0];
        var z0 = at[1];
        var ax = at[2];
        var az = at[3];
        var from = at[4];
        var to = at[5];
        if (z0 + az * from < FEED_NEAREST) { from = (FEED_NEAREST - z0) / az; }
        if (z0 + az * to < FEED_NEAREST) { to = (FEED_NEAREST - z0) / az; }
        var focal = walls.focal;
        var middle = walls.middle;
        var level = walls.horizon;
        var over = (walls.eye - FROST_TOP) * focal;
        var under = (walls.eye - FROST_LOW) * focal;
        var za = z0 + az * from;
        var zb = z0 + az * to;
        var many = 1 + (Math.ln(zb / za).abs() * FROST_SLICES).toNumber();
        if (many > FROST_SLICES) { many = FROST_SLICES; }
        var across = mWide / FROST_WIDE;
        var t = from;
        var x = middle + focal * (x0 + ax * t) / za;
        var top = level + over / za;
        var foot = level + under / za;
        var look = mLook;
        for (var i = 1; i <= many; i++) {
            var next = from + (to - from) * i / many;
            var z = z0 + az * next;
            var right = middle + focal * (x0 + ax * next) / z;
            var nextTop = level + over / z;
            var nextFoot = level + under / z;
            var u = t * across;
            var first = u.toNumber();
            var last = Math.ceil(next * across).toNumber();
            if (last > mWide) { last = mWide; }
            var wide = (right - x) / ((next - t) * across);
            var lean = (nextTop + nextFoot - top - foot) / 2 / ((next - t) * across);
            var down = (foot - top + nextFoot - nextTop) / 2 / mTall;
            look[:bitmapX] = first;
            look[:bitmapWidth] = last - first;
            mMatrix.setMatrix([wide, 0.0, x - u * wide, lean, down, (top + foot) / 2 - down * mTall / 2 - u * lean]);
            dc.drawBitmap2(0, 0, mPlate, look);
            t = next;
            x = right;
            top = nextTop;
            foot = nextFoot;
        }
    }
}
