import Toybox.Lang;

// How hard the machines are to fight. The engine asks each app for its own.
const MONSTER_HEALTH = [2, 3, 18] as Array<Number>;
// In squares a second.
const MONSTER_SPEED = [1.1, 1.45, 1.2] as Array<Float>;
const MONSTER_COOLS_MS = [2300, 1250, 1700] as Array<Number>;
const SHOT_HURTS = 8;
const STRIKE_HURTS = 10;
// A flyer raises its hoses so long before it fires, and a heavy its arms before it swings.
const AIM_MS = 450;
const WARNS_MS = 400;
const PAIN_MS = 230;
// How long its arms stay up after that.
const SWUNG_MS = 0;
