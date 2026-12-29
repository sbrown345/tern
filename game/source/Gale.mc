import Toybox.Lang;
import Toybox.Math;

const GALE_GATHERS = 3.4;
const GALE_FASTEST = 7.0;
// Each thing gives way a little after the one before.
const GALE_APART_MS = 230;
const GALE_LIFTS = 0.35;
const GALE_OUT = 0.3;
const GALE_SPINS = 5.0;

// The air going out through a hole in the hull, and what it takes along: loose machines and the level's things.
(:extendedCode)
class Gale {
    private var mX as Float;
    private var mY as Float;
    private var mAge as Number = 0;

    function initialize(x as Float, y as Float) {
        mX = x;
        mY = y;
    }

    function keep() as Array {
        return [mX, mY, mAge];
    }

    function take(a as Array, world as World) as Void {
        mAge = a[2] as Number;
    }

    function advance(step as Number, world as World) as Void {
        mAge += step;
        for (var i = world.monsters.size() - 1; i >= 0; i--) {
            var m = world.monsters[i];
            var to = m.dyingFor >= 0 ? null : carried(m.x, m.y, i, step);
            if (to == null) { continue; }
            if (to.size() == 0) {
                world.monsters.remove(m);
                continue;
            }
            m.awake = false;
            m.x = to[0];
            m.y = to[1];
            m.z += GALE_LIFTS * step / 1000;
            m.turned += GALE_SPINS * step / 1000 * (i % 2 == 0 ? 1 : -1);
            m.facing = m.turned;
        }
        for (var i = 0; i < world.props.size(); i++) {
            var it = world.props[i];
            var to = it.shown ? carried(it.x, it.y, i + 1, step) : null;
            if (to == null) { continue; }
            it.shown = to.size() > 0;
            if (it.shown) {
                it.x = to[0];
                it.y = to[1];
                it.z += GALE_LIFTS * step / 1000;
                it.facing += GALE_SPINS * step / 1000;
            }
        }
        world.propsVersion++;
    }

    // Where something goes, or nothing at all once it is out. Null as long as it holds.
    private function carried(x as Float, y as Float, which as Number, step as Number) as Array<Float>? {
        var ms = mAge - which * GALE_APART_MS;
        if (ms <= 0) { return null; }
        var dx = mX - x;
        var dy = mY - y;
        var far = Math.sqrt(dx * dx + dy * dy).toFloat();
        var speed = GALE_GATHERS * ms / 1000;
        var by = (speed > GALE_FASTEST ? GALE_FASTEST : speed) * step / 1000;
        if (far < by + GALE_OUT) { return [] as Array<Float>; }
        return [x + dx / far * by, y + dy / far * by] as Array<Float>;
    }
}
