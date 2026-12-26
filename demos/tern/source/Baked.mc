// Written by art/bake.py.
import Toybox.Lang;

const EYE = 0.64;
const WALL = 1.5;
const TALLNESS = [1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 0.64, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.0, 1.0, 1.0, 1.45, 1.5, 1.36, 1.36, 1.36, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 2.0, 2.0, 2.0, 2.0, 2.0, 3.5, 3.5, 1.5, 1.5, 2.0, 2.0, 3.5, 0.64, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 2.0, 2.0, 1.5, 1.5, 0.64, 1.0] as Array<Float>;
const SHEET_WIDE = [72, 48, 24] as Array<Number>;
const MIDDLE_WIDE = 48;
const SMALL_WIDE = 24;
const SHEET_TALL = [[120, 120, 120, 120, 120, 120, 120, 120, 51, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 80, 80, 80, 116, 120, 109, 109, 109, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 51, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 120, 51, 80], [80, 80, 80, 80, 80, 80, 80, 80, 34, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 53, 53, 53, 77, 80, 73, 73, 73, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 34, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 34, 53], [40, 40, 40, 40, 40, 40, 40, 40, 17, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 27, 27, 27, 39, 40, 36, 36, 36, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 17, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 40, 17, 27]] as Array<Array<Number> >;
const LIT_WIDE = 64;
const LIT_TALL = [64, 64, 64, 64, 64, 64, 64, 64, 27, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 43, 43, 43, 62, 64, 58, 58, 58, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 27, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 27, 43] as Array<Number>;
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
// The parts that can be seen through, for depth.ts.
const OPEN_PARTS = [26, 27] as Array<Number>;
const CRACK_PART = 10;
const STEP = 0.14;
const MOST = 10;
const LEVEL_WIDE = 18;
const LEVEL_HIGH = 14;
const RAISED = 1.0;
const FLOOR_EDGES = [7.5, 5.3731, 4.4454, 3.8071, 3.3171, 2.9217, 2.593, 2.3143, 2.0746, 1.8663, 1.6837, 1.5226, 1.3797, 1.2524, 1.1385, 1.0363, 0.9444, 0.8614, 0.7864, 0.7182, 0.64] as Array<Float>;
const YARD_EDGES = [11.0, 7.7647, 5.481, 4.4702, 3.7966, 3.2866, 2.8786, 2.5418, 2.2578, 2.0147, 1.8045, 1.621, 1.4598, 1.3173, 1.1909, 1.0783, 0.9775, 0.8873, 0.8061, 0.7328, 0.6662, 0.6056, 0.5506, 0.5005, 0.47] as Array<Float>;
const CEILING_EDGES = [7.5, 4.7368, 3.7494, 3.085, 2.5884, 2.1985, 1.8832, 1.6232, 1.4058, 1.2221, 1.0656, 0.9315, 0.86] as Array<Float>;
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
const SPRITE_WIDE = [8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 64, 64, 64, 64, 96, 96, 96, 96, 96, 32, 40, 40, 40, 40, 60, 60, 40, 32, 32, 20, 20, 64, 48, 8, 8, 8, 56] as Array<Number>;
const SPRITE_TALL = [5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 9, 5, 14, 14, 73, 73, 27, 27, 96, 96, 96, 96, 96, 33, 40, 40, 40, 40, 80, 80, 79, 34, 34, 20, 20, 64, 48, 8, 8, 8, 58] as Array<Number>;

enum { SPRITE_DRONE0, SPRITE_DRONE1, SPRITE_BRUTE0, SPRITE_BRUTE1, SPRITE_BRUTE2, SPRITE_WARDEN0, SPRITE_WARDEN1, SPRITE_HEALTH, SPRITE_AMMO, SPRITE_KEY, SPRITE_BARREL, SPRITE_GUN, SPRITE_ROCKETS, SPRITE_LAUNCHER0, SPRITE_LAUNCHER1, SPRITE_ROCKET0, SPRITE_ROCKET1, SPRITE_TURNED0, SPRITE_TURNED1, SPRITE_BOOM0, SPRITE_BOOM1, SPRITE_BOOM2, SPRITE_BOOM3, SPRITE_BOOM4, SPRITE_PUFF, SPRITE_STEAM0, SPRITE_STEAM1, SPRITE_STEAM2, SPRITE_STEAM3, SPRITE_GRIP0, SPRITE_GRIP1, SPRITE_HAND, SPRITE_SPARK0, SPRITE_SPARK1, SPRITE_EYE0, SPRITE_EYE1, SPRITE_BLADES, SPRITE_SHADE, SPRITE_BRAZIER0, SPRITE_BRAZIER1, SPRITE_BRAZIER2, SPRITE_LAMP }

