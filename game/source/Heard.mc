// Written by art/sounds.ts.
import Toybox.Audio;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

const CUE_MS = [68, 1231, 591, 460, 297, 204, 500, 538, 1100, 600, 705, 1000, 1312, 906, 1175, 1976, 1705, 1360, 2000, 534, 806, 934, 2441, 1080, 764, 462, 700, 816, 522, 393, 520, 740, 800, 695, 500, 900] as Array<Number>;
const BED_MS = 15000;

// The app's own sounds, from CUE_MORE on.
function moreCues() as Array<ResourceId> {
    return [Rez.Audios.Drip, Rez.Audios.Falls, Rez.Audios.Heart, Rez.Audios.Stomp, Rez.Audios.Servo, Rez.Audios.Breath, Rez.Audios.Gasp, Rez.Audios.Rub, Rez.Audios.Arc, Rez.Audios.Rivets, Rez.Audios.Flare, Rez.Audios.Link, Rez.Audios.Through, Rez.Audios.Struck, Rez.Audios.Slain, Rez.Audios.Riddled, Rez.Audios.Fried, Rez.Audios.Sticks, Rez.Audios.Linked] as Array<ResourceId>;
}

// Other takes of a sound, after its CUE_ number.
function otherTakes() as Array<Array<Number or ResourceId> > {
    return [[2, Rez.Audios.Spit2], [3, Rez.Audios.Shot2, Rez.Audios.Shot3], [4, Rez.Audios.Pain2, Rez.Audios.Pain3], [8, Rez.Audios.Kill2], [9, Rez.Audios.Hurt2], [14, Rez.Audios.Boom2], [17, Rez.Audios.Drip2], [20, Rez.Audios.Stomp2], [22, Rez.Audios.Breath2], [25, Rez.Audios.Arc2], [26, Rez.Audios.Rivets2], [30, Rez.Audios.Struck2], [31, Rez.Audios.Slain2]] as Array<Array<Number or ResourceId> >;
}

// What each level sounds like while nothing happens.
function beds() as Array<ResourceId> {
    return [Rez.Audios.Silence, Rez.Audios.Bedgarden, Rez.Audios.Beddrain, Rez.Audios.Bedwater, Rez.Audios.Bedtram, Rez.Audios.Bedloop, Rez.Audios.Bedstardeck, Rez.Audios.Bedbreach, Rez.Audios.Bedoutside, Rez.Audios.Bedcold, Rez.Audios.Bedcold, Rez.Audios.Bedreactor, Rez.Audios.Silence, Rez.Audios.Bedreactor] as Array<ResourceId>;
}

class Heard extends Sound {
    private var mCue as Number = CUE_NONE;
    private var mUntil as Number = 0;

    private var mTakes as Array<Array<Audio.AudioResource>?> = new [CUE_MS.size()] as Array<Array<Audio.AudioResource>?>;
    private var mTurn as Number = 0;

    function initialize() {
        Sound.initialize();
        if (!plays()) { return; }
        var others = otherTakes();
        for (var i = 0; i < others.size(); i++) {
            var cue = others[i][0] as Number;
            var takes = [Sound.clip(cue)] as Array<Audio.AudioResource>;
            for (var j = 1; j < others[i].size(); j++) { takes.add(WatchUi.loadResource(others[i][j] as ResourceId) as Audio.AudioResource); }
            mTakes[cue] = takes;
        }
    }

    protected function clip(cue as Number) as Audio.AudioResource {
        var takes = mTakes[cue];
        if (takes == null) { return Sound.clip(cue); }
        mTurn = (mTurn + 1) % 6;
        return takes[mTurn % takes.size()];
    }

    // Starting the clip that plays would stop it.
    function play(cue as Number) as Void {
        var now = System.getTimer();
        if (cue == mCue && now < mUntil && mTakes[cue] == null) { return; }
        mCue = cue;
        mUntil = now + lasts(cue);
        Sound.play(cue);
    }

    protected function quietLasts() as Number {
        return BED_MS;
    }

    protected function lasts(cue as Number) as Number {
        return CUE_MS[cue];
    }
}
