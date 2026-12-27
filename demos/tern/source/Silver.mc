import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

// It lies still, runs over the floor, comes up out of its pool, walks as a body, tears, is in pieces, is in the leak, or is ice there.
enum { SILVER_LIES, SILVER_RUNS, SILVER_RISES, SILVER_WALKS, SILVER_TEARS, SILVER_BURSTS, SILVER_PLUGS, SILVER_FROZEN }
// In the order of art/cast/silver_sheets.py: its poses, a row of views each, then what lies on the floor and a drop.
const SILVER_VIEWS = 9;
const SILVER_STRIDE = 6;
const SILVER_RISE = 6;
const SILVER_RISES_IN = 4;
const SILVER_STRIKE = 10;
const SILVER_TEAR = 12;
const SILVER_LYING = 14 * SILVER_VIEWS;
const SILVER_POOLS = 3;
const SILVER_DROP = SILVER_LYING + SILVER_POOLS;
// The sine of how steeply its pools were photographed, and how far their edge is from their middle.
const POOL_SEEN = 0.407;
const POOL_REACH = 0.42;
const POOL_NEAREST = 0.35;
const POOL_CHANGES_MS = 210;

const SILVER_HEALTH = 4;
const SILVER_DROPS = 9;
const SILVER_MOST = 13;
const RISES_IN_MS = 950;
// How long its pieces lie where they fell, and how long the pool does before it rises.
const TEARS_MS = 110;
const SCATTERED_MS = 650;
const POOLED_MS = 420;
const DROPS_FALL = 5.2;
const DROPS_BOUNCE = 0.28;
const DROPS_SPEED_UP = 3.4;
const DROPS_FASTEST = 3.2;
const DROPS_MEET = 0.12;
const RUNS_SPEED = 2.5;
// It comes up once it is this near to the player, and no nearer to them than the second.
const RISES_WITHIN = 2.6;
const RISES_OFF = 1.1;
// From how near to the leak it runs there instead.
const LEAK_PULLS = 4.6;
const PLUG_MS = 7000;
// How much light it throws back, whatever its place has.
const SILVER_LEAST = 0x5A6068;

// A piece of it. `size` is a part of the whole.
(:extendedCode)
class Drop {
    var x as Float;
    var y as Float;
    var z as Float;
    var dx as Float;
    var dy as Float;
    var dz as Float;
    var size as Float;
    var speed as Float = 0.0;

    function initialize(at as Array<Float>, way as Array<Float>, size_ as Float) {
        x = at[0];
        y = at[1];
        z = at[2];
        dx = way[0];
        dy = way[1];
        dz = way[2];
        size = size_;
    }
}

// The body it takes. It fights as a heavy does, but nothing kills it.
(:extendedCode)
class SilverBody extends Monster {
    var hits as Number = 0;
    var thrownX as Float = 0.0;
    var thrownY as Float = 0.0;
    private var mSilver as Silver;

    function initialize(silver as Silver, column as Number, row as Number, level as Level) {
        Monster.initialize([BRUTE, column, row] as Array<Number>, 0, level);
        mSilver = silver;
        health = SILVER_HEALTH;
        awake = true;
    }

    function hit(much as Number) as Boolean {
        Monster.hit(much);
        dyingFor = -1;
        hits++;
        return false;
    }

    function push(dx as Float, dy as Float, much as Float) as Void {
        thrownX = dx * much;
        thrownY = dy * much;
    }

    function show(dc as Graphics.Dc, walls as Walls, lights as Lights) as Boolean {
        mSilver.figure(dc, walls, lights);
        return true;
    }
}

// Liquid metal: a shot makes it fall to drops, which find each other again.
(:extendedCode)
class Silver {
    var state as Number = SILVER_LIES;
    var x as Float;
    var y as Float;
    var body as SilverBody?;
    var drops as Array<Drop> = [] as Array<Drop>;
    // Whether it has just got into the leak, or out of it.
    var changed as Boolean = false;
    private var mFor as Number = 0;
    private var mAge as Number = 0;
    // How much of it is in its pool, of 1.
    private var mPooled as Float = 1.0;
    private var mGoal as Number;
    private var mHits as Number = 0;
    // How the last hit threw it, and which way it stood.
    private var mThrownX as Float = 0.0;
    private var mThrownY as Float = 0.0;
    private var mTurned as Float = 0.0;
    private var mModel as Number;
    // The square before the leak, or nothing.
    private var mLeak as Array<Number>;
    private var mCells as Array<Numeric>;
    private var mUnit as Float;
    private var mTint as Number = 0;
    private var mUnlit as Boolean = true;
    private var mMatrix as Graphics.AffineTransform = new Graphics.AffineTransform();
    private var mLook as Strip;