// Of each thing that is seen from every side: how many squares a pixel is, its directions in a radian and in each part of a turn that looks alike, its views, its first view, where the pictures of its lamp start or -1, how far its lowest point is below its middle, and its lamp if that has none: how high, how far to the front and how wide.
const MODELS = [[0.008763, 5.092958, 32.0, 17.0, 0.0, 68.0, 0.488108, 0.0, 0.0, 0.0], [0.010417, 5.092958, 32.0, 17.0, 0.0, 68.0, 1.298333, 0.0, 0.0, 0.0], [0.021277, 2.546479, 16.0, 9.0, 0.0, 36.0, 1.302766, 0.0, 0.0, 0.0], [0.011637, 2.546479, 16.0, 9.0, 0.0, -1.0, 0.423949, 0.0, 0.0, 0.0], [0.010975, 5.092958, 16.0, 9.0, 0.0, -1.0, 0.191289, 0.0, 0.0, 0.0], [0.010882, 5.092958, 16.0, 9.0, 0.0, -1.0, 0.19685, 0.0, 0.0, 0.0], [0.01123, 5.092958, 16.0, 9.0, 0.0, -1.0, 0.255493, 0.0, 0.0, 0.0], [0.003924, 2.546479, 16.0, 9.0, 0.0, -1.0, 0.095934, 0.0, 0.0, 0.0], [0.008836, 2.546479, 16.0, 9.0, 0.0, -1.0, 0.187932, 0.0, 0.0, 0.0], [0.01366, 5.092958, 1.0, 1.0, 0.0, -1.0, 0.529335, 0.0, 0.0, 0.0], [0.011593, 5.092958, 1.0, 1.0, 0.0, -1.0, 0.614882, 0.0, 0.0, 0.0], [0.006535, 5.092958, 32.0, 17.0, 12.0, -1.0, 0.630617, 0.0, 0.0, 0.0], [0.005223, 2.546479, 16.0, 9.0, 0.0, -1.0, 0.163123, 0.0, 0.0, 0.0], [0.008134, 2.546479, 16.0, 9.0, 0.0, -1.0, 0.299161, 0.0, 0.0, 0.0], [0.011285, 2.546479, 16.0, 9.0, 0.0, -1.0, 0.312813, 0.0, 0.0, 0.0], [0.013744, 2.546479, 16.0, 9.0, 0.0, -1.0, 0.393497, 0.0, 0.0, 0.0], [0.009615, 5.092958, 32.0, 17.0, 0.0, -1.0, 0.117885, 0.0, 0.0, 0.0], [0.011364, 5.092958, 32.0, 17.0, 0.0, -1.0, 0.052386, 0.0, 0.0, 0.0], [0.010417, 2.546479, 16.0, 9.0, 0.0, -1.0, 0.249479, 0.0, 0.0, 0.0], [0.010417, 0.159155, 1.0, 1.0, 0.0, -1.0, 0.024896, 0.0, 0.0, 0.0], [0.020833, 2.546479, 16.0, 9.0, 0.0, -1.0, 1.447917, 0.0, 0.0, 0.0]] as Array<Array<Float> >;
// Its pictures, pose by pose and then its lamp's: where each is in the sheet, how wide and tall it is, and where in the sheet the thing's own middle is.
const MODEL_CELLS = [[0, 0, 64, 98, 32.0, 42.3, 65, 0, 64, 98, 97.0, 42.3, 130, 0, 64, 98, 162.0, 42.3, 195, 0, 65, 97, 227.0, 42.3, 261, 0, 64, 97, 293.0, 42.3, 326, 0, 64, 96, 358.0, 42.3, 391, 0, 64, 96, 423.0, 42.3, 0, 99, 65, 95, 32.0, 141.3, 66, 99, 64, 95, 98.0, 141.3, 131, 99, 64, 94, 163.0, 141.3, 196, 99, 64, 94, 228.0, 141.3, 261, 99, 65, 93, 293.0, 141.3, 327, 99, 64, 93, 359.0, 141.3, 392, 99, 64, 92, 424.0, 141.3, 0, 195, 64, 92, 32.0, 237.3, 65, 195, 65, 92, 97.0, 237.3, 131, 195, 64, 92, 163.0, 237.3, 196, 195, 70, 88, 231.0, 239.3, 267, 195, 68, 88, 298.0, 239.3, 336, 195, 69, 87, 367.0, 238.3, 406, 195, 68, 86, 436.0, 238.3, 0, 288, 67, 85, 31.0, 331.3, 326, 0, 64, 96, 358.0, 42.3, 391, 0, 64, 96, 423.0, 42.3, 0, 99, 65, 95, 32.0, 141.3, 66, 99, 64, 95, 98.0, 141.3, 131, 99, 64, 94, 163.0, 141.3, 196, 99, 64, 94, 228.0, 141.3, 261, 99, 65, 93, 293.0, 141.3, 327, 99, 64, 93, 359.0, 141.3, 392, 99, 64, 92, 424.0, 141.3, 0, 195, 64, 92, 32.0, 237.3, 65, 195, 65, 92, 97.0, 237.3, 131, 195, 64, 92, 163.0, 237.3, 140, 374, 80, 76, 180.0, 419.3, 279, 288, 80, 77, 316.0, 333.3, 360, 288, 76, 77, 392.0, 333.3, 0, 374, 74, 77, 31.0, 419.3, 200, 288, 78, 78, 237.0, 333.3, 326, 0, 64, 96, 358.0, 42.3, 391, 0, 64, 96, 423.0, 42.3, 0, 99, 65, 95, 32.0, 141.3, 66, 99, 64, 95, 98.0, 141.3, 131, 99, 64, 94, 163.0, 141.3, 196, 99, 64, 94, 228.0, 141.3, 261, 99, 65, 93, 293.0, 141.3, 327, 99, 64, 93, 359.0, 141.3, 392, 99, 64, 92, 424.0, 141.3, 0, 195, 64, 92, 32.0, 237.3, 65, 195, 65, 92, 97.0, 237.3, 131, 195, 64, 92, 163.0, 237.3, 68, 288, 66, 80, 101.0, 330.3, 68, 288, 66, 80, 101.0, 330.3, 68, 288, 66, 80, 101.0, 330.3, 68, 288, 66, 80, 101.0, 330.3, 135, 288, 64, 79, 167.0, 330.3, 135, 288, 64, 79, 167.0, 330.3, 135, 288, 64, 79, 167.0, 330.3, 135, 288, 64, 79, 167.0, 330.3, 75, 374, 64, 77, 107.0, 416.3, 75, 374, 64, 77, 107.0, 416.3, 75, 374, 64, 77, 107.0, 416.3, 75, 374, 64, 77, 107.0, 416.3, 221, 374, 64, 76, 253.0, 416.3, 221, 374, 64, 76, 253.0, 416.3, 221, 374, 64, 76, 253.0, 416.3, 221, 374, 64, 76, 253.0, 416.3, 286, 374, 64, 74, 318.0, 416.3, 361, 374, 10, 10, 366.0, 385.3, 372, 374, 11, 10, 381.0, 385.3, 384, 374, 10, 10, 395.0, 385.3, 351, 374, 9, 11, 365.0, 385.3, 395, 374, 8, 10, 411.0, 384.3, 404, 374, 6, 10, 421.0, 384.3, 411, 374, 5, 10, 429.0, 384.3, 417, 374, 5, 10, 436.0, 384.3, 9, 452, 4, 9, 28.0, 461.3, 59, 452, 3, 8, 77.0, 460.3, 63, 452, 1, 2, 80.0, 458.3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 423, 374, 10, 10, 428.0, 386.3, 434, 374, 10, 10, 442.0, 386.3, 445, 374, 10, 10, 456.0, 386.3, 456, 374, 10, 10, 470.0, 386.3, 467, 374, 9, 10, 483.0, 386.3, 404, 374, 6, 10, 421.0, 384.3, 411, 374, 5, 10, 429.0, 384.3, 417, 374, 5, 10, 436.0, 384.3, 9, 452, 4, 9, 28.0, 461.3, 59, 452, 3, 8, 77.0, 460.3, 63, 452, 1, 2, 80.0, 458.3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 14, 452, 12, 9, 20.0, 465.3, 27, 452, 10, 9, 35.0, 465.3, 38, 452, 10, 9, 49.0, 465.3, 49, 452, 9, 9, 62.0, 465.3, 0, 452, 8, 10, 15.0, 465.3, 404, 374, 6, 10, 421.0, 384.3, 411, 374, 5, 10, 429.0, 384.3, 417, 374, 5, 10, 436.0, 384.3, 9, 452, 4, 9, 28.0, 461.3, 59, 452, 3, 8, 77.0, 460.3, 63, 452, 1, 2, 80.0, 458.3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], [312, 1523, 102, 133, 363.0, 1575.36, 104, 1523, 103, 135, 159.0, 1575.36, 335, 1241, 109, 139, 391.0, 1294.36, 299, 1097, 110, 141, 354.0, 1150.36, 182, 808, 108, 143, 234.0, 862.36, 291, 808, 103, 143, 339.0, 862.36, 125, 513, 92, 145, 166.0, 568.36, 93, 662, 79, 144, 127.0, 717.36, 0, 953, 72, 143, 36.0, 1008.36, 173, 662, 79, 144, 218.0, 717.36, 218, 513, 92, 145, 269.0, 568.36, 73, 953, 103, 143, 128.0, 1007.36, 177, 953, 108, 143, 233.0, 1007.36, 0, 1241, 111, 141, 56.0, 1294.36, 0, 1383, 109, 139, 53.0, 1436.36, 208, 1523, 103, 135, 256.0, 1575.36, 0, 1660, 102, 133, 51.0, 1712.36, 103, 1660, 102, 133, 154.0, 1712.36, 330, 1383, 103, 136, 385.0, 1435.36, 110, 1383, 109, 139, 166.0, 1436.36, 112, 1241, 110, 141, 167.0, 1294.36, 286, 953, 108, 143, 338.0, 1007.36, 253, 662, 103, 144, 301.0, 716.36, 311, 513, 92, 145, 352.0, 568.36, 357, 662, 78, 144, 391.0, 717.36, 0, 1097, 72, 143, 36.0, 1152.36, 0, 808, 78, 144, 44.0, 863.36, 0, 662, 92, 145, 51.0, 717.36, 79, 808, 102, 144, 134.0, 862.36, 73, 1097, 108, 143, 129.0, 1151.36, 223, 1241, 111, 141, 279.0, 1294.36, 220, 1383, 109, 139, 273.0, 1436.36, 0, 1523, 103, 136, 48.0, 1575.36, 206, 1660, 102, 133, 257.0, 1712.36, 182, 1097, 116, 142, 240.0, 1151.36, 257, 355, 112, 148, 316.0, 409.36, 147, 355, 109, 155, 205.0, 410.36, 266, 187, 111, 161, 321.0, 243.36, 157, 187, 108, 166, 207.0, 245.36, 291, 808, 103, 143, 339.0, 862.36, 125, 513, 92, 145, 166.0, 568.36, 93, 662, 79, 144, 127.0, 717.36, 0, 953, 72, 143, 36.0, 1008.36, 173, 662, 79, 144, 218.0, 717.36, 218, 513, 92, 145, 269.0, 568.36, 73, 953, 103, 143, 128.0, 1007.36, 177, 953, 108, 143, 233.0, 1007.36, 0, 1241, 111, 141, 56.0, 1294.36, 0, 1383, 109, 139, 53.0, 1436.36, 208, 1523, 103, 135, 256.0, 1575.36, 0, 1660, 102, 133, 51.0, 1712.36, 0, 513, 124, 148, 62.0, 568.36, 0, 355, 146, 157, 88.0, 410.36, 0, 187, 156, 167, 105.0, 244.36, 177, 0, 170, 178, 291.0, 59.36, 0, 0, 176, 186, 116.0, 61.36, 291, 808, 103, 143, 339.0, 862.36, 125, 513, 92, 145, 166.0, 568.36, 93, 662, 79, 144, 127.0, 717.36, 0, 953, 72, 143, 36.0, 1008.36, 173, 662, 79, 144, 218.0, 717.36, 218, 513, 92, 145, 269.0, 568.36, 73, 953, 103, 143, 128.0, 1007.36, 177, 953, 108, 143, 233.0, 1007.36, 0, 1241, 111, 141, 56.0, 1294.36, 0, 1383, 109, 139, 53.0, 1436.36, 208, 1523, 103, 135, 256.0, 1575.36, 0, 1660, 102, 133, 51.0, 1712.36, 68, 1794, 15, 14, 76.0, 1838.36, 84, 1794, 14, 14, 94.0, 1838.36, 99, 1794, 13, 14, 111.0, 1838.36, 0, 1794, 13, 15, 15.0, 1838.36, 14, 1794, 11, 15, 31.0, 1838.36, 26, 1794, 9, 15, 44.0, 1838.36, 36, 1794, 8, 15, 55.0, 1837.36, 45, 1794, 5, 15, 64.0, 1837.36, 113, 1794, 4, 14, 132.0, 1836.36, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 68, 1794, 15, 14, 76.0, 1838.36, 84, 1794, 14, 14, 94.0, 1838.36, 99, 1794, 13, 14, 111.0, 1838.36, 0, 1794, 13, 15, 15.0, 1838.36, 14, 1794, 11, 15, 31.0, 1838.36, 26, 1794, 9, 15, 44.0, 1838.36, 36, 1794, 8, 15, 55.0, 1837.36, 45, 1794, 5, 15, 64.0, 1837.36, 113, 1794, 4, 14, 132.0, 1836.36, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 51, 1794, 16, 15, 59.0, 1841.36, 337, 1660, 15, 16, 348.0, 1707.36, 353, 1660, 14, 16, 366.0, 1707.36, 368, 1660, 12, 16, 383.0, 1707.36, 381, 1660, 11, 16, 398.0, 1706.36, 26, 1794, 9, 15, 44.0, 1838.36, 36, 1794, 8, 15, 55.0, 1837.36, 45, 1794, 5, 15, 64.0, 1837.36, 113, 1794, 4, 14, 132.0, 1836.36, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 393, 1660, 16, 16, 401.0, 1709.36, 410, 1660, 15, 16, 421.0, 1709.36, 322, 1660, 14, 17, 335.0, 1709.36, 426, 1660, 13, 16, 442.0, 1708.36, 309, 1660, 12, 18, 327.0, 1708.36, 26, 1794, 9, 15, 44.0, 1838.36, 36, 1794, 8, 15, 55.0, 1837.36, 45, 1794, 5, 15, 64.0, 1837.36, 113, 1794, 4, 14, 132.0, 1836.36, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], [0, 306, 50, 65, 25.0, 331.77, 58, 236, 53, 67, 85.0, 261.77, 46, 165, 52, 69, 71.0, 190.77, 61, 92, 45, 70, 81.0, 118.77, 107, 92, 34, 70, 124.0, 118.77, 142, 92, 45, 70, 167.0, 118.77, 99, 165, 52, 69, 126.0, 190.77, 112, 236, 53, 67, 138.0, 261.77, 51, 306, 50, 65, 76.0, 331.77, 102, 306, 50, 65, 127.0, 331.77, 166, 236, 53, 67, 193.0, 261.77, 152, 165, 52, 69, 177.0, 190.77, 188, 92, 45, 70, 208.0, 118.77, 234, 92, 34, 70, 251.0, 118.77, 0, 165, 45, 70, 25.0, 191.77, 205, 165, 52, 69, 232.0, 190.77, 220, 236, 53, 67, 246.0, 261.77, 153, 306, 50, 65, 178.0, 331.77, 0, 236, 57, 69, 28.5, 262.27, 219, 0, 54, 76, 247.5, 27.27, 165, 0, 53, 81, 189.5, 28.27, 61, 92, 45, 70, 81.0, 118.77, 107, 92, 34, 70, 124.0, 118.77, 142, 92, 45, 70, 167.0, 118.77, 99, 165, 52, 69, 126.0, 190.77, 112, 236, 53, 67, 138.0, 261.77, 51, 306, 50, 65, 76.0, 331.77, 0, 92, 60, 72, 30.0, 118.77, 87, 0, 77, 82, 139.0, 27.77, 0, 0, 86, 91, 57.0, 29.77, 61, 92, 45, 70, 81.0, 118.77, 107, 92, 34, 70, 124.0, 118.77, 142, 92, 45, 70, 167.0, 118.77, 99, 165, 52, 69, 126.0, 190.77, 112, 236, 53, 67, 138.0, 261.77, 51, 306, 50, 65, 76.0, 331.77, 235, 306, 7, 7, 239.0, 327.77, 243, 306, 6, 7, 249.0, 327.77, 250, 306, 5, 7, 258.0, 327.77, 256, 306, 3, 7, 265.0, 326.77, 260, 306, 2, 7, 269.0, 326.77, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 235, 306, 7, 7, 239.0, 327.77, 243, 306, 6, 7, 249.0, 327.77, 250, 306, 5, 7, 258.0, 327.77, 256, 306, 3, 7, 265.0, 326.77, 260, 306, 2, 7, 269.0, 326.77, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 204, 306, 7, 8, 207.5, 329.27, 212, 306, 7, 8, 218.5, 329.27, 263, 306, 5, 7, 271.5, 328.27, 256, 306, 3, 7, 265.0, 326.77, 260, 306, 2, 7, 269.0, 326.77, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 269, 306, 8, 7, 273.0, 329.77, 220, 306, 7, 8, 227.0, 329.77, 228, 306, 6, 8, 237.0, 329.77, 256, 306, 3, 7, 265.0, 326.77, 260, 306, 2, 7, 269.0, 326.77, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], [266, 0, 36, 67, 284.0, 30.57, 303, 0, 36, 67, 321.0, 30.57, 0, 0, 36, 68, 18.0, 31.57, 37, 0, 36, 68, 55.0, 31.57, 74, 0, 37, 68, 93.0, 31.57, 112, 0, 38, 68, 132.0, 31.57, 151, 0, 38, 68, 171.0, 31.57, 190, 0, 37, 68, 209.0, 31.57, 228, 0, 37, 68, 247.0, 31.57], [85, 34, 32, 30, 101.0, 48.57, 118, 34, 35, 30, 136.0, 48.57, 0, 34, 36, 32, 18.0, 49.57, 0, 0, 36, 33, 18.0, 15.57, 37, 0, 35, 33, 54.0, 15.57, 73, 0, 32, 33, 88.0, 15.57, 106, 0, 29, 33, 120.0, 15.57, 37, 34, 25, 32, 49.0, 49.57, 63, 34, 21, 31, 74.0, 48.57], [254, 0, 32, 28, 270.0, 12.91, 219, 0, 34, 29, 237.0, 12.91, 146, 0, 35, 31, 164.0, 13.91, 182, 0, 36, 31, 200.0, 13.91, 30, 0, 35, 33, 47.0, 14.91, 66, 0, 33, 33, 82.0, 14.91, 0, 0, 29, 34, 14.0, 15.91, 100, 0, 24, 33, 111.0, 15.91, 125, 0, 20, 33, 135.0, 15.91], [118, 41, 38, 32, 137.0, 55.25, 78, 41, 39, 34, 98.0, 56.25, 37, 41, 40, 36, 57.0, 56.25, 107, 0, 39, 38, 126.0, 16.25, 0, 41, 36, 38, 17.0, 57.25, 0, 0, 33, 40, 15.0, 17.25, 34, 0, 29, 40, 47.0, 17.25, 64, 0, 23, 40, 74.0, 17.25, 88, 0, 18, 39, 97.0, 17.25], [0, 0, 49, 47, 17.0, 22.55, 50, 0, 48, 47, 67.0, 22.55, 99, 0, 42, 47, 116.0, 22.55, 142, 0, 34, 47, 159.0, 22.55, 177, 0, 34, 47, 194.0, 22.55, 212, 0, 34, 47, 229.0, 22.55, 247, 0, 42, 47, 272.0, 22.55, 290, 0, 48, 47, 321.0, 22.55, 339, 0, 49, 47, 371.0, 22.55], [0, 0, 22, 40, 11.0, 18.73, 23, 0, 45, 40, 48.0, 18.73, 69, 0, 62, 36, 103.0, 17.73, 132, 0, 70, 31, 168.0, 16.73, 91, 41, 72, 25, 127.0, 55.73, 164, 41, 70, 22, 198.0, 53.73, 29, 41, 61, 26, 56.0, 53.73, 203, 0, 44, 29, 221.0, 12.73, 0, 41, 28, 29, 14.0, 53.73], [0, 0, 75, 64, 36.0, 25.25], [0, 0, 93, 115, 46.0, 61.96], [0, 0, 43, 105, 38.0, 8.5, 44, 0, 44, 104, 81.0, 8.5, 89, 0, 44, 104, 124.0, 8.5, 134, 0, 43, 104, 166.0, 8.5, 178, 0, 41, 103, 206.0, 8.5], [0, 0, 54, 57, 27.0, 25.77, 55, 0, 52, 57, 80.0, 25.77, 108, 0, 53, 57, 135.0, 25.77, 162, 0, 52, 57, 190.0, 25.77, 215, 0, 53, 57, 243.0, 25.77, 269, 0, 51, 57, 295.0, 25.77, 321, 0, 48, 57, 345.0, 25.77, 370, 0, 52, 57, 396.0, 25.77, 423, 0, 54, 57, 450.0, 25.77], [209, 0, 32, 66, 225.0, 32.22, 44, 0, 39, 69, 64.0, 33.22, 0, 0, 43, 70, 21.0, 33.22, 84, 0, 39, 69, 102.0, 33.22, 242, 0, 34, 66, 258.0, 32.22, 124, 0, 40, 67, 144.0, 31.22, 165, 0, 43, 67, 186.0, 30.22, 277, 0, 39, 65, 295.0, 29.22, 317, 0, 34, 62, 334.0, 28.22], [326, 0, 24, 27, 338.0, -0.72, 244, 0, 35, 29, 264.0, 1.28, 151, 0, 44, 30, 175.0, 2.28, 196, 0, 47, 30, 220.0, 2.28, 280, 0, 45, 28, 303.0, 3.28, 104, 0, 46, 32, 128.0, 4.28, 36, 0, 44, 33, 57.0, 5.28, 0, 0, 35, 34, 16.0, 6.28, 81, 0, 22, 33, 92.0, 5.28], [45, 0, 21, 52, 51.0, 25.37, 0, 0, 18, 54, 8.0, 25.37, 19, 0, 13, 54, 27.0, 25.37, 33, 0, 11, 53, 42.0, 25.37, 67, 0, 14, 52, 81.0, 25.37, 121, 55, 17, 50, 138.0, 80.37, 139, 55, 20, 50, 157.0, 81.37, 90, 158, 20, 49, 106.0, 184.37, 89, 259, 19, 48, 102.0, 285.37, 160, 55, 18, 50, 169.0, 80.37, 111, 158, 19, 49, 121.0, 183.37, 131, 158, 16, 49, 140.0, 183.37, 109, 259, 14, 48, 117.0, 284.37, 124, 259, 12, 48, 130.0, 284.37, 148, 158, 12, 49, 155.0, 184.37, 161, 158, 14, 49, 169.0, 184.37, 0, 209, 17, 49, 9.0, 235.37, 18, 209, 18, 49, 27.0, 235.37, 0, 107, 18, 50, 10.0, 131.37, 141, 0, 21, 51, 153.0, 25.37, 19, 107, 24, 50, 33.0, 131.37, 37, 209, 25, 49, 52.0, 234.37, 137, 259, 27, 48, 154.0, 284.37, 165, 259, 27, 48, 182.0, 284.37, 63, 209, 22, 49, 77.0, 234.37, 44, 107, 17, 50, 54.0, 132.37, 163, 0, 17, 51, 171.0, 25.37, 82, 0, 18, 52, 91.0, 24.37, 101, 0, 22, 52, 113.0, 24.37, 0, 55, 23, 51, 13.0, 79.37, 62, 107, 24, 50, 74.0, 131.37, 86, 209, 25, 49, 98.0, 233.37, 116, 309, 25, 47, 128.0, 333.37, 0, 309, 23, 48, 11.0, 333.37, 112, 209, 17, 49, 121.0, 233.37, 87, 107, 18, 50, 97.0, 131.37, 106, 107, 19, 50, 115.0, 132.37, 126, 107, 16, 50, 134.0, 132.37, 143, 107, 13, 50, 150.0, 132.37, 157, 107, 13, 50, 165.0, 132.37, 171, 107, 13, 50, 179.0, 132.37, 130, 209, 15, 49, 140.0, 234.37, 146, 209, 17, 49, 157.0, 234.37, 24, 309, 18, 48, 34.0, 334.37, 43, 309, 18, 48, 52.0, 334.37, 124, 0, 16, 52, 131.0, 25.37, 24, 55, 18, 51, 35.0, 80.37, 164, 209, 23, 49, 179.0, 234.37, 0, 259, 26, 49, 16.0, 284.37, 0, 158, 26, 50, 16.0, 183.37, 27, 158, 22, 50, 41.0, 183.37, 43, 55, 21, 51, 55.0, 80.37, 65, 55, 20, 51, 76.0, 80.37, 50, 158, 16, 50, 59.0, 183.37, 86, 55, 17, 51, 94.0, 79.37, 104, 55, 16, 51, 112.0, 79.37, 67, 158, 22, 50, 78.0, 182.37, 62, 309, 25, 48, 74.0, 333.37, 142, 309, 28, 47, 156.0, 333.37, 88, 309, 27, 48, 102.0, 333.37, 27, 259, 23, 49, 40.0, 283.37, 51, 259, 19, 49, 61.0, 283.37, 71, 259, 17, 49, 79.0, 283.37], [0, 0, 47, 203, 23.5, 190.74, 48, 0, 49, 203, 72.5, 190.74, 98, 0, 53, 203, 124.5, 190.74, 152, 0, 55, 203, 179.5, 190.74, 208, 0, 57, 203, 236.5, 190.74, 266, 0, 55, 203, 293.5, 190.74, 322, 0, 56, 203, 350.5, 190.74, 379, 0, 58, 203, 409.5, 190.74, 438, 0, 57, 203, 468.5, 190.74, 0, 204, 56, 203, 30.5, 394.74, 57, 204, 55, 203, 85.5, 394.74, 113, 204, 55, 203, 140.5, 394.74, 169, 204, 57, 203, 197.5, 394.74, 227, 204, 55, 203, 254.5, 394.74, 283, 204, 53, 203, 309.5, 394.74, 337, 204, 49, 203, 361.5, 394.74, 387, 204, 47, 203, 410.5, 394.74], [233, 0, 39, 125, 252.5, 122.39, 46, 128, 39, 124, 65.5, 250.39, 86, 128, 42, 124, 108.5, 250.39, 273, 0, 43, 125, 296.5, 122.39, 143, 0, 46, 126, 167.5, 122.39, 0, 0, 48, 127, 24.5, 122.39, 49, 0, 47, 127, 72.5, 122.39, 97, 0, 45, 127, 118.5, 122.39, 190, 0, 42, 126, 209.5, 122.39, 317, 0, 42, 125, 338.5, 122.39, 360, 0, 44, 125, 383.5, 122.39, 0, 128, 45, 125, 24.5, 250.39, 129, 128, 44, 124, 153.5, 250.39, 174, 128, 43, 124, 197.5, 250.39, 218, 128, 42, 123, 240.5, 250.39, 261, 128, 39, 121, 280.5, 250.39, 301, 128, 39, 120, 320.5, 250.39], [163, 203, 85, 37, 205.5, 231.77, 0, 203, 79, 38, 33.5, 232.77, 80, 203, 82, 38, 116.5, 233.77, 0, 242, 85, 37, 44.5, 272.77, 0, 163, 73, 39, 44.5, 193.77, 74, 163, 84, 39, 118.5, 193.77, 159, 163, 82, 39, 195.5, 193.77, 86, 242, 79, 37, 119.5, 271.77, 166, 242, 85, 34, 208.5, 270.77, 0, 112, 85, 50, 42.5, 139.05, 0, 58, 79, 53, 33.5, 88.05, 80, 58, 82, 51, 116.5, 90.05, 86, 112, 84, 50, 130.5, 145.05, 86, 0, 73, 56, 130.5, 34.05, 0, 0, 85, 57, 44.5, 33.05, 160, 0, 82, 56, 196.5, 32.05, 163, 58, 79, 51, 196.5, 88.05, 171, 112, 85, 46, 213.5, 143.05], [0, 0, 27, 96, 13.5, 93.61], [117, 874, 127, 74, 180.5, 910.5, 152, 787, 147, 83, 225.5, 827.5, 0, 700, 151, 86, 75.5, 741.5, 152, 700, 137, 86, 220.5, 741.5, 0, 874, 116, 80, 62.5, 913.5, 290, 700, 137, 86, 358.5, 741.5, 0, 787, 151, 86, 75.5, 828.5, 300, 787, 147, 83, 373.5, 827.5, 245, 874, 127, 74, 308.5, 910.5, 117, 601, 127, 89, 180.5, 643.5, 276, 385, 147, 104, 349.5, 434.5, 117, 268, 151, 111, 192.5, 320.5, 0, 385, 137, 110, 68.5, 437.5, 0, 601, 116, 98, 62.5, 648.5, 138, 385, 137, 110, 206.5, 437.5, 269, 268, 151, 111, 344.5, 320.5, 0, 496, 147, 104, 73.5, 545.5, 245, 601, 127, 89, 308.5, 643.5, 148, 496, 127, 102, 211.5, 545.5, 138, 135, 147, 126, 211.5, 196.5, 0, 0, 151, 134, 75.5, 64.5, 304, 0, 137, 132, 372.5, 64.5, 0, 268, 116, 116, 62.5, 324.5, 0, 135, 137, 132, 68.5, 199.5, 152, 0, 151, 134, 227.5, 64.5, 286, 135, 147, 126, 359.5, 196.5, 276, 496, 127, 102, 339.5, 545.5]] as Array<Array<Numeric> >;
// For each of MODELS, the one that a level without its own pictures draws it with, or -1.
const MODEL_SMALLER = [-1, 2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1] as Array<Number>;
// For each of the flyer's pictures: where the hub of its blades is, then where their right and their front point, to the right and up in squares.
const BLADES = [0.0, 0.2664, 0.2464, 0.0, 0.0, 0.0554, 0.0, 0.2664, 0.2419, 0.0106, -0.0491, 0.0543, 0.0, 0.2664, 0.2284, 0.0208, -0.0961, 0.051, 0.0, 0.2664, 0.2063, 0.0303, -0.139, 0.0458, 0.0, 0.2664, 0.1762, 0.0388, -0.1762, 0.0388, 0.0, 0.2664, 0.139, 0.0458, -0.2063, 0.0303, 0.0, 0.2664, 0.0961, 0.051, -0.2284, 0.0208, 0.0, 0.2664, 0.0491, 0.0543, -0.2419, 0.0106, 0.0, 0.2664, 0.0, 0.0554, -0.2464, 0.0, 0.0, 0.2664, -0.0491, 0.0543, -0.2419, -0.0106, 0.0, 0.2664, -0.0961, 0.051, -0.2284, -0.0208, 0.0, 0.2664, -0.139, 0.0458, -0.2063, -0.0303, 0.0, 0.2664, -0.1762, 0.0388, -0.1762, -0.0388, 0.0, 0.2664, -0.2063, 0.0303, -0.139, -0.0458, 0.0, 0.2664, -0.2284, 0.0208, -0.0961, -0.051, 0.0, 0.2664, -0.2419, 0.0106, -0.0491, -0.0543, 0.0, 0.2664, -0.2464, 0.0, -0.0, -0.0554, 0.0, 0.2604, 0.243, 0.0, 0.0, 0.0752, 0.0045, 0.2605, 0.2387, 0.0103, -0.0476, 0.0741, 0.0088, 0.2607, 0.226, 0.0202, -0.0933, 0.071, 0.0128, 0.2612, 0.2049, 0.0295, -0.1353, 0.066, 0.0163, 0.2618, 0.1761, 0.0379, -0.172, 0.0592, 0.0, 0.2664, 0.139, 0.0458, -0.2063, 0.0303, 0.0, 0.2664, 0.0961, 0.051, -0.2284, 0.0208, 0.0, 0.2664, 0.0491, 0.0543, -0.2419, 0.0106, 0.0, 0.2664, 0.0, 0.0554, -0.2464, 0.0, 0.0, 0.2664, -0.0491, 0.0543, -0.2419, -0.0106, 0.0, 0.2664, -0.0961, 0.051, -0.2284, -0.0208, 0.0, 0.2664, -0.139, 0.0458, -0.2063, -0.0303, 0.0, 0.2664, -0.1762, 0.0388, -0.1762, -0.0388, 0.0, 0.2664, -0.2063, 0.0303, -0.139, -0.0458, 0.0, 0.2664, -0.2284, 0.0208, -0.0961, -0.051, 0.0, 0.2664, -0.2419, 0.0106, -0.0491, -0.0543, 0.0, 0.2664, -0.2464, 0.0, -0.0, -0.0554, 0.0, 0.2526, 0.2398, 0.0, 0.0, 0.0935, 0.0088, 0.2527, 0.2357, 0.0099, -0.0458, 0.0925, 0.0173, 0.2533, 0.2236, 0.0196, -0.0898, 0.0896, 0.0251, 0.2542, 0.2036, 0.0286, -0.1306, 0.085, 0.0321, 0.2554, 0.176, 0.0369, -0.1668, 0.0787, 0.0, 0.2664, 0.139, 0.0458, -0.2063, 0.0303, 0.0, 0.2664, 0.0961, 0.051, -0.2284, 0.0208, 0.0, 0.2664, 0.0491, 0.0543, -0.2419, 0.0106, 0.0, 0.2664, 0.0, 0.0554, -0.2464, 0.0, 0.0, 0.2664, -0.0491, 0.0543, -0.2419, -0.0106, 0.0, 0.2664, -0.0961, 0.051, -0.2284, -0.0208, 0.0, 0.2664, -0.139, 0.0458, -0.2063, -0.0303, 0.0, 0.2664, -0.1762, 0.0388, -0.1762, -0.0388, 0.0, 0.2664, -0.2063, 0.0303, -0.139, -0.0458, 0.0, 0.2664, -0.2284, 0.0208, -0.0961, -0.051, 0.0, 0.2664, -0.2419, 0.0106, -0.0491, -0.0543, 0.0, 0.2664, -0.2464, 0.0, -0.0, -0.0554] as Array<Float>;
const BLADES_SPRITE = 36;
const STEAM_SPRITE = 25;
const SHADE_SPRITE = 37;
// How many squares the shade reaches from its middle.
const SHADE_REACH = 0.28;
const SOFT_SPRITES = [36, 37, 25, 26, 27, 28] as Array<Number>;
// The models of the kinds of monster, item and barrel, or -1.
const MONSTER_MODELS = [0, 1, -1] as Array<Number>;
const ITEM_MODELS = [4, 5, -1, 6] as Array<Number>;
const BARREL_MODEL = 3;
const UNLIT = 0xE0D2BE;
const EYE_SPRITE = 34;
const EYE_PIXELS = 20;

