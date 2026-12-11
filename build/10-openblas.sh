#!/bin/bash
# 10-openblas.sh: OpenBLAS 0.3.34 (ARMv7, threaded, LAPACK in C).
# The static archive goes in the sysroot (configure checks and the other
# libraries link against it); libopenblas.so.0 is what Octave loads at run
# time, from !Octave.lib.
set -e
. "$(dirname "$0")/env.sh"
cd "$SRC/OpenBLAS"
make -j"$(nproc)" TARGET=ARMV7 BINARY=32 HOSTCC=gcc CC=$CC AR=$AR RANLIB=$RANLIB \
  NOFORTRAN=1 C_LAPACK=1 USE_THREAD=1 NUM_THREADS=8 USE_OPENMP=0 USE_TLS=0 \
  NO_AFFINITY=1 NO_SHARED=1 NO_CBLAS=0 DYNAMIC_ARCH=0 \
  COMMON_OPT="-O2 -mcpu=generic-armv7-a -mtune=cortex-a72 -mfloat-abi=hard -fstack-clash-protection"
cp libopenblas.a "$SYS/lib/libopenblas.a"
cp cblas.h openblas_config.h "$SYS/include/" 2>/dev/null || cp cblas.h "$SYS/include/"
# The shared library: -Bsymbolic-functions so its own constructor and
# destructor run under ld-riscos.
mkdir -p "$W/out/lib"
$CC -shared -nodefaultlibs -Wl,-Bsymbolic-functions -Wl,-soname,libopenblas.so.0 \
  -o "$W/out/lib/libopenblas.so.0" \
  -Wl,--whole-archive libopenblas.a -Wl,--no-whole-archive -lgcc
$HOST-strip "$W/out/lib/libopenblas.so.0"
echo "OpenBLAS done"