    // `from` is its square, its model's number and the square before the leak.
    function initialize(from as Array) {
        var column = from[0] as Number;
        var row = from[1] as Number;
        x = column + 0.5;
        y = row + 0.5;
        mGoal = row * LEVEL_WIDE + column;
        mModel = from[2] as Number;
        mLeak = from[3] as Array<Number>;
        mCells = WatchUi.loadResource(modelCells()[mModel]) as Array<Numeric>;
        mUnit = MODELS[mModel][0];
        mLook = {:bitmapX => 0, :bitmapY => 0, :bitmapWidth => 0, :bitmapHeight => 0, :transform => mMatrix, :tintColor => 0xFFFFFF, :filterMode => Graphics.FILTER_MODE_BILINEAR};
    }

    private function turn(next as Number) as Void {
        state = next;
        mFor = 0;
    }

    function wake() as Void {
        if (state == SILVER_LIES) { turn(SILVER_RISES); }
    }

    // For a saved game. What is in drops has run together again.
    function keep() as Array {
        var whole = state != SILVER_TEARS && state != SILVER_BURSTS;
        return [whole ? state : SILVER_RUNS, x, y, whole ? mFor : 0, mGoal, state == SILVER_WALKS ? (body as SilverBody).keep() : []];
    }

    function take(a as Array, world as World) as Void {
        state = a[0] as Number;
        x = a[1] as Float;
        y = a[2] as Float;
        mFor = a[3] as Number;
        mGoal = a[4] as Number;
        if (state != SILVER_WALKS) { return; }
        var made = new SilverBody(self, x.toNumber(), y.toNumber(), world.level);
        made.take(a[5] as Array);
        body = made;
        world.monsters.add(made);
    }

    // Returns whether there was any of it in the leak to freeze.
    function freeze() as Boolean {
        if (state != SILVER_PLUGS) { return false; }
        turn(SILVER_FROZEN);
        return true;
    }

    function advance(step as Number, world as World) as Void {
        mFor += step;
        mAge += step;
        for (var i = drops.size() - 1; i >= 0; i--) { fly(drops[i], step / 1000.0, world); }
        if (state == SILVER_WALKS) {
            walk(world);
        } else if (state == SILVER_TEARS) {
            if (mFor >= 2 * TEARS_MS) { burst(); }
        } else if (state == SILVER_BURSTS) {
            if (mFor > SCATTERED_MS) { gather(step / 1000.0, world); }
        } else if (state == SILVER_RUNS) {
            run(step / 1000.0, world);
        } else if (state == SILVER_RISES && mFor >= RISES_IN_MS) {
            stand(world);
        } else if (state == SILVER_PLUGS && mFor >= PLUG_MS) {
            changed = true;
            mPooled = 1.0;
            turn(SILVER_RUNS);
        }
    }

    private function stand(world as World) as Void {
        turn(SILVER_WALKS);
        var made = new SilverBody(self, x.toNumber(), y.toNumber(), world.level);
        made.x = x;
        made.y = y;
        made.facing = Math.atan2(world.x - x, world.y - y).toFloat();
        made.turned = made.facing;
        mHits = 0;
        body = made;
        world.monsters.add(made);
        world.sound(CUE_SERVO);
    }

    private function walk(world as World) as Void {
        var made = body as SilverBody;
        x = made.x;
        y = made.y;
        if (made.health <= 0) {
            tear(world);
            return;
        }
        // Each hit knocks a little of it off.
        if (made.hits > mHits && drops.size() < SILVER_MOST) {
            mHits = made.hits;
            splash(2, 0.05, 0.9, 0.5);
            world.sound(CUE_PAIN);
        }
        if (drops.size() > 0 && mFor > SCATTERED_MS) { gather(0.0, world); }
    }

    private function tear(world as World) as Void {
        var made = body as SilverBody;
        world.monsters.remove(made);
        mGoal = made.goal;
        mThrownX = made.thrownX;
        mThrownY = made.thrownY;
        mTurned = made.turned;
        body = null;
        mPooled = 0.0;
        world.sound(CUE_KILL);
        turn(SILVER_TEARS);
    }

