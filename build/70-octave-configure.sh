#!/bin/bash
# 70-octave-configure.sh: bootstrap (with the patched gnulib) and cross-configure Octave.
set -e
. "$(dirname "$0")/env.sh"
cd $SRC/octave
[ -x configure ] || ./bootstrap --gnulib-srcdir=$SRC/gnulib
B=$W/build-octave; mkdir -p $B; cd $B
BL="-lopenblas -lpthread -lm"
F="-O2 -mfpu=vfpv3 -mfloat-abi=hard -fstack-clash-protection"
$SRC/octave/configure --build=x86_64-pc-linux-gnu --host=$HOST \
  --prefix=/octave --disable-shared --enable-static --disable-64 --with-pic \
  --enable-threads=posix --disable-openmp --disable-docs --disable-java \
  --disable-readline --disable-hg-id \
  --with-sepchar=";" \
  --without-qt --without-fltk --without-x \
  --without-framework-carbon --without-framework-opengl \
  --without-fontconfig --without-magick \
  --without-hdf5 --without-curl \
  --without-sndfile --without-portaudio \
  --without-bz2 --without-openssl \
  --with-suitesparseconfig="-lsuitesparseconfig" \
  --with-amd="-lamd -lsuitesparseconfig" --with-camd="-lcamd -lsuitesparseconfig" \
  --with-colamd="-lcolamd -lsuitesparseconfig" --with-ccolamd="-lccolamd -lsuitesparseconfig" \
  --with-cholmod="-lcholmod -lccolamd -lcamd -lcolamd -lamd -lsuitesparseconfig $BL" \
  --with-cxsparse="-lcxsparse -lsuitesparseconfig" \
  --with-umfpack="-lumfpack -lcholmod -lccolamd -lcamd -lcolamd -lamd -lsuitesparseconfig $BL" \
  --with-klu="-lklu -lbtf -lamd -lcolamd -lsuitesparseconfig" \
  --with-spqr="-lspqr -lcholmod -lccolamd -lcamd -lcolamd -lamd -lsuitesparseconfig $BL" \
  --with-sundials_core="-lsundials_core" \
  --with-sundials_nvecserial="-lsundials_nvecserial -lsundials_core" \
  --with-sundials_ida="-lsundials_ida -lsundials_core" \
  --with-sundials_sunlinsolklu="-lsundials_sunlinsolklu -lsundials_sunmatrixsparse -lsundials_core -lklu -lbtf -lamd -lcolamd -lsuitesparseconfig" \
  --with-blas="-lopenblas -lpthread" --with-lapack="-lopenblas -lpthread" \
  --with-qrupdate="-lqrupdate -lopenblas -lpthread" \
  --with-pcre2-includedir=$SYS/include --with-pcre2-libdir=$SYS/lib \
  CC=$CC CXX=$CXX F77=$FC CFLAGS="$F" CXXFLAGS="$F" FFLAGS="$F" \
  ac_cv_func_link=yes ac_cv_func_FT_Reference_Face=yes \
  ac_cv_func_fdopendir=yes gl_cv_func_fdopendir_works=yes ac_cv_func_statvfs=yes \
  CPPFLAGS="-I$SYS/include -I$SYS/include/suitesparse -I$RISCOS_DEVKIT/include" \
  LDFLAGS="-L$SYS/lib"
# gl2ps's link test can't pass (its GL calls come from EGL at run time), so
# say it's there; 80-octave-build.sh links -lgl2ps.
sed -i 's#/\* \#undef HAVE_GL2PS_H \*/#\#define HAVE_GL2PS_H 1#; s#/\* \#undef HAVE_GL2PSLINEJOIN \*/#\#define HAVE_GL2PSLINEJOIN 1#' config.h
# RapidJSON (jsonencode/jsondecode) is header-only, in $SYS/include
# (66-rapidjson.sh); make sure configure's result says so.
sed -i 's#/\* \#undef HAVE_RAPIDJSON \*/#\#define HAVE_RAPIDJSON 1#; s#/\* \#undef HAVE_RAPIDJSON_PRETTYWRITER \*/#\#define HAVE_RAPIDJSON_PRETTYWRITER 1#' config.h
# HDF5, libsndfile, PortAudio and libcurl are static in $SYS (67-hdf5-audio-
# curl.sh), and Java goes through libjdklink (68-jdklink.sh); they need extra libraries configure's link tests don't add, so
# they're configured out above and switched on here; 80-octave-build.sh
# links them.  (HAVE_HDF5_INT2FLOAT_CONVERSIONS stays off: Octave 11.3.0's
# ov-flt-cx-mat.cc doesn't compile with it.)
for d in CURL CURL_CURL_H HDF5 HDF5_18 HDF5_H HDF5_UTF8 PORTAUDIO PORTAUDIO_H SNDFILE SNDFILE_H JAVA; do
  sed -i "s#/\* \#undef HAVE_$d \*/#\#define HAVE_$d 1#" config.h
done
echo "configured in $B"
