#!/bin/sh
# Takes every picture that sheets.py needs. CAST_CPU=1 leaves the graphics card alone, as does a card that is out of memory.
set -e
cd "$(dirname "$0")"
BLENDER="${BLENDER:-blender}"
shoot() {
    "$BLENDER" -b --factory-startup --python-exit-code 1 --python render.py -- "$@" ||
        CAST_CPU=1 "$BLENDER" -b --factory-startup --python-exit-code 1 --python render.py -- "$@"
}
ALL=0,1,2,3,4,5,6,7,8
shoot keeper bowed $ALL body,arm,lamp
shoot keeper up,block $ALL arm,lamp
shoot keeper stunned $ALL arm
shoot keeper lever 0,1,2,3,4 arm,lamp
shoot flyer idle,attack $ALL all,lamp
shoot flyer idle 0.5,1.5,2.5,3.5,4.5,5.5,6.5,7.5 all,lamp
shoot flyer aim 0,0.5,1,1.5,2 all,lamp
shoot flyer attack 0.5,1.5 all,lamp
shoot flyer asleep,down 0,2,4,6,8 all
HALVES=0,0.5,1,1.5,2,2.5,3,3.5,4,4.5,5,5.5,6,6.5,7,7.5,8
shoot heavy roll $HALVES all,lamp
shoot heavy rolled $HALVES all
shoot heavy warn,strike 0,0.5,1,1.5,2 all,lamp
