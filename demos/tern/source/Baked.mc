// Written by art/bake.py.
import Toybox.Lang;

const EYE = 0.64;
const WALL = 1.5;
const TALLNESS = [1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 0.64, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.0, 1.0, 1.0, 1.45, 1.5, 1.36, 1.36, 1.36, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 2.0, 2.0, 2.0, 2.0, 2.0, 3.5, 3.5, 1.5, 1.5, 2.0, 2.0, 3.5, 0.64, 1.5, 1.5, 1.5, 1.5, 1.5, 2.0, 2.0, 3.5, 0.64, 1.5, 1.5, 1.5, 1.5, 1.5, 2.0, 2.0, 1.5, 1.5, 0.64, 1.5, 2.0, 3.5, 1.5, 2.0, 1.5, 2.0, 1.5, 2.0, 1.5, 2.0, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 2.0, 1.5, 2.0, 1.5, 1.5, 1.5, 2.0, 1.5, 2.0, 1.5, 1.5, 2.0, 1.5, 2.0, 3.5, 3.5, 1.5, 2.0, 1.5, 2.0, 1.5, 1.5, 1.5, 2.0, 1.5, 1.5, 2.0, 2.0, 1.0, 1.5, 2.0, 3.5] as Array<Float>;
const SHEET_WIDE = [72, 48, 24] as Array<Number>;
const MIDDLE_WIDE = 48;
const SMALL_WIDE = 24;
const SHEET_TALL = [[120, 120, 120, 120, 120, 120, 120, 120, 51, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 80, 80, 80, 116, 120, 109, 109, 109, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 51, 120, 120, 120, 120, 120, 120, 120, 120, 51, 120, 120, 120, 120, 120, 120, 120, 120, 120, 51, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 80, 120, 120, 120], [80, 80, 80, 80, 80, 80, 80, 80, 34, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 53, 53, 53, 77, 80, 73, 73, 73, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 34, 80, 80, 80, 80, 80, 80, 80, 80, 34, 80, 80, 80, 80, 80, 80, 80, 80, 80, 34, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 53, 80, 80, 80], [40, 40, 40, 40, 40, 40, 40, 40, 17, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 27, 27, 27, 39, 40, 36, 36, 36, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 17, 40, 40, 40, 40, 40, 40, 40, 40, 17, 40, 40, 40, 40, 40, 40, 40, 40, 40, 17, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 27, 40, 40, 40]] as Array<Array<Number> >;
const LIT_WIDE = 64;
const LIT_TALL = [64, 64, 64, 64, 64, 64, 64, 64, 27, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 43, 43, 43, 62, 64, 58, 58, 58, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 27, 64, 64, 64, 64, 64, 64, 64, 64, 27, 64, 64, 64, 64, 64, 64, 64, 64, 64, 27, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 43, 64, 64, 64] as Array<Number>;
const LIT_EVERY = 2;
const LIT_GAIN = 2.0;
const RAIL_PART = 27;
const DOOR_PART = 9;
// The side of a train's closed wagon, its end and its back.
const WAGON_PART = 29;
const WAGON_END_PART = 30;
const WAGON_BACK_PART = 31;
// The parts that have a straight rail along the floor and the ceiling, and its colour.
const RAILED = [0, 1, 2, 4, 5, 7, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 28] as Array<Number>;
const RAIL_COLOUR = 4211788;
const STICKS_OUT = [13, 14, 16, 17, 18, 19, 20, 21, 22, 23, 38, 39, 83, 84, 93, 94, 99, 100] as Array<Number>;
// The parts that can be seen through, for depth.ts.
const OPEN_PARTS = [26, 27, 79, 80, 81, 82] as Array<Number>;
const CRACK_PART = 10;
const STEP = 0.14;
const MOST = 10;
const LEVEL_WIDE = 18;
const LEVEL_HIGH = 14;
const RAISED = 1.0;
const FLOOR_EDGES = [7.5, 4.6753, 3.6842, 3.0188, 2.5229, 2.1347, 1.8217, 1.5643, 1.3498, 1.1691, 1.0156, 0.8845, 0.7719, 0.6741, 0.64] as Array<Float>;
const YARD_EDGES = [11.0, 6.6835, 4.3966, 3.4597, 2.8212, 2.344, 1.9709, 1.671, 1.4253, 1.2215, 1.0507, 0.9065, 0.7839, 0.6787, 0.5876, 0.5087, 0.47] as Array<Float>;
const CEILING_EDGES = [7.5, 3.6735, 2.6634, 2.0172, 1.562, 1.2261, 0.9713, 0.86] as Array<Float>;
const TIP_FLOOR_EDGES = [10.5, 6.8108, 4.6654, 3.7604, 3.1327, 2.6558, 2.277, 1.9676, 1.7102, 1.4933, 1.3085, 1.15, 1.0131, 0.8943, 0.7907, 0.6998, 0.6193, 0.548, 0.485, 0.4292, 0.3798, 0.33] as Array<Float>;
const TIP_CEILING_EDGES = [7.5, 4.6154, 3.6209, 2.9549, 2.4599, 2.0734, 1.7628, 1.5082, 1.2965, 1.1188, 0.9684, 0.8403, 0.7306, 0.6353, 0.58] as Array<Float>;
const STEEPEST_TIP = 0.466;
const CELLAR_EDGES = [8.5, 4.7442, 3.4935, 2.7312, 2.1919, 1.7864, 1.4708, 1.2199, 1.0172, 0.8517, 0.7155, 0.6012, 0.5052, 0.47] as Array<Float>;
const HIGH_EDGES = [11.0, 6.7692, 4.4494, 3.5173, 2.8801, 2.4024, 2.0277, 1.7256, 1.4774, 1.2708, 1.0971, 0.95, 0.86] as Array<Float>;
const ROOF_EDGES = [8.5, 4.6364, 3.3894, 2.6305, 2.0961, 1.6962, 1.3868, 1.1421, 0.9457, 0.86] as Array<Float>;
const HALL_EDGES = [13.0, 7.8, 5.4832, 4.0221, 3.0156, 2.2914, 1.7566, 1.3513, 1.0394, 0.7996, 0.6151, 0.47] as Array<Float>;
const LOW_EDGES = [13.0, 5.4832, 3.0156, 2.2174, 1.6304, 1.1988, 0.8815, 0.6482, 0.47] as Array<Float>;
const GALLERY_EDGES = [13.0, 7.8, 5.4832, 4.0221, 3.0156, 2.2914, 1.7566, 1.3513, 1.0394, 0.7996, 0.6151, 0.47] as Array<Float>;
const UNDER_EDGES = [13.0, 8.7313, 6.557, 5.103, 4.0487, 3.2517, 2.6336, 2.1461, 1.7567, 1.4399, 1.1803, 0.9674, 0.86] as Array<Float>;
const FALL = 0.62;
const STEPS = 6;
const TREAD_WIDE = 192;
// How bright the picture is on the whole.
const TREAD_LIGHT = 0.40;
const TREAD_TALL = 32;
const RISER_WIDE = 192;
const RISER_TALL = 20;
const SKY_WIDE = 1024;
const SKY_TALL = 114;
// Of its top row, for above it.
const SKY_TOP = 0x000000;
const FOGS = 8;
const SECTORS = 16;
const SPRITE_WIDE = [8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 64, 64, 64, 64, 60, 60, 60, 60, 60, 60, 60, 60, 60, 32, 40, 40, 40, 40, 60, 60, 40, 32, 32, 20, 20, 64, 128, 8, 8, 8, 56] as Array<Number>;
const SPRITE_TALL = [5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 9, 5, 14, 14, 73, 73, 27, 27, 60, 60, 60, 60, 60, 60, 60, 60, 60, 33, 40, 40, 40, 40, 80, 80, 79, 34, 34, 20, 20, 64, 32, 8, 8, 8, 58] as Array<Number>;

