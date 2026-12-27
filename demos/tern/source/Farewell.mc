// Written by art/hand.py.
import Toybox.Lang;

// How wide the view was that the poses are measured in, in pixels.
const FILMED = 466.0;
// How much farther off, or nearer, each pose is than the one before.
const TERN_GROWS = 1.085;
const SHIP_NEARS = 1.098;
function ternPoses() as Array<ResourceId> {
    return [Rez.Drawables.FarTern0, Rez.Drawables.FarTern1, Rez.Drawables.FarTern2, Rez.Drawables.FarTern3, Rez.Drawables.FarTern4, Rez.Drawables.FarTern5, Rez.Drawables.FarTern6, Rez.Drawables.FarTern7, Rez.Drawables.FarTern8, Rez.Drawables.FarTern9, Rez.Drawables.FarTern10, Rez.Drawables.FarTern11, Rez.Drawables.FarTern12, Rez.Drawables.FarTern13, Rez.Drawables.FarTern14, Rez.Drawables.FarTern15, Rez.Drawables.FarTern16, Rez.Drawables.FarTern17, Rez.Drawables.FarTern18, Rez.Drawables.FarTern19, Rez.Drawables.FarTern20, Rez.Drawables.FarTern21, Rez.Drawables.FarTern22, Rez.Drawables.FarTern23, Rez.Drawables.FarTern24, Rez.Drawables.FarTern25, Rez.Drawables.FarTern26, Rez.Drawables.FarTern27, Rez.Drawables.FarTern28, Rez.Drawables.FarTern29] as Array<ResourceId>;
}

function shipPoses() as Array<ResourceId> {
    return [Rez.Drawables.FarShip0, Rez.Drawables.FarShip1, Rez.Drawables.FarShip2, Rez.Drawables.FarShip3, Rez.Drawables.FarShip4, Rez.Drawables.FarShip5, Rez.Drawables.FarShip6, Rez.Drawables.FarShip7, Rez.Drawables.FarShip8, Rez.Drawables.FarShip9, Rez.Drawables.FarShip10, Rez.Drawables.FarShip11, Rez.Drawables.FarShip12, Rez.Drawables.FarShip13, Rez.Drawables.FarShip14, Rez.Drawables.FarShip15, Rez.Drawables.FarShip16, Rez.Drawables.FarShip17, Rez.Drawables.FarShip18, Rez.Drawables.FarShip19, Rez.Drawables.FarShip20, Rez.Drawables.FarShip21, Rez.Drawables.FarShip22, Rez.Drawables.FarShip23] as Array<ResourceId>;
}