// By size, then part, then slant. A slight part has no large ones.
function sheets() as Array<ResourceId?> {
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
    null, null, null,
    null, null, null,
    null, null, null,
    Rez.Drawables.bunk_00, Rez.Drawables.bunk_01, Rez.Drawables.bunk_02,
    Rez.Drawables.locker_00, Rez.Drawables.locker_01, Rez.Drawables.locker_02,
    Rez.Drawables.table_00, Rez.Drawables.table_01, Rez.Drawables.table_02,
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
    Rez.Drawables.watcha_10, Rez.Drawables.watcha_11, Rez.Drawables.watcha_12,
    Rez.Drawables.watchb_10, Rez.Drawables.watchb_11, Rez.Drawables.watchb_12,
    Rez.Drawables.live1_10, Rez.Drawables.live1_11, Rez.Drawables.live1_12,
    Rez.Drawables.live0_10, Rez.Drawables.live0_11, Rez.Drawables.live0_12,
    Rez.Drawables.watchup_10, Rez.Drawables.watchup_11, Rez.Drawables.watchup_12,
    Rez.Drawables.watchclue_10, Rez.Drawables.watchclue_11, Rez.Drawables.watchclue_12,
    Rez.Drawables.bunk_10, Rez.Drawables.bunk_11, Rez.Drawables.bunk_12,
    Rez.Drawables.locker_10, Rez.Drawables.locker_11, Rez.Drawables.locker_12,
    Rez.Drawables.table_10, Rez.Drawables.table_11, Rez.Drawables.table_12,
    Rez.Drawables.chasm_10, Rez.Drawables.chasm_11, Rez.Drawables.chasm_12,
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
    Rez.Drawables.sunlamp_20, Rez.Drawables.sunlamp_21, Rez.Drawables.sunlamp_22,
    Rez.Drawables.watcha_20, Rez.Drawables.watcha_21, Rez.Drawables.watcha_22,
    Rez.Drawables.watchb_20, Rez.Drawables.watchb_21, Rez.Drawables.watchb_22,
    Rez.Drawables.live1_20, Rez.Drawables.live1_21, Rez.Drawables.live1_22,
    Rez.Drawables.live0_20, Rez.Drawables.live0_21, Rez.Drawables.live0_22,
    Rez.Drawables.watchup_20, Rez.Drawables.watchup_21, Rez.Drawables.watchup_22,
    Rez.Drawables.watchclue_20, Rez.Drawables.watchclue_21, Rez.Drawables.watchclue_22,
    Rez.Drawables.bunk_20, Rez.Drawables.bunk_21, Rez.Drawables.bunk_22,
    Rez.Drawables.locker_20, Rez.Drawables.locker_21, Rez.Drawables.locker_22,
    Rez.Drawables.table_20, Rez.Drawables.table_21, Rez.Drawables.table_22,
    Rez.Drawables.chasm_20, Rez.Drawables.chasm_21, Rez.Drawables.chasm_22
    ] as Array<ResourceId?>;
}

