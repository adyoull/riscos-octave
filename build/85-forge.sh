#!/bin/bash
# 85-forge.sh: the Octave Forge packages, as the Forge folder that goes
# beside !Octave.  Each package folder gets its m-files and packinfo (as
# pkg install would lay them out) and ForgeCode, its compiled functions as
# one ELF relocatable object, which Octave loads itself on pkg load.
# Needs 80-octave-build.sh (the build tree and $W/out/exports.txt).
set -e
. "$(dirname "$0")/env.sh"
F=$W/forge; rm -rf $F; mkdir -p $F
export FORGE_SRC=$SRC/forge FORGE_INC=$F/include
# Octave's headers, as an installed Octave has them.
$REPO/forge/make-include.sh $SRC/octave $W/build-octave $FORGE_INC
# Compile: one ld -r object per package in $F/obj.
python3 $REPO/forge/build_forge.py $F/obj
# Lay out the packages, then add each one's ForgeCode: the object plus
# whatever it needs that Octave doesn't export (libgcc helpers), stamped
# with Octave's API version.
python3 $REPO/forge/install_pkgs.py $W/out/Forge
for d in $W/out/Forge/*/; do
  n=$(basename $d)
  python3 $REPO/forge/forge_link.py $F/obj/$n.o $W/out/exports.txt $d/ForgeCode $F/obj/merge.ld
done
du -sh $W/out/Forge
