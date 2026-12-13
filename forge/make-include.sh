#!/bin/bash
# make-include.sh OCTAVE_SRC OCTAVE_BUILD OUT
# A flat copy of Octave's headers (source tree and generated ones), as an
# installed Octave would have in include/octave, for compiling packages.
set -e
S=$1; B=$2; O=$3/octave
rm -rf "$3"; mkdir -p "$O"
for t in "$S" "$B"; do
  find "$t/liboctave" "$t/libinterp" -name '*.h' -exec cp {} "$O"/ \;
done
cp "$B"/octave-config.h "$B"/oct-conf-post-public.h "$B"/oct-conf-post-private.h "$O"/
# Template sources that headers include.
cp "$S"/liboctave/operators/mx-inlines.cc "$S"/liboctave/array/MSparse.cc \
   "$S"/liboctave/numeric/bsxfun-defs.cc "$O"/