// For each part, what light from the left catches at every other slant, above the same for the right.
function litSheets() as Array<ResourceId?> {
    return [Rez.Drawables.panel_lit, Rez.Drawables.ribs_lit, Rez.Drawables.pipes_lit, Rez.Drawables.shelves_lit, null, null, null, null, Rez.Drawables.crate_lit, Rez.Drawables.door_lit, Rez.Drawables.crack_lit, Rez.Drawables.hull_lit, Rez.Drawables.cut_lit, null, null, null, null, null, null, null, null, null, null, null, null, Rez.Drawables.footing_lit, Rez.Drawables.flight_lit, null, null, Rez.Drawables.cabside_lit, Rez.Drawables.cabnose_lit, Rez.Drawables.cabback_lit, Rez.Drawables.drain_lit, Rez.Drawables.drainpipe_lit, Rez.Drawables.draingate_lit, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, Rez.Drawables.planter_lit, null, null, null, null, null, null, null, null, null, Rez.Drawables.bunk_lit, Rez.Drawables.locker_lit, Rez.Drawables.table_lit, null] as Array<ResourceId?>;
}

function sprites() as Array<ResourceId> {
    return [Rez.Drawables.drone0, Rez.Drawables.drone1, Rez.Drawables.brute0, Rez.Drawables.brute1, Rez.Drawables.brute2, Rez.Drawables.warden0, Rez.Drawables.warden1, Rez.Drawables.health, Rez.Drawables.ammo, Rez.Drawables.key, Rez.Drawables.barrel, Rez.Drawables.gun, Rez.Drawables.rockets, Rez.Drawables.launcher0, Rez.Drawables.launcher1, Rez.Drawables.rocket0, Rez.Drawables.rocket1, Rez.Drawables.turned0, Rez.Drawables.turned1, Rez.Drawables.boom0, Rez.Drawables.boom1, Rez.Drawables.boom2, Rez.Drawables.boom3, Rez.Drawables.boom4, Rez.Drawables.puff, Rez.Drawables.steam0, Rez.Drawables.steam1, Rez.Drawables.steam2, Rez.Drawables.steam3, Rez.Drawables.grip0, Rez.Drawables.grip1, Rez.Drawables.hand, Rez.Drawables.spark0, Rez.Drawables.spark1, Rez.Drawables.eye0, Rez.Drawables.eye1, Rez.Drawables.blades, Rez.Drawables.shade, Rez.Drawables.brazier0, Rez.Drawables.brazier1, Rez.Drawables.brazier2, Rez.Drawables.lamp] as Array<ResourceId>;
}