enum { SPRITE_DRONE0, SPRITE_DRONE1, SPRITE_BRUTE0, SPRITE_BRUTE1, SPRITE_BRUTE2, SPRITE_WARDEN0, SPRITE_WARDEN1, SPRITE_HEALTH, SPRITE_AMMO, SPRITE_KEY, SPRITE_BARREL, SPRITE_GUN, SPRITE_ROCKETS, SPRITE_LAUNCHER0, SPRITE_LAUNCHER1, SPRITE_ROCKET0, SPRITE_ROCKET1, SPRITE_TURNED0, SPRITE_TURNED1, SPRITE_BOOM0, SPRITE_BOOM1, SPRITE_BOOM2, SPRITE_BOOM3, SPRITE_BOOM4, SPRITE_BOOM5, SPRITE_BOOM6, SPRITE_BOOM7, SPRITE_BOOM8, SPRITE_PUFF, SPRITE_STEAM0, SPRITE_STEAM1, SPRITE_STEAM2, SPRITE_STEAM3, SPRITE_GRIP0, SPRITE_GRIP1, SPRITE_HAND, SPRITE_SPARK0, SPRITE_SPARK1, SPRITE_EYE0, SPRITE_EYE1, SPRITE_BLADES, SPRITE_SHADE, SPRITE_BRAZIER0, SPRITE_BRAZIER1, SPRITE_BRAZIER2, SPRITE_LAMP }

// Of each thing that is seen from every side: how many squares a pixel is, its directions in a radian and in each part of a turn that looks alike, its views, its first view, where the pictures of its lamp start or -1, how far its lowest point is below its middle, and its lamp if that has none: how high, how far to the front and how wide.
const MODELS = [[0.008763, 5.092958, 32.0, 17.0, 0.0, 68.0, 0.488108, 0.0, 0.0, 0.0], [0.010417, 5.092958, 32.0, 17.0, 0.0, 68.0, 1.298333, 0.0, 0.0, 0.0], [0.021277, 2.546479, 16.0, 9.0, 0.0, 36.0, 1.302766, 0.0, 0.0, 0.0], [0.011637, 2.546479, 16.0, 9.0, 0.0, -1.0, 0.423949, 0.0, 0.0, 0.0], [0.010975, 5.092958, 16.0, 9.0, 0.0, -1.0, 0.191289, 0.0, 0.0, 0.0], [0.010882, 5.092958, 16.0, 9.0, 0.0, -1.0, 0.19685, 0.0, 0.0, 0.0], [0.01123, 5.092958, 16.0, 9.0, 0.0, -1.0, 0.255493, 0.0, 0.0, 0.0], [0.003924, 2.546479, 16.0, 9.0, 0.0, -1.0, 0.095934, 0.0, 0.0, 0.0], [0.008836, 2.546479, 16.0, 9.0, 0.0, -1.0, 0.187932, 0.0, 0.0, 0.0], [0.01366, 5.092958, 1.0, 1.0, 0.0, -1.0, 0.529335, 0.0, 0.0, 0.0], [0.011593, 5.092958, 1.0, 1.0, 0.0, -1.0, 0.614882, 0.0, 0.0, 0.0], [0.005223, 2.546479, 16.0, 9.0, 0.0, -1.0, 0.163123, 0.0, 0.0, 0.0], [0.006005, 7.639437, 48.0, 25.0, 0.0, -1.0, 0.299774, 0.0, 0.0, 0.0], [0.008841, 7.639437, 48.0, 25.0, 0.0, -1.0, 0.24526, 0.0, 0.0, 0.0], [0.01499, 2.546479, 16.0, 16.0, 0.0, -1.0, 0.025632, 0.0, 0.0, 0.0], [0.010417, 2.546479, 16.0, 9.0, 0.0, -1.0, 0.40625, 0.0, 0.0, 0.0], [0.0125, 2.546479, 16.0, 9.0, 0.0, 9.0, 1.1, 0.0, 0.0, 0.0], [0.011905, 2.546479, 16.0, 9.0, 0.0, -1.0, 0.339286, 0.0, 0.0, 0.0], [0.009615, 5.092958, 32.0, 17.0, 0.0, -1.0, 0.117885, 0.0, 0.0, 0.0], [0.011364, 5.092958, 32.0, 17.0, 0.0, -1.0, 0.052386, 0.0, 0.0, 0.0], [0.010417, 2.546479, 16.0, 9.0, 0.0, -1.0, 0.249479, 0.0, 0.0, 0.0], [0.010417, 0.159155, 1.0, 1.0, 0.0, -1.0, 0.024896, 0.0, 0.0, 0.0], [0.020833, 2.546479, 16.0, 9.0, 0.0, -1.0, 1.447917, 0.0, 0.0, 0.0]] as Array<Array<Float> >;
// For each of MODELS, the one that a level without its own pictures draws it with, or -1.
const MODEL_SMALLER = [-1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1] as Array<Number>;
// For each of the flyer's pictures: where the hub of its blades is, then where their right and their front point, to the right and up in squares.
const BLADES = [0.0, 0.2664, 0.2464, 0.0, 0.0, 0.0554, 0.0, 0.2664, 0.2419, 0.0106, -0.0491, 0.0543, 0.0, 0.2664, 0.2284, 0.0208, -0.0961, 0.051, 0.0, 0.2664, 0.2063, 0.0303, -0.139, 0.0458, 0.0, 0.2664, 0.1762, 0.0388, -0.1762, 0.0388, 0.0, 0.2664, 0.139, 0.0458, -0.2063, 0.0303, 0.0, 0.2664, 0.0961, 0.051, -0.2284, 0.0208, 0.0, 0.2664, 0.0491, 0.0543, -0.2419, 0.0106, 0.0, 0.2664, 0.0, 0.0554, -0.2464, 0.0, 0.0, 0.2664, -0.0491, 0.0543, -0.2419, -0.0106, 0.0, 0.2664, -0.0961, 0.051, -0.2284, -0.0208, 0.0, 0.2664, -0.139, 0.0458, -0.2063, -0.0303, 0.0, 0.2664, -0.1762, 0.0388, -0.1762, -0.0388, 0.0, 0.2664, -0.2063, 0.0303, -0.139, -0.0458, 0.0, 0.2664, -0.2284, 0.0208, -0.0961, -0.051, 0.0, 0.2664, -0.2419, 0.0106, -0.0491, -0.0543, 0.0, 0.2664, -0.2464, 0.0, -0.0, -0.0554, 0.0, 0.2604, 0.243, 0.0, 0.0, 0.0752, 0.0045, 0.2605, 0.2387, 0.0103, -0.0476, 0.0741, 0.0088, 0.2607, 0.226, 0.0202, -0.0933, 0.071, 0.0128, 0.2612, 0.2049, 0.0295, -0.1353, 0.066, 0.0163, 0.2618, 0.1761, 0.0379, -0.172, 0.0592, 0.0, 0.2664, 0.139, 0.0458, -0.2063, 0.0303, 0.0, 0.2664, 0.0961, 0.051, -0.2284, 0.0208, 0.0, 0.2664, 0.0491, 0.0543, -0.2419, 0.0106, 0.0, 0.2664, 0.0, 0.0554, -0.2464, 0.0, 0.0, 0.2664, -0.0491, 0.0543, -0.2419, -0.0106, 0.0, 0.2664, -0.0961, 0.051, -0.2284, -0.0208, 0.0, 0.2664, -0.139, 0.0458, -0.2063, -0.0303, 0.0, 0.2664, -0.1762, 0.0388, -0.1762, -0.0388, 0.0, 0.2664, -0.2063, 0.0303, -0.139, -0.0458, 0.0, 0.2664, -0.2284, 0.0208, -0.0961, -0.051, 0.0, 0.2664, -0.2419, 0.0106, -0.0491, -0.0543, 0.0, 0.2664, -0.2464, 0.0, -0.0, -0.0554, 0.0, 0.2526, 0.2398, 0.0, 0.0, 0.0935, 0.0088, 0.2527, 0.2357, 0.0099, -0.0458, 0.0925, 0.0173, 0.2533, 0.2236, 0.0196, -0.0898, 0.0896, 0.0251, 0.2542, 0.2036, 0.0286, -0.1306, 0.085, 0.0321, 0.2554, 0.176, 0.0369, -0.1668, 0.0787, 0.0, 0.2664, 0.139, 0.0458, -0.2063, 0.0303, 0.0, 0.2664, 0.0961, 0.051, -0.2284, 0.0208, 0.0, 0.2664, 0.0491, 0.0543, -0.2419, 0.0106, 0.0, 0.2664, 0.0, 0.0554, -0.2464, 0.0, 0.0, 0.2664, -0.0491, 0.0543, -0.2419, -0.0106, 0.0, 0.2664, -0.0961, 0.051, -0.2284, -0.0208, 0.0, 0.2664, -0.139, 0.0458, -0.2063, -0.0303, 0.0, 0.2664, -0.1762, 0.0388, -0.1762, -0.0388, 0.0, 0.2664, -0.2063, 0.0303, -0.139, -0.0458, 0.0, 0.2664, -0.2284, 0.0208, -0.0961, -0.051, 0.0, 0.2664, -0.2419, 0.0106, -0.0491, -0.0543, 0.0, 0.2664, -0.2464, 0.0, -0.0, -0.0554] as Array<Float>;
const BLADES_SPRITE = 40;
const STEAM_SPRITE = 29;
const SHADE_SPRITE = 41;
// How many squares the shade reaches from its middle.
const SHADE_REACH = 0.28;
const SOFT_SPRITES = [40, 41, 29, 30, 31, 32, 19, 20, 21, 22, 23, 24, 25, 26, 27] as Array<Number>;
// The models of the kinds of monster, item and barrel, or -1.
const MONSTER_MODELS = [0, 1, -1] as Array<Number>;
const ITEM_MODELS = [4, 5, -1, 6] as Array<Number>;
const BARREL_MODEL = 3;
const MIRROR_MODEL = 15;
const UNLIT = 0xE0D2BE;
const EYE_SPRITE = 38;
const EYE_PIXELS = 20;

