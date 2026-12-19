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

# The Forge package loader (not in module.mk), with libinterp's flags.
S=$SRC/octave
$CXX -std=gnu++17 -fPIC -fvisibility=hidden -O2 -mfpu=vfpv3 -mfloat-abi=hard \
  -fstack-clash-protection -DHAVE_CONFIG_H -DOCTINTERP_DLL \
  -I. -Ilibinterp -Ilibinterp/corefcn -Ilibinterp/parse-tree -Iliboctave \
  -Iliboctave/numeric -Iliboctave/operators -I$S -I$S/libinterp \
  -I$S/libinterp/corefcn -I$S/libinterp/octave-value -I$S/libinterp/operators \
  -I$S/libinterp/parse-tree -I$S/libinterp/template-inst -I$S/liboctave \
  -I$S/liboctave/array -I$S/liboctave/numeric -I$S/liboctave/operators \
  -I$S/liboctave/system -I$S/liboctave/util -I$S/liboctave/wrappers \
  -I$SYS/include -I$SYS/include/suitesparse \
  -c -o libinterp/corefcn/riscos-forge-load.o $S/libinterp/corefcn/riscos-forge-load.cc

D=$RISCOS_DEVKIT
# Octave's own libraries are exported (-rdynamic, not in --exclude-libs),
# and libstdc++ and libgfortran are linked whole, so Forge packages'
# ForgeCode finds everything it needs in any build of this Octave version.
LSTD=$($CXX -print-file-name=libstdc++.a); LGF=$($CXX -print-file-name=libgfortran.a)
EXCL=libgnu.a:libgl2ps.a:libfftw3.a:libfftw3f.a:libfftw3_threads.a:libfftw3f_threads.a:libglpk.a:libqhull_r.a:libz.a:libarpack.a:libqrupdate.a:libpcre2-8.a:libfreetype.a:libsundials_sunlinsolklu.a:libsundials_ida.a:libsundials_nvecserial.a:libsundials_sunmatrixsparse.a:libsundials_core.a:libumfpack.a:libspqr.a:libcholmod.a:libklu.a:libbtf.a:libccolamd.a:libcamd.a:libcolamd.a:libamd.a:libcxsparse.a:libsuitesparseconfig.a:libpng16.a:libhdf5.a:libsndfile.a:libportaudio.a:libcurl.a
$CXX -std=gnu++17 -fPIC -fvisibility=hidden \
  -O2 -mfpu=vfpv3 -mfloat-abi=hard -fstack-clash-protection \
  -o src/octave-cli -rdynamic -Wl,--exclude-libs,$EXCL \
  -Wl,-rpath-link=$RISCOS_TOOLCHAIN/$HOST/lib/mixed-stubs \
  -Wl,--whole-archive $LSTD $LGF -Wl,--no-whole-archive \
  -Wl,--wrap=__gnu_Unwind_Find_exidx libinterp/corefcn/riscos-forge-load.o \
  src/octave_cli-main-cli.o src/octave_cli-octave-build-info.o \
  -L$SYS/lib libmex/.libs/liboctmex.a \
  libinterp/.libs/liboctinterp.a libinterp/.libs/liboctinterp.a -lgl2ps -lglpk -lqhull_r \
  liboctave/.libs/liboctave.a -lz liboctave/.libs/liboctave.a \
  -lhdf5 -lsndfile -lportaudio -lcurl \
  -lsundials_sunlinsolklu -lsundials_ida -lsundials_nvecserial -lsundials_sunmatrixsparse \
  -lsundials_core -lumfpack -lspqr -lcholmod -lklu -lbtf -lccolamd -lcamd -lcolamd -lamd \
  -lcxsparse -lsuitesparseconfig -larpack -lqrupdate \
  -lfftw3_threads -lfftw3 -lfftw3f_threads -lfftw3f \
  -L$W/out/lib -l:libopenblas.so.0 \
  -Wl,--no-as-needed $W/out/lib/libjdklink.so $(riscos-mixed-exports $W/out/lib/libjdklink.so) \
  -L$D/lib/shared -l:libEGL.so.1 -l:libGLU.so.1 -l:libMesaGPU.so.1 -Wl,-rpath-link=$D/lib/shared \
  -lpcre2-8 -ldl -lgfortran libgnu/.libs/libgnu.a -lfreetype -lpng16 -lz -lpthread -lm -pthread
mkdir -p $W/out
$HOST-strip -o $W/out/octave src/octave-cli
# The names it exports (with OpenBLAS's), for 85-forge.sh.
{ $HOST-readelf --dyn-syms -W src/octave-cli; $HOST-readelf --dyn-syms -W $W/out/lib/libopenblas.so.0; } |
  awk '$7 != "UND" && NF >= 8 { sub(/@.*/, "", $8); print $8 }' | sort -u > $W/out/exports.txt
ls -l $W/out/octave
