// Written by art/people.py.
import Toybox.Lang;

enum { MAN_READYS, MAN_WAKES }
const MAN_VIEWS = 32;
// In squares, a pixel of each move's pictures.
const MAN_UNITS = [0.005441, 0.004095] as Array<Float>;
// How many frames lie side by side in a file.
const MAN_TOGETHER = 2;
// Of each move, how many frames there are, and how many files of the other moves come before.
const MAN_FRAMES = [4, 6] as Array<Number>;
const MAN_FIRSTS = [0, 2] as Array<Number>;
const MAN_FILES = 5;
// Where the floor between his feet is in a whole picture of each move, and for each side and move how far from its left (times 256) and top it is cut.
const MAN_FLOORS = [[73.0, 133.03], [97.0, 176.76]] as Array<Array<Float> >;
const MAN_CUTS = [11018, 14938, 11018, 13659, 11530, 12635, 8970, 12123, 6921, 10331, 5385, 9051, 4361, 8027, 3848, 7771, 3592, 8027, 3848, 8026, 4872, 8538, 6151, 9305, 7943, 8792, 10247, 8792, 11783, 9047, 12295, 10070, 12039, 11350, 12039, 11094, 12295, 11093, 12552, 11349, 13064, 11349, 13577, 10069, 14089, 9046, 14858, 8534, 15370, 8791, 14602, 9302, 14090, 10327, 13578, 11863, 13067, 13655, 12299, 15448, 11531, 15192, 11275, 14937] as Array<Number>;