// By size, then part, then slant. A slight part has no large ones.
(:extendedCode)
function sheets() as Array<ResourceId?> {
    var all = sheets0();
    all.addAll(sheets1());
    all.addAll(sheets2());
    all.addAll(sheets3());
    all.addAll(sheets4());
    all.addAll(sheets5());
    all.addAll(sheets6());
    return all;
}

(:extendedCode)
function sheets0() as Array<ResourceId?> {
    return [
    Rez.Drawables.panel_00, Rez.Drawables.panel_01, Rez.Drawables.panel_02,
    Rez.Drawables.ribs_00, Rez.Drawables.ribs_01, Rez.Drawables.ribs_02,
    Rez.Drawables.pipes_00, Rez.Drawables.pipes_01, Rez.Drawables.pipes_02,
    Rez.Drawables.shelves_00, Rez.Drawables.shelves_01, Rez.Drawables.shelves_02,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    Rez.Drawables.crate_00, Rez.Drawables.crate_01, Rez.Drawables.crate_02,
    Rez.Drawables.door_00, Rez.Drawables.door_01, Rez.Drawables.door_02,
    Rez.Drawables.crack_00, Rez.Drawables.crack_01, Rez.Drawables.crack_02,
    Rez.Drawables.hull_00, Rez.Drawables.hull_01, Rez.Drawables.hull_02,
    Rez.Drawables.cut_00, Rez.Drawables.cut_01, Rez.Drawables.cut_02,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    Rez.Drawables.footing_00, Rez.Drawables.footing_01, Rez.Drawables.footing_02,
    Rez.Drawables.flight_00, Rez.Drawables.flight_01, Rez.Drawables.flight_02,
    null, null, null,
    null, null, null,
    Rez.Drawables.cabside_00, Rez.Drawables.cabside_01, Rez.Drawables.cabside_02,
    Rez.Drawables.cabnose_00, Rez.Drawables.cabnose_01, Rez.Drawables.cabnose_02,
    Rez.Drawables.cabback_00, Rez.Drawables.cabback_01, Rez.Drawables.cabback_02,
    Rez.Drawables.drain_00, Rez.Drawables.drain_01, Rez.Drawables.drain_02,
    Rez.Drawables.drainpipe_00, Rez.Drawables.drainpipe_01, Rez.Drawables.drainpipe_02,
    Rez.Drawables.draingate_00, Rez.Drawables.draingate_01, Rez.Drawables.draingate_02,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    Rez.Drawables.planter_00, Rez.Drawables.planter_01, Rez.Drawables.planter_02,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null
    ] as Array<ResourceId?>;
}

(:extendedCode)
function sheets1() as Array<ResourceId?> {
    return [
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    Rez.Drawables.bunk_00, Rez.Drawables.bunk_01, Rez.Drawables.bunk_02,
    Rez.Drawables.locker_00, Rez.Drawables.locker_01, Rez.Drawables.locker_02,
    Rez.Drawables.table_00, Rez.Drawables.table_01, Rez.Drawables.table_02,
    Rez.Drawables.deck_00, Rez.Drawables.deck_01, Rez.Drawables.deck_02,
    null, null, null,
    null, null, null,
    Rez.Drawables.deckrib_00, Rez.Drawables.deckrib_01, Rez.Drawables.deckrib_02,
    null, null, null,
    null, null, null,
    null, null, null,
    Rez.Drawables.glassl_00, Rez.Drawables.glassl_01, Rez.Drawables.glassl_02,
    null, null, null,
    Rez.Drawables.glassr_00, Rez.Drawables.glassr_01, Rez.Drawables.glassr_02,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null,
    null, null, null
    ] as Array<ResourceId?>;
}

