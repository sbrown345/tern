import Toybox.Lang;

// How hard the machines are to fight. The engine asks each app for its own.
const MONSTER_HEALTH = [2, 4, 18] as Array<Number>;
// In squares a second.
const MONSTER_SPEED = [1.1, 1.75, 1.2] as Array<Float>;
const MONSTER_COOLS_MS = [2300, 900, 1700] as Array<Number>;
const SHOT_HURTS = 9;
const STRIKE_HURTS = 13;
// A flyer raises its hoses so long before it fires, and a heavy its arms before it swings.
const AIM_MS = 260;
const WARNS_MS = 0;
const PAIN_MS = 190;
// How long its arms stay up after that.
const SWUNG_MS = 320;
