import Toybox.Lang;

// How hard the machines are to fight. The engine asks each app for its own.
const MONSTER_HEALTH = [2, 3, 18] as Array<Number>;
// Of the middle of its picture, above the floor.
const MONSTER_HEIGHT = [0.72, 0.77, 0.72] as Array<Float>;
// In squares a second.
const MONSTER_SPEED = [1.1, 1.45, 1.2] as Array<Float>;
const MONSTER_COOLS_MS = [2300, 1250, 1700] as Array<Number>;
const SHOT_HURTS = 8;
const STRIKE_HURTS = 10;
// A flyer raises its hoses so long before it fires, and a heavy its arms before it swings.
const AIM_MS = 450;
const WARNS_MS = 400;
// And before the first swings that the player meets.
const LESSON_MS = 1100;
const KEEPER_LIGHTS = 1.5;
const PAIN_MS = 230;
// How long its claw stays out after that.
const SWUNG_MS = 280;
// What is heard when a ring starts in water that a lantern lights.
const DRIP = CUE_MORE;
const CUE_STOMP = CUE_MORE + 3;
const CUE_SERVO = CUE_MORE + 4;
const CUE_BREATH = CUE_MORE + 5;
const CUE_GASP = CUE_MORE + 6;
const CUE_RUB = CUE_MORE + 7;
const CUE_ARC = CUE_MORE + 8;
const CUE_RIVETS = CUE_MORE + 9;
const CUE_FLARE = CUE_MORE + 10;
const CUE_LINK = CUE_MORE + 11;
const CUE_THROUGH = CUE_MORE + 12;
const CUE_STRUCK = CUE_MORE + 13;
const CUE_SLAIN = CUE_MORE + 14;
const CUE_RIDDLED = CUE_MORE + 15;
const CUE_FRIED = CUE_MORE + 16;
const CUE_STICKS = CUE_MORE + 17;
const CUE_LINKED = CUE_MORE + 18;

// From about this many squares off the player's lantern leaves things dark, or 0 if it only fades.
const LANTERN_DIES = 4.6;
// The steepest slant that the pictures of a wall without large ones have. Fewer save memory, and what lies steeper is cut into more slices.
const MIDDLE_MOST = 6;
// Whether the smallest pictures are made from the middle ones as a level loads, instead of stored.
const SMALL_FROM_MIDDLE = true;