    private function burst() as Void {
        splash(SILVER_DROPS, 0.1, 1.0, 1.0);
        for (var i = 0; i < drops.size(); i++) {
            drops[i].dx += mThrownX * 1.8;
            drops[i].dy += mThrownY * 1.8;
        }
        turn(SILVER_BURSTS);
    }

    private function splash(many as Number, size as Float, high as Float, hard as Float) as Void {
        var from = Math.rand() % 628 / 100.0;
        for (var i = 0; i < many && drops.size() < SILVER_MOST; i++) {
            var a = from + i * 2.4;
            var out = hard * (0.7 + Math.rand() % 100 / 90.0);
            var s = Math.sin(a).toFloat();
            var c = Math.cos(a).toFloat();
            var up = many > 2 ? 0.15 + high * i / many : high * 0.7;
            drops.add(new Drop([x + 0.18 * hard * s, y + 0.18 * hard * c, up] as Array<Float>, [out * s, out * c, (0.6 + Math.rand() % 100 / 60.0) * hard] as Array<Float>, size * (0.7 + Math.rand() % 60 / 100.0)));
        }
    }

    private function fly(d as Drop, t as Float, world as World) as Void {
        if (d.z <= 0 && d.dz <= 0) { return; }
        var toX = d.x + d.dx * t;
        var toY = d.y + d.dy * t;
        if (world.canSlide(d.x, d.y, toX, toY, 0.0)) {
            d.x = toX;
            d.y = toY;
        } else {
            d.dx = -0.3 * d.dx;
            d.dy = -0.3 * d.dy;
        }
        d.dz -= DROPS_FALL * t;
        d.z += d.dz * t;
        if (d.z > 0) { return; }
        d.z = 0.0;
        d.dx *= 0.35;
        d.dy *= 0.35;
        d.dz = d.dz < -1.2 ? -d.dz * DROPS_BOUNCE : 0.0;
    }

    private function leaks() as Boolean {
        if (mLeak.size() == 0) { return false; }
        var dx = mLeak[0] + 0.5 - x;
        var dy = mLeak[1] + 0.5 - y;
        return dx * dx + dy * dy < LEAK_PULLS * LEAK_PULLS;
    }

    // Draws the drops to its middle, each faster and faster.
    private function gather(t as Float, world as World) as Void {
        if (t == 0) { t = 0.05; }
        var all = drops;
        for (var i = all.size() - 1; i >= 0; i--) {
            var d = all[i];
            if (d.z > 0) { continue; }
            var dx = x - d.x;
            var dy = y - d.y;
            var far = Math.sqrt(dx * dx + dy * dy).toFloat();
            d.speed += DROPS_SPEED_UP * t;
            if (d.speed > DROPS_FASTEST) { d.speed = DROPS_FASTEST; }
            var by = d.speed * t;
            if (far > by + DROPS_MEET) {
                d.x += dx / far * by;
                d.y += dy / far * by;
                // As `shown` stretches it.
                d.dx = dx / far * d.speed;
                d.dy = dy / far * d.speed;
                continue;
            }
            mPooled += d.size;
            all.remove(d);
        }
        if (all.size() > 0 || state != SILVER_BURSTS) { return; }
        mPooled = 1.0;
        turn(SILVER_RUNS);
    }

    // As a pool it goes after the player, or to the leak, and flows under doors.
    private function run(t as Float, world as World) as Void {
        if (mFor < POOLED_MS) { return; }
        var by = RUNS_SPEED * t;
        if (leaks()) {
            if (goes(mLeak[0] + 0.5, mLeak[1] + 0.5, by)) {
                changed = true;
                turn(SILVER_PLUGS);
            }
            return;
        }
        if (!goes(mGoal % LEVEL_WIDE + 0.5, mGoal / LEVEL_WIDE % LEVEL_HIGH + 0.5, by)) { return; }
        var dx = world.x - x;
        var dy = world.y - y;
        var far = dx * dx + dy * dy;
        if (far < RISES_WITHIN * RISES_WITHIN && far > RISES_OFF * RISES_OFF) {
            turn(SILVER_RISES);
            return;
        }
        var steps = world.field.steps;
        var best = far < RISES_OFF * RISES_OFF ? -1 : steps[mGoal];
        var links = world.level.links[mGoal] as Array<Number>;
        for (var i = 0; i < links.size(); i++) {
            var next = steps[links[i]];
            if (best < 0 ? next > steps[mGoal] && next != FAR : next < best && next > 0) {
                best = next;
                mGoal = links[i];
            }
        }
    }