(:extendedCode)
function sheets2() as Array<ResourceId?> {
    return [
    null, null, null,
    null, null, null,
    Rez.Drawables.panel_10, Rez.Drawables.panel_11, Rez.Drawables.panel_12,
    Rez.Drawables.ribs_10, Rez.Drawables.ribs_11, Rez.Drawables.ribs_12,
    Rez.Drawables.pipes_10, Rez.Drawables.pipes_11, Rez.Drawables.pipes_12,
    Rez.Drawables.shelves_10, Rez.Drawables.shelves_11, Rez.Drawables.shelves_12,
    Rez.Drawables.arrow_10, Rez.Drawables.arrow_11, Rez.Drawables.arrow_12,
    Rez.Drawables.way_10, Rez.Drawables.way_11, Rez.Drawables.way_12,
    Rez.Drawables.space_10, Rez.Drawables.space_11, Rez.Drawables.space_12,
    Rez.Drawables.mended_10, Rez.Drawables.mended_11, Rez.Drawables.mended_12,
    Rez.Drawables.crate_10, Rez.Drawables.crate_11, Rez.Drawables.crate_12,
    Rez.Drawables.door_10, Rez.Drawables.door_11, Rez.Drawables.door_12,
    Rez.Drawables.crack_10, Rez.Drawables.crack_11, Rez.Drawables.crack_12,
    Rez.Drawables.hull_10, Rez.Drawables.hull_11, Rez.Drawables.hull_12,
    Rez.Drawables.cut_10, Rez.Drawables.cut_11, Rez.Drawables.cut_12,
    Rez.Drawables.fuse1_10, Rez.Drawables.fuse1_11, Rez.Drawables.fuse1_12,
    Rez.Drawables.fuse0_10, Rez.Drawables.fuse0_11, Rez.Drawables.fuse0_12,
    Rez.Drawables.screen_10, Rez.Drawables.screen_11, Rez.Drawables.screen_12,
    Rez.Drawables.air1_10, Rez.Drawables.air1_11, Rez.Drawables.air1_12,
    Rez.Drawables.air0_10, Rez.Drawables.air0_11, Rez.Drawables.air0_12,
    Rez.Drawables.valve1_10, Rez.Drawables.valve1_11, Rez.Drawables.valve1_12,
    Rez.Drawables.valve0_10, Rez.Drawables.valve0_11, Rez.Drawables.valve0_12,
    Rez.Drawables.button1_10, Rez.Drawables.button1_11, Rez.Drawables.button1_12,
    Rez.Drawables.button0_10, Rez.Drawables.button0_11, Rez.Drawables.button0_12,
    Rez.Drawables.lever1_10, Rez.Drawables.lever1_11, Rez.Drawables.lever1_12,
    Rez.Drawables.lever0_10, Rez.Drawables.lever0_11, Rez.Drawables.lever0_12,
    Rez.Drawables.upper_10, Rez.Drawables.upper_11, Rez.Drawables.upper_12,
    Rez.Drawables.footing_10, Rez.Drawables.footing_11, Rez.Drawables.footing_12,
    Rez.Drawables.flight_10, Rez.Drawables.flight_11, Rez.Drawables.flight_12,
    null, null, null,
    Rez.Drawables.panels_10, Rez.Drawables.panels_11, Rez.Drawables.panels_12,
    Rez.Drawables.cabside_10, Rez.Drawables.cabside_11, Rez.Drawables.cabside_12,
    Rez.Drawables.cabnose_10, Rez.Drawables.cabnose_11, Rez.Drawables.cabnose_12,
    Rez.Drawables.cabback_10, Rez.Drawables.cabback_11, Rez.Drawables.cabback_12,
    Rez.Drawables.drain_10, Rez.Drawables.drain_11, Rez.Drawables.drain_12,
    Rez.Drawables.drainpipe_10, Rez.Drawables.drainpipe_11, Rez.Drawables.drainpipe_12,
    Rez.Drawables.draingate_10, Rez.Drawables.draingate_11, Rez.Drawables.draingate_12,
    Rez.Drawables.drains_10, Rez.Drawables.drains_11, Rez.Drawables.drains_12,
    Rez.Drawables.drainpatch_10, Rez.Drawables.drainpatch_11, Rez.Drawables.drainpatch_12,
    Rez.Drawables.drainway_10, Rez.Drawables.drainway_11, Rez.Drawables.drainway_12,
    Rez.Drawables.wheel1_10, Rez.Drawables.wheel1_11, Rez.Drawables.wheel1_12,
    Rez.Drawables.wheel0_10, Rez.Drawables.wheel0_11, Rez.Drawables.wheel0_12,
    Rez.Drawables.loft_10, Rez.Drawables.loft_11, Rez.Drawables.loft_12,
    Rez.Drawables.lofts_10, Rez.Drawables.lofts_11, Rez.Drawables.lofts_12,
    Rez.Drawables.loftribs_10, Rez.Drawables.loftribs_11, Rez.Drawables.loftribs_12,
    Rez.Drawables.loftwin_10, Rez.Drawables.loftwin_11, Rez.Drawables.loftwin_12,
    Rez.Drawables.racks_10, Rez.Drawables.racks_11, Rez.Drawables.racks_12,
    Rez.Drawables.hallwalls_10, Rez.Drawables.hallwalls_11, Rez.Drawables.hallwalls_12,
    Rez.Drawables.hallracks_10, Rez.Drawables.hallracks_11, Rez.Drawables.hallracks_12,
    Rez.Drawables.green_10, Rez.Drawables.green_11, Rez.Drawables.green_12,
    Rez.Drawables.greens_10, Rez.Drawables.greens_11, Rez.Drawables.greens_12,
    Rez.Drawables.mural_10, Rez.Drawables.mural_11, Rez.Drawables.mural_12,
    Rez.Drawables.murals_10, Rez.Drawables.murals_11, Rez.Drawables.murals_12,
    Rez.Drawables.hallgreen_10, Rez.Drawables.hallgreen_11, Rez.Drawables.hallgreen_12,
    Rez.Drawables.planter_10, Rez.Drawables.planter_11, Rez.Drawables.planter_12,
    Rez.Drawables.vines1_10, Rez.Drawables.vines1_11, Rez.Drawables.vines1_12,
    Rez.Drawables.vines0_10, Rez.Drawables.vines0_11, Rez.Drawables.vines0_12,
    Rez.Drawables.sunlamp_10, Rez.Drawables.sunlamp_11, Rez.Drawables.sunlamp_12,
    Rez.Drawables.wild_10, Rez.Drawables.wild_11, Rez.Drawables.wild_12,
    Rez.Drawables.wilds_10, Rez.Drawables.wilds_11, Rez.Drawables.wilds_12
    ] as Array<ResourceId?>;
}

