#!/bin/bash
# 80-octave-build.sh: build Octave's libraries and link octave-cli as a mixed
# program (static, except libopenblas.so.0 and the Mesa devkit's EGL/GLU/MesaGPU).
set -e
. "$(dirname "$0")/env.sh"
B=$W/build-octave; cd $B
J=-j"$(nproc)"
# Generated sources first, then only what octave-cli needs (the full "make"
# also tries to build programs that are not used on RISC OS).
printf 'print-built-sources:\n\t@echo $(BUILT_SOURCES)\n' > /tmp/riscos-bs.mk
make $(make -s -f Makefile -f /tmp/riscos-bs.mk print-built-sources)
make $J liboctave/liboctave.la libinterp/liboctinterp.la libmex/liboctmex.la \
  src/octave_cli-main-cli.o src/octave_cli-octave-build-info.o

D=$RISCOS_DEVKIT
EXCL=liboctinterp.a:liboctmex.a:libgnu.a:libgl2ps.a:libfftw3.a:libfftw3f.a:libfftw3_threads.a:libfftw3f_threads.a:libglpk.a:libqhull_r.a:libz.a:libarpack.a:libqrupdate.a:libpcre2-8.a:libfreetype.a:libsundials_sunlinsolklu.a:libsundials_ida.a:libsundials_nvecserial.a:libsundials_sunmatrixsparse.a:libsundials_core.a:libumfpack.a:libspqr.a:libcholmod.a:libklu.a:libbtf.a:libccolamd.a:libcamd.a:libcolamd.a:libamd.a:libcxsparse.a:libsuitesparseconfig.a:libpng16.a
$CXX -std=gnu++17 -fPIC -fvisibility=hidden \
  -O2 -mfpu=vfpv3 -mfloat-abi=hard -fstack-clash-protection \
  -o src/octave-cli -rdynamic -Wl,--exclude-libs,$EXCL \
  -Wl,-rpath-link=$RISCOS_TOOLCHAIN/$HOST/lib/mixed-stubs \
  src/octave_cli-main-cli.o src/octave_cli-octave-build-info.o \
  -L$SYS/lib libmex/.libs/liboctmex.a \
  libinterp/.libs/liboctinterp.a libinterp/.libs/liboctinterp.a -lgl2ps -lglpk -lqhull_r \
  liboctave/.libs/liboctave.a -lz liboctave/.libs/liboctave.a \
  -lsundials_sunlinsolklu -lsundials_ida -lsundials_nvecserial -lsundials_sunmatrixsparse \
  -lsundials_core -lumfpack -lspqr -lcholmod -lklu -lbtf -lccolamd -lcamd -lcolamd -lamd \
  -lcxsparse -lsuitesparseconfig -larpack -lqrupdate \
  -lfftw3_threads -lfftw3 -lfftw3f_threads -lfftw3f \
  -L$W/out/lib -l:libopenblas.so.0 \
  -L$D/lib/shared -l:libEGL.so.1 -l:libGLU.so.1 -l:libMesaGPU.so.1 -Wl,-rpath-link=$D/lib/shared \
  -lpcre2-8 -ldl -lgfortran libgnu/.libs/libgnu.a -lfreetype -lpng16 -lz -lpthread -lm -pthread
mkdir -p $W/out
$HOST-strip -o $W/out/octave src/octave-cli
ls -l $W/out/octave