function modelSheets() as Array<ResourceId> {
    return [Rez.Drawables.model_flyer, Rez.Drawables.model_heavy, Rez.Drawables.model_heavysmall, Rez.Drawables.model_canister, Rez.Drawables.model_medkit, Rez.Drawables.model_cells, Rez.Drawables.model_charges, Rez.Drawables.model_cup, Rez.Drawables.model_gunlying, Rez.Drawables.model_bush, Rez.Drawables.model_tree, Rez.Drawables.model_mechanic, Rez.Drawables.model_helmet, Rez.Drawables.model_chair, Rez.Drawables.model_chairdown, Rez.Drawables.model_you, Rez.Drawables.model_shin, Rez.Drawables.model_thigh, Rez.Drawables.model_foot, Rez.Drawables.model_arm, Rez.Drawables.model_hull] as Array<ResourceId>;
}

// Each level's floor and ceiling, then its raised floor and the ceiling over that.
function grounds() as Array<Array<ResourceId> > {
    return [[Rez.Drawables.floorStores, Rez.Drawables.ceilingStores, Rez.Drawables.raisedStores, Rez.Drawables.roofStores], [Rez.Drawables.floorGarden, Rez.Drawables.ceilingGarden, Rez.Drawables.roofGarden], [Rez.Drawables.floorDrain, Rez.Drawables.ceilingDrain], [Rez.Drawables.floorWaterworks, Rez.Drawables.ceilingWaterworks, Rez.Drawables.raisedWaterworks, Rez.Drawables.roofWaterworks], [Rez.Drawables.floorTram, Rez.Drawables.ceilingTram, Rez.Drawables.roofTram], [Rez.Drawables.floorLoop, Rez.Drawables.ceilingLoop, Rez.Drawables.roofLoop], [Rez.Drawables.floorWorkshop, Rez.Drawables.ceilingWorkshop], [Rez.Drawables.floorTrial, Rez.Drawables.ceilingTrial]] as Array<Array<ResourceId> >;
}