(:extendedCode)
function sheets3() as Array<ResourceId?> {
    return [
    Rez.Drawables.gloom_10, Rez.Drawables.gloom_11, Rez.Drawables.gloom_12,
    Rez.Drawables.glooms_10, Rez.Drawables.glooms_11, Rez.Drawables.glooms_12,
    Rez.Drawables.hallwild_10, Rez.Drawables.hallwild_11, Rez.Drawables.hallwild_12,
    Rez.Drawables.wildbed_10, Rez.Drawables.wildbed_11, Rez.Drawables.wildbed_12,
    Rez.Drawables.ivylamp_10, Rez.Drawables.ivylamp_11, Rez.Drawables.ivylamp_12,
    Rez.Drawables.watcha_10, Rez.Drawables.watcha_11, Rez.Drawables.watcha_12,
    Rez.Drawables.watchb_10, Rez.Drawables.watchb_11, Rez.Drawables.watchb_12,
    Rez.Drawables.live1_10, Rez.Drawables.live1_11, Rez.Drawables.live1_12,
    Rez.Drawables.live0_10, Rez.Drawables.live0_11, Rez.Drawables.live0_12,
    Rez.Drawables.watchup_10, Rez.Drawables.watchup_11, Rez.Drawables.watchup_12,
    Rez.Drawables.watchclue_10, Rez.Drawables.watchclue_11, Rez.Drawables.watchclue_12,
    Rez.Drawables.bunk_10, Rez.Drawables.bunk_11, Rez.Drawables.bunk_12,
    Rez.Drawables.locker_10, Rez.Drawables.locker_11, Rez.Drawables.locker_12,
    Rez.Drawables.table_10, Rez.Drawables.table_11, Rez.Drawables.table_12,
    Rez.Drawables.deck_10, Rez.Drawables.deck_11, Rez.Drawables.deck_12,
    Rez.Drawables.deckup_10, Rez.Drawables.deckup_11, Rez.Drawables.deckup_12,
    Rez.Drawables.halldeck_10, Rez.Drawables.halldeck_11, Rez.Drawables.halldeck_12,
    Rez.Drawables.deckrib_10, Rez.Drawables.deckrib_11, Rez.Drawables.deckrib_12,
    Rez.Drawables.deckribup_10, Rez.Drawables.deckribup_11, Rez.Drawables.deckribup_12,
    Rez.Drawables.deckpipe_10, Rez.Drawables.deckpipe_11, Rez.Drawables.deckpipe_12,
    Rez.Drawables.deckpipeup_10, Rez.Drawables.deckpipeup_11, Rez.Drawables.deckpipeup_12,
    Rez.Drawables.glassl_10, Rez.Drawables.glassl_11, Rez.Drawables.glassl_12,
    Rez.Drawables.glasslup_10, Rez.Drawables.glasslup_11, Rez.Drawables.glasslup_12,
    Rez.Drawables.glassr_10, Rez.Drawables.glassr_11, Rez.Drawables.glassr_12,
    Rez.Drawables.glassrup_10, Rez.Drawables.glassrup_11, Rez.Drawables.glassrup_12,
    Rez.Drawables.deckswitch1_10, Rez.Drawables.deckswitch1_11, Rez.Drawables.deckswitch1_12,
    Rez.Drawables.deckswitch0_10, Rez.Drawables.deckswitch0_11, Rez.Drawables.deckswitch0_12,
    Rez.Drawables.coolpipe_10, Rez.Drawables.coolpipe_11, Rez.Drawables.coolpipe_12,
    Rez.Drawables.leak_10, Rez.Drawables.leak_11, Rez.Drawables.leak_12,
    Rez.Drawables.leakfull_10, Rez.Drawables.leakfull_11, Rez.Drawables.leakfull_12,
    Rez.Drawables.leakcold_10, Rez.Drawables.leakcold_11, Rez.Drawables.leakcold_12,
    Rez.Drawables.core0_10, Rez.Drawables.core0_11, Rez.Drawables.core0_12,
    Rez.Drawables.core0up_10, Rez.Drawables.core0up_11, Rez.Drawables.core0up_12,
    Rez.Drawables.core1_10, Rez.Drawables.core1_11, Rez.Drawables.core1_12,
    Rez.Drawables.core1up_10, Rez.Drawables.core1up_11, Rez.Drawables.core1up_12,
    Rez.Drawables.corelever0_10, Rez.Drawables.corelever0_11, Rez.Drawables.corelever0_12,
    Rez.Drawables.corelever1_10, Rez.Drawables.corelever1_11, Rez.Drawables.corelever1_12,
    Rez.Drawables.skin_10, Rez.Drawables.skin_11, Rez.Drawables.skin_12,
    Rez.Drawables.skinup_10, Rez.Drawables.skinup_11, Rez.Drawables.skinup_12,
    Rez.Drawables.torn_10, Rez.Drawables.torn_11, Rez.Drawables.torn_12,
    Rez.Drawables.tornup_10, Rez.Drawables.tornup_11, Rez.Drawables.tornup_12,
    Rez.Drawables.crank1_10, Rez.Drawables.crank1_11, Rez.Drawables.crank1_12,
    Rez.Drawables.crank0_10, Rez.Drawables.crank0_11, Rez.Drawables.crank0_12,
    Rez.Drawables.mastup_10, Rez.Drawables.mastup_11, Rez.Drawables.mastup_12,
    Rez.Drawables.cold_10, Rez.Drawables.cold_11, Rez.Drawables.cold_12,
    Rez.Drawables.coldup_10, Rez.Drawables.coldup_11, Rez.Drawables.coldup_12,
    Rez.Drawables.hallcold_10, Rez.Drawables.hallcold_11, Rez.Drawables.hallcold_12,
    Rez.Drawables.hallcapsule_10, Rez.Drawables.hallcapsule_11, Rez.Drawables.hallcapsule_12,
    Rez.Drawables.coldrib_10, Rez.Drawables.coldrib_11, Rez.Drawables.coldrib_12,
    Rez.Drawables.coldribup_10, Rez.Drawables.coldribup_11, Rez.Drawables.coldribup_12,
    Rez.Drawables.capsule_10, Rez.Drawables.capsule_11, Rez.Drawables.capsule_12,
    Rez.Drawables.capsuleup_10, Rez.Drawables.capsuleup_11, Rez.Drawables.capsuleup_12,
    Rez.Drawables.frozen1_10, Rez.Drawables.frozen1_11, Rez.Drawables.frozen1_12,
    Rez.Drawables.frozen0_10, Rez.Drawables.frozen0_11, Rez.Drawables.frozen0_12,
    Rez.Drawables.own_10, Rez.Drawables.own_11, Rez.Drawables.own_12,
    Rez.Drawables.ownup_10, Rez.Drawables.ownup_11, Rez.Drawables.ownup_12,
    Rez.Drawables.told1_10, Rez.Drawables.told1_11, Rez.Drawables.told1_12,
    Rez.Drawables.told0_10, Rez.Drawables.told0_11, Rez.Drawables.told0_12,
    Rez.Drawables.told1up_10, Rez.Drawables.told1up_11, Rez.Drawables.told1up_12,
    Rez.Drawables.told0up_10, Rez.Drawables.told0up_11, Rez.Drawables.told0up_12
    ] as Array<ResourceId?>;
}

