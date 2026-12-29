import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

const DESCENT_SPEED = 2.4;
const DESCENT_STARTS_MS = 900;
const DESCENT_DARK = 0.55;

// A ride down. The room stays where it is, and one of its walls slides up past the player who looks straight at it.
(:extendedCode)
class Descent {
    var runs as Boolean = false;
    private var mX as Number;
    private var mFrom as Number;
    private var mMany as Number;
    private var mLights as Array<Number>;
    private var mParts as Array<Number>;
    private var mFor as Number = 0;
    private var mDeep as Float = 0.0;

    // `from` is the x of an east wall, its first y and the one after its last, then the light on each of its squares, then the parts that go by.
    function initialize(from as Array<Number>, level as Level) {
        mX = from[0];
        mFrom = from[1];
        mMany = from[2] - from[1];
        mParts = [] as Array<Number>;
        mLights = from.slice(3, 3 + mMany);
        for (var i = 3 + mMany; i < from.size(); i++) { mParts.add(level.parts.indexOf(from[i])); }
    }

    function keep() as Array {
        return [runs, mFor, mDeep];
    }

    function take(a as Array, world as World) as Void {
        runs = a[0] as Boolean;
        mFor = a[1] as Number;
        mDeep = a[2] as Float;
    }

    function advance(step as Number) as Void {
        if (!runs) { return; }
        mFor += step;
        var part = mFor < DESCENT_STARTS_MS ? mFor.toFloat() / DESCENT_STARTS_MS : 1.0;
        mDeep += DESCENT_SPEED * part * step / 1000;
    }

    // The last is drawn first: a clip to between the car's floor and its ceiling, then two rows of wall, then the clip's end.
    function places() as Array<Array<Float> > {
        var out = [] as Array<Array<Float> >;
        if (!runs) { return out; }
        var at = [mX - 0.5, mFrom + mMany / 2.0, 0.0] as Array<Float>;
        for (var i = 2 * mMany + 2; i > 0; i--) { out.add(at); }
        return out;
    }

    // Returns the wall that `Walls` is to draw, if this is one.
    function show(dc as Graphics.Dc, walls as Walls, i as Number) as Array<Numeric>? {
        if (i == 0) {
            dc.clearClip();
            return null;
        }
        if (i > 2 * mMany) {
            var scale = walls.focal / (mX - walls.x);
            var top = walls.horizon - (WALL - walls.eye) * scale;
            dc.setClip(0, top, dc.getWidth(), WALL * scale);
            return null;
        }
        i--;
        var at = walls.stand(mX.toFloat(), mFrom + i / 2 + 1.0, 2, 1, 0.0, 1.0);
        if (at == null) { return null; }
        var row = (mDeep / WALL).toNumber() + i % 2;
        // Row 0 is the room's own wall.
        var foot = mDeep - row * WALL;
        var tint = mLights[i / 2];
        return (at as Array<Numeric>).addAll([mParts[row % mParts.size()], row % 2 == 0 ? tint : dimmed(tint, DESCENT_DARK), (EYE - walls.eye + foot) * walls.focal] as Array<Numeric>);
    }
}
