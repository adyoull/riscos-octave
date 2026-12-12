#!/bin/bash
# 95-package.sh: assemble !Octave and zip it with RISC OS filetypes.
set -e
. "$(dirname "$0")/env.sh"
V=${1:-11.3.0-riscos3}
P=$W/out/package; A=$P/'!Octave'
rm -rf $P; mkdir -p $A/lib
cp -r $REPO/app/'!Octave'/. $A/
cp $W/out/octave $A/octave,e1f
cp $W/out/lib/libopenblas.so.0 $A/lib/libopenblas.so.0,e1f
cp -r $W/out/share $A/share
# Every file in share is text or data: type it Text (fff) unless it has a type.
find $A/share -type f ! -name '*,???' -exec mv {} {},fff \;
# Octave's class folders are named @x.  SparkFS would unpack @x as =x, but
# UnixLib stores @ as _ and Octave on RISC OS reads _x back as @x, so the
# zip must hold them as _x.
find $A/share -depth -type d -name '@*' | while read d; do
  mv "$d" "$(dirname "$d")/_$(basename "$d" | cut -c2-)"
done
cd $P
python3 $RISCOS_DEVKIT/bin/mkrozip.py $W/out/Octave-$V.zip '!Octave'
ls -l $W/out/Octave-$V.zip