(:extendedCode)
function sheets4() as Array<ResourceId?> {
    return [
    Rez.Drawables.chasm_10, Rez.Drawables.chasm_11, Rez.Drawables.chasm_12,
    Rez.Drawables.decks_10, Rez.Drawables.decks_11, Rez.Drawables.decks_12,
    Rez.Drawables.deckups_10, Rez.Drawables.deckups_11, Rez.Drawables.deckups_12,
    Rez.Drawables.hallcool_10, Rez.Drawables.hallcool_11, Rez.Drawables.hallcool_12,
    Rez.Drawables.panel_20, Rez.Drawables.panel_21, Rez.Drawables.panel_22,
    Rez.Drawables.ribs_20, Rez.Drawables.ribs_21, Rez.Drawables.ribs_22,
    Rez.Drawables.pipes_20, Rez.Drawables.pipes_21, Rez.Drawables.pipes_22,
    Rez.Drawables.shelves_20, Rez.Drawables.shelves_21, Rez.Drawables.shelves_22,
    Rez.Drawables.arrow_20, Rez.Drawables.arrow_21, Rez.Drawables.arrow_22,
    Rez.Drawables.way_20, Rez.Drawables.way_21, Rez.Drawables.way_22,
    Rez.Drawables.space_20, Rez.Drawables.space_21, Rez.Drawables.space_22,
    Rez.Drawables.mended_20, Rez.Drawables.mended_21, Rez.Drawables.mended_22,
    Rez.Drawables.crate_20, Rez.Drawables.crate_21, Rez.Drawables.crate_22,
    Rez.Drawables.door_20, Rez.Drawables.door_21, Rez.Drawables.door_22,
    Rez.Drawables.crack_20, Rez.Drawables.crack_21, Rez.Drawables.crack_22,
    Rez.Drawables.hull_20, Rez.Drawables.hull_21, Rez.Drawables.hull_22,
    Rez.Drawables.cut_20, Rez.Drawables.cut_21, Rez.Drawables.cut_22,
    Rez.Drawables.fuse1_20, Rez.Drawables.fuse1_21, Rez.Drawables.fuse1_22,
    Rez.Drawables.fuse0_20, Rez.Drawables.fuse0_21, Rez.Drawables.fuse0_22,
    Rez.Drawables.screen_20, Rez.Drawables.screen_21, Rez.Drawables.screen_22,
    Rez.Drawables.air1_20, Rez.Drawables.air1_21, Rez.Drawables.air1_22,
    Rez.Drawables.air0_20, Rez.Drawables.air0_21, Rez.Drawables.air0_22,
    Rez.Drawables.valve1_20, Rez.Drawables.valve1_21, Rez.Drawables.valve1_22,
    Rez.Drawables.valve0_20, Rez.Drawables.valve0_21, Rez.Drawables.valve0_22,
    Rez.Drawables.button1_20, Rez.Drawables.button1_21, Rez.Drawables.button1_22,
    Rez.Drawables.button0_20, Rez.Drawables.button0_21, Rez.Drawables.button0_22,
    Rez.Drawables.lever1_20, Rez.Drawables.lever1_21, Rez.Drawables.lever1_22,
    Rez.Drawables.lever0_20, Rez.Drawables.lever0_21, Rez.Drawables.lever0_22,
    Rez.Drawables.upper_20, Rez.Drawables.upper_21, Rez.Drawables.upper_22,
    Rez.Drawables.footing_20, Rez.Drawables.footing_21, Rez.Drawables.footing_22,
    Rez.Drawables.flight_20, Rez.Drawables.flight_21, Rez.Drawables.flight_22,
    null, null, null,
    Rez.Drawables.panels_20, Rez.Drawables.panels_21, Rez.Drawables.panels_22,
    Rez.Drawables.cabside_20, Rez.Drawables.cabside_21, Rez.Drawables.cabside_22,
    Rez.Drawables.cabnose_20, Rez.Drawables.cabnose_21, Rez.Drawables.cabnose_22,
    Rez.Drawables.cabback_20, Rez.Drawables.cabback_21, Rez.Drawables.cabback_22,
    Rez.Drawables.drain_20, Rez.Drawables.drain_21, Rez.Drawables.drain_22,
    Rez.Drawables.drainpipe_20, Rez.Drawables.drainpipe_21, Rez.Drawables.drainpipe_22,
    Rez.Drawables.draingate_20, Rez.Drawables.draingate_21, Rez.Drawables.draingate_22,
    Rez.Drawables.drains_20, Rez.Drawables.drains_21, Rez.Drawables.drains_22,
    Rez.Drawables.drainpatch_20, Rez.Drawables.drainpatch_21, Rez.Drawables.drainpatch_22,
    Rez.Drawables.drainway_20, Rez.Drawables.drainway_21, Rez.Drawables.drainway_22,
    Rez.Drawables.wheel1_20, Rez.Drawables.wheel1_21, Rez.Drawables.wheel1_22,
    Rez.Drawables.wheel0_20, Rez.Drawables.wheel0_21, Rez.Drawables.wheel0_22,
    Rez.Drawables.loft_20, Rez.Drawables.loft_21, Rez.Drawables.loft_22,
    Rez.Drawables.lofts_20, Rez.Drawables.lofts_21, Rez.Drawables.lofts_22,
    Rez.Drawables.loftribs_20, Rez.Drawables.loftribs_21, Rez.Drawables.loftribs_22,
    Rez.Drawables.loftwin_20, Rez.Drawables.loftwin_21, Rez.Drawables.loftwin_22,
    Rez.Drawables.racks_20, Rez.Drawables.racks_21, Rez.Drawables.racks_22,
    Rez.Drawables.hallwalls_20, Rez.Drawables.hallwalls_21, Rez.Drawables.hallwalls_22,
    Rez.Drawables.hallracks_20, Rez.Drawables.hallracks_21, Rez.Drawables.hallracks_22,
    Rez.Drawables.green_20, Rez.Drawables.green_21, Rez.Drawables.green_22,
    Rez.Drawables.greens_20, Rez.Drawables.greens_21, Rez.Drawables.greens_22,
    Rez.Drawables.mural_20, Rez.Drawables.mural_21, Rez.Drawables.mural_22,
    Rez.Drawables.murals_20, Rez.Drawables.murals_21, Rez.Drawables.murals_22,
    Rez.Drawables.hallgreen_20, Rez.Drawables.hallgreen_21, Rez.Drawables.hallgreen_22,
    Rez.Drawables.planter_20, Rez.Drawables.planter_21, Rez.Drawables.planter_22,
    Rez.Drawables.vines1_20, Rez.Drawables.vines1_21, Rez.Drawables.vines1_22,
    Rez.Drawables.vines0_20, Rez.Drawables.vines0_21, Rez.Drawables.vines0_22,
    Rez.Drawables.sunlamp_20, Rez.Drawables.sunlamp_21, Rez.Drawables.sunlamp_22
    ] as Array<ResourceId?>;
}

