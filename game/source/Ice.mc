import Toybox.Graphics;
import Toybox.Lang;

const ICE_FROM = 3.2;
// Farther than this it can't be seen any more, and its pictures go.
const ICE_GONE = 5.5;

// Frost that creeps over a wall as the player comes up to it.
(:extendedCode)
class Ice {
    private var mMiddle as Float;
    private var mFoot as Float;
    private var mFor as Number = 0;
    private var mFrost as Frost?;

    // `at` is the middle of a wall that faces south, and its y.
    function initialize(at as Array<Float>) {
        mMiddle = at[0];
        mFoot = at[1];
    }

    function keep() as Array {
        return [mFor];
    }

    function take(a as Array, world as World) as Void {
        mFor = a[0] as Number;
    }

    function advance(step as Number, world as World) as Void {
        var dx = world.x - mMiddle;
        var dy = world.y - mFoot;
        var far = dx * dx + dy * dy;
        if (far > ICE_GONE * ICE_GONE) {
            mFrost = null;
            return;
        }
        // Loaded before it shows, so that its growth doesn't stutter.
        if (mFrost == null) { mFrost = new Frost(numbered(Rez.Drawables.LeakIce, FROST_NUMBERS), mMiddle, mFoot, WALL); }
        if (mFor > 0 || far < ICE_FROM * ICE_FROM) { mFor += step; }
    }

    function places() as Array<Array<Float> > {
        var out = [] as Array<Array<Float> >;
        if (mFrost == null || mFor == 0) { return out; }
        for (var i = 0; i < FROST_SQUARES; i++) { out.add([mMiddle - 1 + i, mFoot - 0.05, 0.0] as Array<Float>); }
        return out;
    }

    function show(dc as Graphics.Dc, walls as Walls, i as Number) as Void {
        (mFrost as Frost).draw(dc, walls, i, mFor);
    }

    // For a tape.
    function picture() as Graphics.BufferedBitmap? {
        return mFrost == null ? null : (mFrost as Frost).picture();
    }
}