(:extendedCode)
function manFrames(view as Number) as Array<ResourceId> {
    if (view == 0) { return [Rez.Drawables.man_ready_00_00, Rez.Drawables.man_ready_00_01, Rez.Drawables.man_wake_00_00, Rez.Drawables.man_wake_00_01, Rez.Drawables.man_wake_00_02] as Array<ResourceId>; }
    if (view == 1) { return [Rez.Drawables.man_ready_01_00, Rez.Drawables.man_ready_01_01, Rez.Drawables.man_wake_01_00, Rez.Drawables.man_wake_01_01, Rez.Drawables.man_wake_01_02] as Array<ResourceId>; }
    if (view == 2) { return [Rez.Drawables.man_ready_02_00, Rez.Drawables.man_ready_02_01, Rez.Drawables.man_wake_02_00, Rez.Drawables.man_wake_02_01, Rez.Drawables.man_wake_02_02] as Array<ResourceId>; }
    if (view == 3) { return [Rez.Drawables.man_ready_03_00, Rez.Drawables.man_ready_03_01, Rez.Drawables.man_wake_03_00, Rez.Drawables.man_wake_03_01, Rez.Drawables.man_wake_03_02] as Array<ResourceId>; }
    if (view == 4) { return [Rez.Drawables.man_ready_04_00, Rez.Drawables.man_ready_04_01, Rez.Drawables.man_wake_04_00, Rez.Drawables.man_wake_04_01, Rez.Drawables.man_wake_04_02] as Array<ResourceId>; }
    if (view == 5) { return [Rez.Drawables.man_ready_05_00, Rez.Drawables.man_ready_05_01, Rez.Drawables.man_wake_05_00, Rez.Drawables.man_wake_05_01, Rez.Drawables.man_wake_05_02] as Array<ResourceId>; }
    if (view == 6) { return [Rez.Drawables.man_ready_06_00, Rez.Drawables.man_ready_06_01, Rez.Drawables.man_wake_06_00, Rez.Drawables.man_wake_06_01, Rez.Drawables.man_wake_06_02] as Array<ResourceId>; }
    if (view == 7) { return [Rez.Drawables.man_ready_07_00, Rez.Drawables.man_ready_07_01, Rez.Drawables.man_wake_07_00, Rez.Drawables.man_wake_07_01, Rez.Drawables.man_wake_07_02] as Array<ResourceId>; }
    if (view == 8) { return [Rez.Drawables.man_ready_08_00, Rez.Drawables.man_ready_08_01, Rez.Drawables.man_wake_08_00, Rez.Drawables.man_wake_08_01, Rez.Drawables.man_wake_08_02] as Array<ResourceId>; }
    if (view == 9) { return [Rez.Drawables.man_ready_09_00, Rez.Drawables.man_ready_09_01, Rez.Drawables.man_wake_09_00, Rez.Drawables.man_wake_09_01, Rez.Drawables.man_wake_09_02] as Array<ResourceId>; }
    if (view == 10) { return [Rez.Drawables.man_ready_10_00, Rez.Drawables.man_ready_10_01, Rez.Drawables.man_wake_10_00, Rez.Drawables.man_wake_10_01, Rez.Drawables.man_wake_10_02] as Array<ResourceId>; }
    if (view == 11) { return [Rez.Drawables.man_ready_11_00, Rez.Drawables.man_ready_11_01, Rez.Drawables.man_wake_11_00, Rez.Drawables.man_wake_11_01, Rez.Drawables.man_wake_11_02] as Array<ResourceId>; }
    if (view == 12) { return [Rez.Drawables.man_ready_12_00, Rez.Drawables.man_ready_12_01, Rez.Drawables.man_wake_12_00, Rez.Drawables.man_wake_12_01, Rez.Drawables.man_wake_12_02] as Array<ResourceId>; }
    if (view == 13) { return [Rez.Drawables.man_ready_13_00, Rez.Drawables.man_ready_13_01, Rez.Drawables.man_wake_13_00, Rez.Drawables.man_wake_13_01, Rez.Drawables.man_wake_13_02] as Array<ResourceId>; }
    if (view == 14) { return [Rez.Drawables.man_ready_14_00, Rez.Drawables.man_ready_14_01, Rez.Drawables.man_wake_14_00, Rez.Drawables.man_wake_14_01, Rez.Drawables.man_wake_14_02] as Array<ResourceId>; }
    if (view == 15) { return [Rez.Drawables.man_ready_15_00, Rez.Drawables.man_ready_15_01, Rez.Drawables.man_wake_15_00, Rez.Drawables.man_wake_15_01, Rez.Drawables.man_wake_15_02] as Array<ResourceId>; }
    if (view == 16) { return [Rez.Drawables.man_ready_16_00, Rez.Drawables.man_ready_16_01, Rez.Drawables.man_wake_16_00, Rez.Drawables.man_wake_16_01, Rez.Drawables.man_wake_16_02] as Array<ResourceId>; }
    if (view == 17) { return [Rez.Drawables.man_ready_17_00, Rez.Drawables.man_ready_17_01, Rez.Drawables.man_wake_17_00, Rez.Drawables.man_wake_17_01, Rez.Drawables.man_wake_17_02] as Array<ResourceId>; }
    if (view == 18) { return [Rez.Drawables.man_ready_18_00, Rez.Drawables.man_ready_18_01, Rez.Drawables.man_wake_18_00, Rez.Drawables.man_wake_18_01, Rez.Drawables.man_wake_18_02] as Array<ResourceId>; }
    if (view == 19) { return [Rez.Drawables.man_ready_19_00, Rez.Drawables.man_ready_19_01, Rez.Drawables.man_wake_19_00, Rez.Drawables.man_wake_19_01, Rez.Drawables.man_wake_19_02] as Array<ResourceId>; }
    if (view == 20) { return [Rez.Drawables.man_ready_20_00, Rez.Drawables.man_ready_20_01, Rez.Drawables.man_wake_20_00, Rez.Drawables.man_wake_20_01, Rez.Drawables.man_wake_20_02] as Array<ResourceId>; }
    if (view == 21) { return [Rez.Drawables.man_ready_21_00, Rez.Drawables.man_ready_21_01, Rez.Drawables.man_wake_21_00, Rez.Drawables.man_wake_21_01, Rez.Drawables.man_wake_21_02] as Array<ResourceId>; }
    if (view == 22) { return [Rez.Drawables.man_ready_22_00, Rez.Drawables.man_ready_22_01, Rez.Drawables.man_wake_22_00, Rez.Drawables.man_wake_22_01, Rez.Drawables.man_wake_22_02] as Array<ResourceId>; }
    if (view == 23) { return [Rez.Drawables.man_ready_23_00, Rez.Drawables.man_ready_23_01, Rez.Drawables.man_wake_23_00, Rez.Drawables.man_wake_23_01, Rez.Drawables.man_wake_23_02] as Array<ResourceId>; }
    if (view == 24) { return [Rez.Drawables.man_ready_24_00, Rez.Drawables.man_ready_24_01, Rez.Drawables.man_wake_24_00, Rez.Drawables.man_wake_24_01, Rez.Drawables.man_wake_24_02] as Array<ResourceId>; }
    if (view == 25) { return [Rez.Drawables.man_ready_25_00, Rez.Drawables.man_ready_25_01, Rez.Drawables.man_wake_25_00, Rez.Drawables.man_wake_25_01, Rez.Drawables.man_wake_25_02] as Array<ResourceId>; }
    if (view == 26) { return [Rez.Drawables.man_ready_26_00, Rez.Drawables.man_ready_26_01, Rez.Drawables.man_wake_26_00, Rez.Drawables.man_wake_26_01, Rez.Drawables.man_wake_26_02] as Array<ResourceId>; }
    if (view == 27) { return [Rez.Drawables.man_ready_27_00, Rez.Drawables.man_ready_27_01, Rez.Drawables.man_wake_27_00, Rez.Drawables.man_wake_27_01, Rez.Drawables.man_wake_27_02] as Array<ResourceId>; }
    if (view == 28) { return [Rez.Drawables.man_ready_28_00, Rez.Drawables.man_ready_28_01, Rez.Drawables.man_wake_28_00, Rez.Drawables.man_wake_28_01, Rez.Drawables.man_wake_28_02] as Array<ResourceId>; }
    if (view == 29) { return [Rez.Drawables.man_ready_29_00, Rez.Drawables.man_ready_29_01, Rez.Drawables.man_wake_29_00, Rez.Drawables.man_wake_29_01, Rez.Drawables.man_wake_29_02] as Array<ResourceId>; }
    if (view == 30) { return [Rez.Drawables.man_ready_30_00, Rez.Drawables.man_ready_30_01, Rez.Drawables.man_wake_30_00, Rez.Drawables.man_wake_30_01, Rez.Drawables.man_wake_30_02] as Array<ResourceId>; }
    if (view == 31) { return [Rez.Drawables.man_ready_31_00, Rez.Drawables.man_ready_31_01, Rez.Drawables.man_wake_31_00, Rez.Drawables.man_wake_31_01, Rez.Drawables.man_wake_31_02] as Array<ResourceId>; }
    throw new Lang.InvalidValueException("no side " + view);
}