    // Returns whether it is there.
    private function goes(toX as Float, toY as Float, by as Float) as Boolean {
        var dx = toX - x;
        var dy = toY - y;
        var far = Math.sqrt(dx * dx + dy * dy).toFloat();
        if (far <= by) {
            x = toX;
            y = toY;
            return true;
        }
        x += dx / far * by;
        y += dy / far * by;
        return false;
    }

    // Each drop's place, then the pool's or that of what rises out of it.
    function places() as Array<Array<Float> > {
        mUnlit = true;
        var out = [] as Array<Array<Float> >;
        for (var i = 0; i < drops.size(); i++) { out.add([drops[i].x, drops[i].y, drops[i].z] as Array<Float>); }
        if (state == SILVER_LIES || state == SILVER_RUNS || state == SILVER_RISES || state == SILVER_TEARS || state == SILVER_BURSTS && mPooled > 0) { out.add([x, y, 0.0] as Array<Float>); }
        return out;
    }

    function show(dc as Graphics.Dc, walls as Walls, lights as Lights, i as Number) as Void {
        // One light for all of it, once for each picture.
        if (mUnlit) {
            mUnlit = false;
            light(walls, lights, x, y);
        }
        if (i < drops.size()) {
            var d = drops[i];
            if (d.z <= 0) {
                pool(dc, walls, d.x, d.y, Math.sqrt(d.size).toFloat() * 0.62, i);
            } else {
                drop(dc, walls, d, i);
            }
            return;
        }
        if (state == SILVER_TEARS) {
            stands(dc, walls, SILVER_TEAR + (mFor < TEARS_MS ? 0 : 1), mTurned, 0.0);
            return;
        }
        if (state != SILVER_RISES) {
            pool(dc, walls, x, y, Math.sqrt(mPooled).toFloat() * 0.62 + 0.03 * Math.sin(mAge / 190.0).toFloat(), 0);
            return;
        }
        var part = mFor * SILVER_RISES_IN / RISES_IN_MS;
        if (part >= SILVER_RISES_IN) { part = SILVER_RISES_IN - 1; }
        stands(dc, walls, SILVER_RISE + part, Math.atan2(walls.x - x, walls.y - y).toFloat(), 0.0);
    }

    // The body where it stands, with a little of it round its feet.
    function figure(dc as Graphics.Dc, walls as Walls, lights as Lights) as Void {
        var made = body as SilverBody;
        x = made.x;
        y = made.y;
        light(walls, lights, x, y);
        if (walls.flip > 0) { pool(dc, walls, x, y, 0.40, 1); }
        var pose = made.aims ? SILVER_STRIKE : made.poseFor > 0 ? SILVER_STRIKE + 1 : (made.gone * SILVER_STRIDE).toNumber() % SILVER_STRIDE;
        stands(dc, walls, pose, made.turned, made.painFor > 0 ? 0.10 * Math.sin(made.painFor / 24.0).toFloat() : 0.0);
    }

    // What falls on it, and never so little that it is just black.
    private function light(walls as Walls, lights as Lights, atX as Float, atY as Float) as Void {
        var tint = walls.level.glows ? walls.level.glow(atX, atY) : UNLIT;
        if (lights.many > 0) { tint = lights.on(tint, atX, atY); }
        var out = 0;
        for (var shift = 16; shift >= 0; shift -= 8) {
            var least = SILVER_LEAST >> shift & 255;
            out |= (least + (tint >> shift & 255) * (255 - least) / 255) << shift;
        }
        mTint = out;
    }

    private function put(dc as Graphics.Dc, walls as Walls, at as Number) as Void {
        var cells = mCells;
        var look = mLook;
        look[:bitmapX] = cells[at] as Number;
        look[:bitmapY] = cells[at + 1] as Number;
        look[:bitmapWidth] = cells[at + 2] as Number;
        look[:bitmapHeight] = cells[at + 3] as Number;
        look[:tintColor] = walls.flip > 0 ? mTint : dimmed(mTint, MURK);
        dc.drawBitmap2(0, 0, walls.kit.models[mModel] as Graphics.BufferedBitmap, look);
    }

