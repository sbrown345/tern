// Written by art/hand.py.
import Toybox.Lang;

enum { HEAD_BOLTS, HEAD_CHARGES, HEAD_SPENT, HEAD_ARC, HEAD_RIVETS, HEAD_FLARES, HEAD_LINKBLUE, HEAD_LINKORANGE }
// The pictures: each head, what shines on each, and the rest of the gun.
const HELD_LIT = 8;
const HELD_BODY = 16;
// From the gun's place on the screen to the left and top of each picture, and to where each head's shots leave it.
const HELD_AT = [[-47, -58], [-50, -70], [-50, -70], [-71, -88], [-100, -31], [-54, -80], [-72, -92], [-72, -92], [-25, -36], [-38, -46], [0, 0], [-71, -88], [-61, -17], [-29, -79], [-58, -76], [-57, -76], [-25, 48]] as Array<Array<Number> >;
const MUZZLES = [[3, -13], [3, -9], [3, -9], [1, -15], [6, -7], [6, -12], [0, -22], [0, -22]] as Array<Array<Number> >;
const ARC_TIPS = [[2, -79], [-63, -33], [66, -35]] as Array<Array<Number> >;
const BARRELS = [[-52, -5], [-23, -6], [6, -7], [35, -8], [63, -9]] as Array<Array<Number> >;
// How far down its picture the planet's edge is at its middle, of 1.
const PLANET_TOP = 0.228;
// The night outside, among the parts of a wall.
const SPACE_PART = 6;

function heldPictures() as Array<ResourceId?> {
    return [Rez.Drawables.Heldbolts, Rez.Drawables.Heldcharges, Rez.Drawables.Heldspent, Rez.Drawables.Heldarc, Rez.Drawables.Heldrivets, Rez.Drawables.Heldflares, Rez.Drawables.Heldlinkblue, Rez.Drawables.Heldlinkorange, Rez.Drawables.HeldboltsLit, Rez.Drawables.HeldchargesLit, null, Rez.Drawables.HeldarcLit, Rez.Drawables.HeldrivetsLit, Rez.Drawables.HeldflaresLit, Rez.Drawables.HeldlinkblueLit, Rez.Drawables.HeldlinkorangeLit, Rez.Drawables.Heldbody] as Array<ResourceId?>;
}