function levelNames() as Array<String> {
    return ["1  BLACKOUT STORES", "2  GARDEN", "3  THE DRAIN", "4  WATERWORKS", "5  THE TRAM", "6  THE LOOP", "WREN'S WORKSHOP", "TRIAL ROOM"] as Array<String>;
}

function levels() as Array<ResourceId> {
    return [Rez.JsonData.LevelStores, Rez.JsonData.LevelGarden, Rez.JsonData.LevelDrain, Rez.JsonData.LevelWaterworks, Rez.JsonData.LevelTram, Rez.JsonData.LevelLoop, Rez.JsonData.LevelWorkshop, Rez.JsonData.LevelTrial] as Array<ResourceId>;
}

// Each level's books in pieces, as loading one takes twice its size.
function shelves() as Array<Array<ResourceId> > {
    return [[Rez.JsonData.BooksStores0, Rez.JsonData.BooksStores1, Rez.JsonData.BooksStores2], [Rez.JsonData.BooksGarden0, Rez.JsonData.BooksGarden1, Rez.JsonData.BooksGarden2], [Rez.JsonData.BooksDrain0, Rez.JsonData.BooksDrain1, Rez.JsonData.BooksDrain2], [Rez.JsonData.BooksWaterworks0, Rez.JsonData.BooksWaterworks1, Rez.JsonData.BooksWaterworks2], [Rez.JsonData.BooksTram0, Rez.JsonData.BooksTram1, Rez.JsonData.BooksTram2], [Rez.JsonData.BooksLoop0, Rez.JsonData.BooksLoop1, Rez.JsonData.BooksLoop2], [Rez.JsonData.BooksWorkshop0, Rez.JsonData.BooksWorkshop1, Rez.JsonData.BooksWorkshop2], [Rez.JsonData.BooksTrial0, Rez.JsonData.BooksTrial1, Rez.JsonData.BooksTrial2]] as Array<Array<ResourceId> >;
}
