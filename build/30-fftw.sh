#!/bin/bash
# 30-fftw.sh: FFTW 3.3.10, double and single precision (single with NEON), threads.
set -e
. "$(dirname "$0")/env.sh"
F="-O2 -mfloat-abi=hard -fstack-clash-protection -fPIC"
for kind in double single; do
  B=$W/build-fftw-$kind; rm -rf $B; mkdir -p $B; cd $B
  extra=""; fpu="-mfpu=vfpv3"
  [ $kind = single ] && { extra="--enable-single --enable-neon"; fpu="-mfpu=neon"; }
  $SRC/fftw-3.3.10/configure --build=x86_64-pc-linux-gnu --host=$HOST --prefix=$SYS \
    --enable-static --disable-shared --enable-threads --disable-fortran --disable-doc \
    $extra CFLAGS="$F $fpu"
  make -j2 && make install
done
echo "FFTW done"
