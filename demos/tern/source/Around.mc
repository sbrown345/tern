// Written by art/cast/around_sheets.py.
import Toybox.Lang;

const AROUND_HEAD = 0;
const AROUND_CLAW = 1;

function aroundData() as Array<ResourceId> {
    return [Rez.JsonData.Around_head, Rez.JsonData.Around_claw] as Array<ResourceId>;
}

function aroundPictures(which as Number) as Array<ResourceId> {
    return which == 0 ? [Rez.Drawables.head0_00, Rez.Drawables.head0_01, Rez.Drawables.head0_02, Rez.Drawables.head0_03, Rez.Drawables.head0_04, Rez.Drawables.head0_05, Rez.Drawables.head0_06, Rez.Drawables.head0_07, Rez.Drawables.head0_08, Rez.Drawables.head0_09, Rez.Drawables.head0_10, Rez.Drawables.head0_11, Rez.Drawables.head0_12, Rez.Drawables.head1_00, Rez.Drawables.head1_01, Rez.Drawables.head1_02, Rez.Drawables.head1_03, Rez.Drawables.head1_04, Rez.Drawables.head1_05, Rez.Drawables.head1_06, Rez.Drawables.head1_07, Rez.Drawables.head1_08, Rez.Drawables.head1_09, Rez.Drawables.head1_10, Rez.Drawables.head1_11, Rez.Drawables.head1_12, Rez.Drawables.head2_00, Rez.Drawables.head2_01, Rez.Drawables.head2_02, Rez.Drawables.head2_03, Rez.Drawables.head2_04, Rez.Drawables.head2_05, Rez.Drawables.head2_06, Rez.Drawables.head2_07, Rez.Drawables.head2_08, Rez.Drawables.head2_09, Rez.Drawables.head2_10, Rez.Drawables.head2_11, Rez.Drawables.head2_12, Rez.Drawables.head3_00, Rez.Drawables.head3_01, Rez.Drawables.head3_02, Rez.Drawables.head3_03, Rez.Drawables.head3_04, Rez.Drawables.head3_05, Rez.Drawables.head3_06, Rez.Drawables.head3_07, Rez.Drawables.head3_08, Rez.Drawables.head3_09, Rez.Drawables.head3_10, Rez.Drawables.head3_11, Rez.Drawables.head3_12] as Array<ResourceId>
        : [Rez.Drawables.claw0_00, Rez.Drawables.claw0_01, Rez.Drawables.claw0_02, Rez.Drawables.claw0_03, Rez.Drawables.claw0_04, Rez.Drawables.claw0_05, Rez.Drawables.claw0_06, Rez.Drawables.claw0_07, Rez.Drawables.claw0_08, Rez.Drawables.claw0_09, Rez.Drawables.claw0_10, Rez.Drawables.claw0_11, Rez.Drawables.claw0_12, Rez.Drawables.claw1_00, Rez.Drawables.claw1_01, Rez.Drawables.claw1_02, Rez.Drawables.claw1_03, Rez.Drawables.claw1_04, Rez.Drawables.claw1_05, Rez.Drawables.claw1_06, Rez.Drawables.claw1_07, Rez.Drawables.claw1_08, Rez.Drawables.claw1_09, Rez.Drawables.claw1_10, Rez.Drawables.claw1_11, Rez.Drawables.claw1_12, Rez.Drawables.claw2_00, Rez.Drawables.claw2_01, Rez.Drawables.claw2_02, Rez.Drawables.claw2_03, Rez.Drawables.claw2_04, Rez.Drawables.claw2_05, Rez.Drawables.claw2_06, Rez.Drawables.claw2_07, Rez.Drawables.claw2_08, Rez.Drawables.claw2_09, Rez.Drawables.claw2_10, Rez.Drawables.claw2_11, Rez.Drawables.claw2_12] as Array<ResourceId>;
}