(:extendedCode)
function sheets5() as Array<ResourceId?> {
    return [
    Rez.Drawables.wild_20, Rez.Drawables.wild_21, Rez.Drawables.wild_22,
    Rez.Drawables.wilds_20, Rez.Drawables.wilds_21, Rez.Drawables.wilds_22,
    Rez.Drawables.gloom_20, Rez.Drawables.gloom_21, Rez.Drawables.gloom_22,
    Rez.Drawables.glooms_20, Rez.Drawables.glooms_21, Rez.Drawables.glooms_22,
    Rez.Drawables.hallwild_20, Rez.Drawables.hallwild_21, Rez.Drawables.hallwild_22,
    Rez.Drawables.wildbed_20, Rez.Drawables.wildbed_21, Rez.Drawables.wildbed_22,
    Rez.Drawables.ivylamp_20, Rez.Drawables.ivylamp_21, Rez.Drawables.ivylamp_22,
    Rez.Drawables.watcha_20, Rez.Drawables.watcha_21, Rez.Drawables.watcha_22,
    Rez.Drawables.watchb_20, Rez.Drawables.watchb_21, Rez.Drawables.watchb_22,
    Rez.Drawables.live1_20, Rez.Drawables.live1_21, Rez.Drawables.live1_22,
    Rez.Drawables.live0_20, Rez.Drawables.live0_21, Rez.Drawables.live0_22,
    Rez.Drawables.watchup_20, Rez.Drawables.watchup_21, Rez.Drawables.watchup_22,
    Rez.Drawables.watchclue_20, Rez.Drawables.watchclue_21, Rez.Drawables.watchclue_22,
    Rez.Drawables.bunk_20, Rez.Drawables.bunk_21, Rez.Drawables.bunk_22,
    Rez.Drawables.locker_20, Rez.Drawables.locker_21, Rez.Drawables.locker_22,
    Rez.Drawables.table_20, Rez.Drawables.table_21, Rez.Drawables.table_22,
    Rez.Drawables.deck_20, Rez.Drawables.deck_21, Rez.Drawables.deck_22,
    Rez.Drawables.deckup_20, Rez.Drawables.deckup_21, Rez.Drawables.deckup_22,
    Rez.Drawables.halldeck_20, Rez.Drawables.halldeck_21, Rez.Drawables.halldeck_22,
    Rez.Drawables.deckrib_20, Rez.Drawables.deckrib_21, Rez.Drawables.deckrib_22,
    Rez.Drawables.deckribup_20, Rez.Drawables.deckribup_21, Rez.Drawables.deckribup_22,
    Rez.Drawables.deckpipe_20, Rez.Drawables.deckpipe_21, Rez.Drawables.deckpipe_22,
    Rez.Drawables.deckpipeup_20, Rez.Drawables.deckpipeup_21, Rez.Drawables.deckpipeup_22,
    Rez.Drawables.glassl_20, Rez.Drawables.glassl_21, Rez.Drawables.glassl_22,
    Rez.Drawables.glasslup_20, Rez.Drawables.glasslup_21, Rez.Drawables.glasslup_22,
    Rez.Drawables.glassr_20, Rez.Drawables.glassr_21, Rez.Drawables.glassr_22,
    Rez.Drawables.glassrup_20, Rez.Drawables.glassrup_21, Rez.Drawables.glassrup_22,
    Rez.Drawables.deckswitch1_20, Rez.Drawables.deckswitch1_21, Rez.Drawables.deckswitch1_22,
    Rez.Drawables.deckswitch0_20, Rez.Drawables.deckswitch0_21, Rez.Drawables.deckswitch0_22,
    Rez.Drawables.coolpipe_20, Rez.Drawables.coolpipe_21, Rez.Drawables.coolpipe_22,
    Rez.Drawables.leak_20, Rez.Drawables.leak_21, Rez.Drawables.leak_22,
    Rez.Drawables.leakfull_20, Rez.Drawables.leakfull_21, Rez.Drawables.leakfull_22,
    Rez.Drawables.leakcold_20, Rez.Drawables.leakcold_21, Rez.Drawables.leakcold_22,
    Rez.Drawables.core0_20, Rez.Drawables.core0_21, Rez.Drawables.core0_22,
    Rez.Drawables.core0up_20, Rez.Drawables.core0up_21, Rez.Drawables.core0up_22,
    Rez.Drawables.core1_20, Rez.Drawables.core1_21, Rez.Drawables.core1_22,
    Rez.Drawables.core1up_20, Rez.Drawables.core1up_21, Rez.Drawables.core1up_22,
    Rez.Drawables.corelever0_20, Rez.Drawables.corelever0_21, Rez.Drawables.corelever0_22,
    Rez.Drawables.corelever1_20, Rez.Drawables.corelever1_21, Rez.Drawables.corelever1_22,
    Rez.Drawables.skin_20, Rez.Drawables.skin_21, Rez.Drawables.skin_22,
    Rez.Drawables.skinup_20, Rez.Drawables.skinup_21, Rez.Drawables.skinup_22,
    Rez.Drawables.torn_20, Rez.Drawables.torn_21, Rez.Drawables.torn_22,
    Rez.Drawables.tornup_20, Rez.Drawables.tornup_21, Rez.Drawables.tornup_22,
    Rez.Drawables.crank1_20, Rez.Drawables.crank1_21, Rez.Drawables.crank1_22,
    Rez.Drawables.crank0_20, Rez.Drawables.crank0_21, Rez.Drawables.crank0_22,
    Rez.Drawables.mastup_20, Rez.Drawables.mastup_21, Rez.Drawables.mastup_22,
    Rez.Drawables.cold_20, Rez.Drawables.cold_21, Rez.Drawables.cold_22,
    Rez.Drawables.coldup_20, Rez.Drawables.coldup_21, Rez.Drawables.coldup_22,
    Rez.Drawables.hallcold_20, Rez.Drawables.hallcold_21, Rez.Drawables.hallcold_22,
    Rez.Drawables.hallcapsule_20, Rez.Drawables.hallcapsule_21, Rez.Drawables.hallcapsule_22,
    Rez.Drawables.coldrib_20, Rez.Drawables.coldrib_21, Rez.Drawables.coldrib_22,
    Rez.Drawables.coldribup_20, Rez.Drawables.coldribup_21, Rez.Drawables.coldribup_22,
    Rez.Drawables.capsule_20, Rez.Drawables.capsule_21, Rez.Drawables.capsule_22,
    Rez.Drawables.capsuleup_20, Rez.Drawables.capsuleup_21, Rez.Drawables.capsuleup_22,
    Rez.Drawables.frozen1_20, Rez.Drawables.frozen1_21, Rez.Drawables.frozen1_22,
    Rez.Drawables.frozen0_20, Rez.Drawables.frozen0_21, Rez.Drawables.frozen0_22,
    Rez.Drawables.own_20, Rez.Drawables.own_21, Rez.Drawables.own_22,
    Rez.Drawables.ownup_20, Rez.Drawables.ownup_21, Rez.Drawables.ownup_22,
    Rez.Drawables.told1_20, Rez.Drawables.told1_21, Rez.Drawables.told1_22,
    Rez.Drawables.told0_20, Rez.Drawables.told0_21, Rez.Drawables.told0_22
    ] as Array<ResourceId?>;
}

(:extendedCode)
function sheets6() as Array<ResourceId?> {
    return [
    Rez.Drawables.told1up_20, Rez.Drawables.told1up_21, Rez.Drawables.told1up_22,
    Rez.Drawables.told0up_20, Rez.Drawables.told0up_21, Rez.Drawables.told0up_22,
    Rez.Drawables.chasm_20, Rez.Drawables.chasm_21, Rez.Drawables.chasm_22,
    Rez.Drawables.decks_20, Rez.Drawables.decks_21, Rez.Drawables.decks_22,
    Rez.Drawables.deckups_20, Rez.Drawables.deckups_21, Rez.Drawables.deckups_22,
    Rez.Drawables.hallcool_20, Rez.Drawables.hallcool_21, Rez.Drawables.hallcool_22
    ] as Array<ResourceId?>;
}

// For each part, what light from the left catches at every other slant, above the same for the right.
(:extendedCode)
function litSheets() as Array<ResourceId?> {
    return [Rez.Drawables.panel_lit, Rez.Drawables.ribs_lit, Rez.Drawables.pipes_lit, Rez.Drawables.shelves_lit, null, null, null, null, Rez.Drawables.crate_lit, Rez.Drawables.door_lit, Rez.Drawables.crack_lit, Rez.Drawables.hull_lit, Rez.Drawables.cut_lit, null, null, null, null, null, null, null, null, null, null, null, null, Rez.Drawables.footing_lit, Rez.Drawables.flight_lit, null, null, Rez.Drawables.cabside_lit, Rez.Drawables.cabnose_lit, Rez.Drawables.cabback_lit, Rez.Drawables.drain_lit, Rez.Drawables.drainpipe_lit, Rez.Drawables.draingate_lit, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, Rez.Drawables.planter_lit, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, Rez.Drawables.bunk_lit, Rez.Drawables.locker_lit, Rez.Drawables.table_lit, Rez.Drawables.deck_lit, null, null, Rez.Drawables.deckrib_lit, null, null, null, Rez.Drawables.glassl_lit, null, Rez.Drawables.glassr_lit, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null] as Array<ResourceId?>;
}

(:extendedCode)
function sprites() as Array<ResourceId> {
    return [Rez.Drawables.drone0, Rez.Drawables.drone1, Rez.Drawables.brute0, Rez.Drawables.brute1, Rez.Drawables.brute2, Rez.Drawables.warden0, Rez.Drawables.warden1, Rez.Drawables.health, Rez.Drawables.ammo, Rez.Drawables.key, Rez.Drawables.barrel, Rez.Drawables.gun, Rez.Drawables.rockets, Rez.Drawables.launcher0, Rez.Drawables.launcher1, Rez.Drawables.rocket0, Rez.Drawables.rocket1, Rez.Drawables.turned0, Rez.Drawables.turned1, Rez.Drawables.boom0, Rez.Drawables.boom1, Rez.Drawables.boom2, Rez.Drawables.boom3, Rez.Drawables.boom4, Rez.Drawables.boom5, Rez.Drawables.boom6, Rez.Drawables.boom7, Rez.Drawables.boom8, Rez.Drawables.puff, Rez.Drawables.steam0, Rez.Drawables.steam1, Rez.Drawables.steam2, Rez.Drawables.steam3, Rez.Drawables.grip0, Rez.Drawables.grip1, Rez.Drawables.hand, Rez.Drawables.spark0, Rez.Drawables.spark1, Rez.Drawables.eye0, Rez.Drawables.eye1, Rez.Drawables.blades, Rez.Drawables.shade, Rez.Drawables.brazier0, Rez.Drawables.brazier1, Rez.Drawables.brazier2, Rez.Drawables.lamp] as Array<ResourceId>;
}

