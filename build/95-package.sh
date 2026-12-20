#!/bin/bash
# 95-package.sh: assemble the Octave folder (!Octave, and Forge beside it
# with the Octave Forge packages) and zip it with RISC OS filetypes.
set -e
. "$(dirname "$0")/env.sh"
V=${1:-11.3.0-riscos11}
P=$W/out/package; O=$P/Octave; A=$O/'!Octave'
rm -rf $P; mkdir -p $A/lib
cp -r $REPO/app/'!Octave'/. $A/
cp $W/out/octave $A/octave,e1f
# OctRun: *Octave NAME/m runs a script in the Octave that's running.
$CC -O2 -Wall -static -o $W/out/octrun $REPO/tools/octrun/octrun.c
$HOST-strip -o $A/OctRun,e1f $W/out/octrun
cp $W/out/lib/libopenblas.so.0 $A/lib/libopenblas.so.0,e1f
$HOST-strip -o $A/lib/libjdklink.so,e1f $W/out/lib/libjdklink.so
cp -r $W/out/share $A/share
# Java: octave.jar and the default options (java.opts: -Xmx256m)
cp $W/out/octave.jar $A/share/octave/11.3.0/m/java/octave.jar,a91
printf -- '-Xmx256m\n' > $A/share/octave/11.3.0/m/java/java.opts,fff
cp -r $W/out/Forge $O/Forge
# A package's compiled code is data (Octave loads it).
for f in $O/Forge/*/ForgeCode; do mv "$f" "$f,ffd"; done
# Every other file in share and Forge is text or data: type it Text (fff)
# unless it has a type.
find $A/share $O/Forge -type f ! -name '*,???' -exec mv {} {},fff \;
# Octave's class folders are named @x.  SparkFS would unpack @x as =x, but
# UnixLib stores @ as _ and Octave on RISC OS reads _x back as @x, so the
# zip must hold them as _x.
find $A/share $O/Forge -depth -type d -name '@*' | while read d; do
  mv "$d" "$(dirname "$d")/_$(basename "$d" | cut -c2-)"
done
cd $P
python3 $RISCOS_DEVKIT/bin/mkrozip.py $W/out/Octave-$V.zip Octave
ls -l $W/out/Octave-$V.zip
