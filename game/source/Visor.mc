import Toybox.Graphics;
import Toybox.Lang;

const VISOR_FALLS_MS = 700;
const VISOR_RIM = 26;
const VISOR_DARK = 0x14181C;
const VISOR_EDGE = 0xB87333;

// A helmet's visor that shows the room as it was. On its way over the eyes both times are in view, one on either side of its edge.
class Visor {
    // What it says over the view.
    var label as String;
    var owned as Boolean = false;
    // How far over the eyes it is, of 1, and whether it is to be there.
    var part as Float = 0.0;
    var down as Boolean = false;
    // Whether the room at both times has been drawn, for it to move over.
    var ready as Boolean = false;
    // The things that are only there then, and only now.
    private var mThen as Array<Number>;
    private var mNow as Array<Number>;

    function initialize(from as Array) {
        label = from[0] as String;
        mThen = from[1] as Array<Number>;
        mNow = from[2] as Array<Number>;
    }

    function advance(step as Number) as Void {
        if (!ready) { return; }
        var by = step.toFloat() / VISOR_FALLS_MS;
        part = down ? part + by : part - by;
        if (part > 1) { part = 1.0; }
        if (part < 0) { part = 0.0; }
        if (rests()) { ready = false; }
    }

    function rests() as Boolean {
        return part == (down ? 1.0 : 0.0);
    }

    function keep() as Array {
        return [owned, down];
    }

    function take(a as Array, world as World) as Void {
        owned = a[0] as Boolean;
        down = a[1] as Boolean;
        part = down ? 1.0 : 0.0;
    }

    // Takes it off without a scene having to wait for it.
    function off() as Void {
        down = false;
        part = 0.0;
        ready = false;
    }

    // Down to which row of the screen it is.
    function edge(tall as Number) as Number {
        return (tall * part * part * (3 - 2 * part)).toNumber();
    }

    function dress(world as World, then as Boolean) as Void {
        for (var i = 0; i < mThen.size(); i++) { world.props[mThen[i]].shown = then; }
        for (var i = 0; i < mNow.size(); i++) { world.props[mNow[i]].shown = !then; }
        world.propsVersion++;
    }

    function draw(dc as Graphics.Dc) as Void {
        var wide = dc.getWidth();
        var tall = dc.getHeight();
        if (part < 1) {
            var y = edge(tall);
            dc.setColor(VISOR_DARK, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(0, y - VISOR_RIM / 2, wide, VISOR_RIM);
            dc.setColor(VISOR_EDGE, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(0, y + VISOR_RIM / 2 - 5, wide, 3);
            return;
        }
        dc.setPenWidth(VISOR_RIM);
        dc.setColor(VISOR_DARK, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(wide / 2, tall / 2, wide / 2);
        dc.setPenWidth(3);
        dc.setColor(VISOR_EDGE, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(wide / 2, tall / 2, wide / 2 - VISOR_RIM / 2);
        dc.setPenWidth(1);
    }
}