(:extendedCode)
function modelSheets() as Array<ResourceId> {
    return [Rez.Drawables.model_flyer, Rez.Drawables.model_heavy, Rez.Drawables.model_heavysmall, Rez.Drawables.model_canister, Rez.Drawables.model_medkit, Rez.Drawables.model_cells, Rez.Drawables.model_charges, Rez.Drawables.model_cup, Rez.Drawables.model_gunlying, Rez.Drawables.model_bush, Rez.Drawables.model_tree, Rez.Drawables.model_helmet, Rez.Drawables.model_chair, Rez.Drawables.model_chairdown, Rez.Drawables.model_you, Rez.Drawables.model_silver, Rez.Drawables.model_greathead, Rez.Drawables.model_greatneck, Rez.Drawables.model_shin, Rez.Drawables.model_thigh, Rez.Drawables.model_foot, Rez.Drawables.model_arm, Rez.Drawables.model_hull] as Array<ResourceId>;
}

// Each level's floor and ceiling, then its raised floor and the ceiling over that.
(:extendedCode)
function grounds() as Array<Array<ResourceId> > {
    return [[Rez.Drawables.floorStores, Rez.Drawables.ceilingStores, Rez.Drawables.raisedStores, Rez.Drawables.roofStores], [Rez.Drawables.floorGarden, Rez.Drawables.ceilingGarden, Rez.Drawables.roofGarden, Rez.Drawables.floorthenGarden, Rez.Drawables.ceilingthenGarden, Rez.Drawables.roofthenGarden], [Rez.Drawables.floorDrain, Rez.Drawables.ceilingDrain], [Rez.Drawables.floorWaterworks, Rez.Drawables.ceilingWaterworks, Rez.Drawables.raisedWaterworks, Rez.Drawables.roofWaterworks], [Rez.Drawables.floorTram, Rez.Drawables.ceilingTram, Rez.Drawables.roofTram], [Rez.Drawables.floorLoop, Rez.Drawables.ceilingLoop, Rez.Drawables.roofLoop], [Rez.Drawables.floorStardeck, Rez.Drawables.ceilingStardeck, Rez.Drawables.roofStardeck], [Rez.Drawables.floorBreach, Rez.Drawables.ceilingBreach, Rez.Drawables.roofBreach], [Rez.Drawables.floorOutside, Rez.Drawables.ceilingOutside], [Rez.Drawables.floorCold, Rez.Drawables.ceilingCold, Rez.Drawables.roofCold], [Rez.Drawables.floorCoolant, Rez.Drawables.ceilingCoolant, Rez.Drawables.roofCoolant], [Rez.Drawables.floorReactor, Rez.Drawables.ceilingReactor, Rez.Drawables.roofReactor], [Rez.Drawables.floorWorkshop, Rez.Drawables.ceilingWorkshop], [Rez.Drawables.floorTrial, Rez.Drawables.ceilingTrial]] as Array<Array<ResourceId> >;
}

(:extendedCode)
function levelNames() as Array<String> {
    return ["1 Blackout Stores", "2 Garden", "3 The Drain", "4 Waterworks", "5 The Tram", "6 The Loop", "7 Star Deck", "8 The Breach", "9 Outside", "10 Cold Store", "11 Coolant", "12 Reactor", "Wren's Workshop", "Trial Room"] as Array<String>;
}

(:extendedCode)
function levels() as Array<ResourceId> {
    return [Rez.JsonData.LevelStores, Rez.JsonData.LevelGarden, Rez.JsonData.LevelDrain, Rez.JsonData.LevelWaterworks, Rez.JsonData.LevelTram, Rez.JsonData.LevelLoop, Rez.JsonData.LevelStardeck, Rez.JsonData.LevelBreach, Rez.JsonData.LevelOutside, Rez.JsonData.LevelCold, Rez.JsonData.LevelCoolant, Rez.JsonData.LevelReactor, Rez.JsonData.LevelWorkshop, Rez.JsonData.LevelTrial] as Array<ResourceId>;
}

// For each of MODELS its pictures, pose by pose and then its lamp's: where each is in the sheet, how wide and tall it is, and where in the sheet the thing's own middle is.
(:extendedCode)
function modelCells() as Array<ResourceId> {
    return [Rez.JsonData.Cells0, Rez.JsonData.Cells1, Rez.JsonData.Cells2, Rez.JsonData.Cells3, Rez.JsonData.Cells4, Rez.JsonData.Cells5, Rez.JsonData.Cells6, Rez.JsonData.Cells7, Rez.JsonData.Cells8, Rez.JsonData.Cells9, Rez.JsonData.Cells10, Rez.JsonData.Cells11, Rez.JsonData.Cells12, Rez.JsonData.Cells13, Rez.JsonData.Cells14, Rez.JsonData.Cells15, Rez.JsonData.Cells16, Rez.JsonData.Cells17, Rez.JsonData.Cells18, Rez.JsonData.Cells19, Rez.JsonData.Cells20, Rez.JsonData.Cells21, Rez.JsonData.Cells22] as Array<ResourceId>;
}

// Each level's books in pieces, as loading one takes twice its size.
(:extendedCode)
function shelves() as Array<Array<ResourceId> > {
    return [[Rez.JsonData.BooksStores0, Rez.JsonData.BooksStores1, Rez.JsonData.BooksStores2], [Rez.JsonData.BooksGarden0, Rez.JsonData.BooksGarden1, Rez.JsonData.BooksGarden2], [Rez.JsonData.BooksDrain0, Rez.JsonData.BooksDrain1, Rez.JsonData.BooksDrain2], [Rez.JsonData.BooksWaterworks0, Rez.JsonData.BooksWaterworks1, Rez.JsonData.BooksWaterworks2], [Rez.JsonData.BooksTram0, Rez.JsonData.BooksTram1, Rez.JsonData.BooksTram2], [Rez.JsonData.BooksLoop0, Rez.JsonData.BooksLoop1, Rez.JsonData.BooksLoop2], [Rez.JsonData.BooksStardeck0, Rez.JsonData.BooksStardeck1, Rez.JsonData.BooksStardeck2], [Rez.JsonData.BooksBreach0, Rez.JsonData.BooksBreach1, Rez.JsonData.BooksBreach2], [Rez.JsonData.BooksOutside0, Rez.JsonData.BooksOutside1, Rez.JsonData.BooksOutside2], [Rez.JsonData.BooksCold0, Rez.JsonData.BooksCold1, Rez.JsonData.BooksCold2], [Rez.JsonData.BooksCoolant0, Rez.JsonData.BooksCoolant1, Rez.JsonData.BooksCoolant2], [Rez.JsonData.BooksReactor0, Rez.JsonData.BooksReactor1, Rez.JsonData.BooksReactor2], [Rez.JsonData.BooksWorkshop0, Rez.JsonData.BooksWorkshop1, Rez.JsonData.BooksWorkshop2], [Rez.JsonData.BooksTrial0, Rez.JsonData.BooksTrial1, Rez.JsonData.BooksTrial2]] as Array<Array<ResourceId> >;
}