    // `wide` is how many times its picture's size it is.
    private function pool(dc as Graphics.Dc, walls as Walls, atX as Float, atY as Float, wide as Float, which as Number) as Void {
        var dx = atX - walls.x;
        var dy = atY - walls.y;
        var ahead = dx * walls.sin + dy * walls.cos;
        if (ahead < POOL_NEAREST || walls.flip < 0) { return; }
        var scale = walls.focal / ahead;
        var grow = scale * mUnit * wide;
        var flat = grow * walls.eye / Math.sqrt(ahead * ahead + walls.eye * walls.eye).toFloat() / POOL_SEEN;
        var at = 6 * (SILVER_LYING + (mAge / POOL_CHANGES_MS + which) % SILVER_POOLS);
        mMatrix.setMatrix([grow, 0.0, walls.middle + (dx * walls.cos - dy * walls.sin) * scale - grow * (mCells[at + 4] as Float), 0.0, flat, walls.horizon + walls.eye * scale - flat * (mCells[at + 5] as Float)]);
        put(dc, walls, at);
    }

    // In the air, drawn out along its way over the screen.
    private function drop(dc as Graphics.Dc, walls as Walls, d as Drop, which as Number) as Void {
        var dx = d.x - walls.x;
        var dy = d.y - walls.y;
        var ahead = dx * walls.sin + dy * walls.cos;
        if (ahead < POOL_NEAREST || walls.flip < 0) { return; }
        var scale = walls.focal / ahead;
        var grow = scale * mUnit * Math.pow(d.size, 0.4).toFloat() * 0.44;
        var wayX = d.dx * walls.cos - d.dy * walls.sin;
        var fast = Math.sqrt(wayX * wayX + d.dz * d.dz).toFloat();
        var s = fast > 0.05 ? wayX / fast : 0.0;
        var c = fast > 0.05 ? -d.dz / fast : 1.0;
        var long = grow * (1 + 0.32 * fast);
        var thin = grow / (1 + 0.14 * fast);
        var at = 6 * (SILVER_DROP + which % SILVER_POOLS);
        // Drawn out without being turned, so that its light stays on top.
        var a = thin * c * c + long * s * s;
        var b = (long - thin) * s * c;
        var e = thin * s * s + long * c * c;
        var u = (mCells[at + 4] as Float);
        var v = (mCells[at + 5] as Float);
        mMatrix.setMatrix([a, b, walls.middle + (dx * walls.cos - dy * walls.sin) * scale - a * u - b * v, b, e, walls.horizon + (walls.eye - d.z) * scale - b * u - e * v]);
        put(dc, walls, at);
    }

    // The view of a pose that is the nearest to how it stands, its feet on the floor.
    private function stands(dc as Graphics.Dc, walls as Walls, pose as Number, turned as Float, lean as Float) as Void {
        var dx = x - walls.x;
        var dy = y - walls.y;
        var ahead = dx * walls.sin + dy * walls.cos;
        if (ahead < POOL_NEAREST) { return; }
        var aside = dx * walls.cos - dy * walls.sin;
        var s = Math.sin(turned).toFloat();
        var c = Math.cos(turned).toFloat();
        var frontX = s * walls.cos - c * walls.sin;
        var frontZ = s * walls.sin + c * walls.cos;
        var across = frontX * ahead - frontZ * aside;
        var view = (Math.atan2(across.abs(), -frontX * aside - frontZ * ahead) * (SILVER_VIEWS - 1) / Math.PI + 0.5).toNumber();
        var mirror = across > 0;
        // The other half of its stride is the first one mirrored.
        if (mirror && pose < SILVER_STRIDE) { pose = (pose + SILVER_STRIDE / 2) % SILVER_STRIDE; }
        var at = 6 * (pose * SILVER_VIEWS + view);
        var scale = walls.focal / ahead;
        var grow = scale * mUnit;
        var wide = mirror ? -grow : grow;
        var tall = walls.flip * grow;
        mMatrix.setMatrix([wide, -lean * tall, walls.middle + aside * scale - wide * (mCells[at + 4] as Float) + lean * tall * (mCells[at + 5] as Float), 0.0, tall, walls.horizon + walls.eye * scale - tall * (mCells[at + 5] as Float)]);
        put(dc, walls, at);
    }
}
