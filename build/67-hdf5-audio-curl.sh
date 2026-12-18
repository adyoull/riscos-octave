#!/bin/bash
# 67-hdf5-audio-curl.sh: HDF5 1.14.6 (save -hdf5, MATLAB v7.3 .mat files),
# libsndfile 1.2.2 (audioread/audiowrite), PortAudio 19.7.0 with its OSS
# host API on UnixLib's /dev/dsp (sound, audioplayer) and libcurl 8.11.1
# with the port's AcornSSL TLS backend (urlread, urlwrite, webread, webwrite over
# https).  All static, into the sysroot.  Needs zlib (20-deps.sh) and
# UnixLib 5.0.3.14 or later (HDF5 uses feupdateenv).
set -e
. "$(dirname "$0")/env.sh"
B=$W/build-deps; mkdir -p $B
CM=(-G Ninja -DCMAKE_TOOLCHAIN_FILE=$CMAKE_TOOLCHAIN -DCMAKE_INSTALL_PREFIX=$SYS
    -DBUILD_SHARED_LIBS=OFF -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DCMAKE_BUILD_TYPE=Release
    "-DCMAKE_C_FLAGS=$FL" "-DCMAKE_CXX_FLAGS=$FL" -DCMAKE_PREFIX_PATH=$SYS "-DCMAKE_FIND_ROOT_PATH=$SYS")
ZL=(-DZLIB_LIBRARY=$SYS/lib/libz.a -DZLIB_INCLUDE_DIR=$SYS/include)

echo "== libsndfile"
rm -rf $B/sndfile && mkdir -p $B/sndfile && cd $B/sndfile
# HAVE_SSIZE_T: UnixLib has ssize_t; without this libsndfile defines its own.
cmake -S $SRC/libsndfile -B . "${CM[@]}" -DBUILD_PROGRAMS=OFF -DBUILD_EXAMPLES=OFF \
  -DBUILD_TESTING=OFF -DENABLE_EXTERNAL_LIBS=OFF -DENABLE_MPEG=OFF -DENABLE_CPACK=OFF \
  -DINSTALL_MANPAGES=OFF -DENABLE_PACKAGE_CONFIG=ON -DHAVE_SSIZE_T=1
ninja && ninja install

echo "== PortAudio (OSS)"
# v19.7.0's CMake has no OSS host API: build the library by hand.
rm -rf $B/portaudio && mkdir -p $B/portaudio && cd $B/portaudio
P=$SRC/portaudio/src
for f in $P/common/*.c $P/os/unix/pa_unix_hostapis.c $P/os/unix/pa_unix_util.c \
         $P/hostapi/oss/pa_unix_oss.c; do
  $CC $FL -DPA_USE_OSS=1 -DHAVE_SYS_SOUNDCARD_H=1 -DPA_LITTLE_ENDIAN -DNDEBUG \
    -I$SRC/portaudio/include -I$P/common -I$P/os/unix -c $f -o $(basename $f .c).o
done
rm -f libportaudio.a && $AR rcs libportaudio.a *.o
cp libportaudio.a $SYS/lib/ && cp $SRC/portaudio/include/portaudio.h $SYS/include/
mkdir -p $SYS/lib/pkgconfig
printf 'prefix=%s\nlibdir=${prefix}/lib\nincludedir=${prefix}/include\n\nName: PortAudio\nDescription: Portable audio I/O\nVersion: 19\nLibs: -L${libdir} -lportaudio -lpthread\nCflags: -I${includedir}\n' \
  $SYS > $SYS/lib/pkgconfig/portaudio-2.0.pc

echo "== libcurl (AcornSSL)"
rm -rf $B/curl && mkdir -p $B/curl && cd $B/curl
# TLS through the AcornSSL module (lib/vtls/acornssl.c, from
# patches/curl/curl-8.11.1-acornssl.patch); AcornSSL checks certificates
# itself, so no CA bundle.
cmake -S $SRC/curl -B . "${CM[@]}" "-DCMAKE_C_FLAGS=$FL -DUSE_ACORNSSL" -DCURL_ENABLE_SSL=OFF \
  -DBUILD_CURL_EXE=OFF -DBUILD_TESTING=OFF -DBUILD_LIBCURL_DOCS=OFF -DBUILD_MISC_DOCS=OFF \
  -DENABLE_CURL_MANUAL=OFF -DCURL_USE_MBEDTLS=OFF -DCURL_USE_OPENSSL=OFF -DCURL_USE_LIBPSL=OFF \
  -DCURL_USE_LIBSSH2=OFF -DUSE_LIBIDN2=OFF -DUSE_NGHTTP2=OFF -DCURL_BROTLI=OFF -DCURL_ZSTD=OFF \
  -DCURL_ZLIB=ON "${ZL[@]}" -DENABLE_THREADED_RESOLVER=OFF -DENABLE_IPV6=OFF \
  -DCURL_DISABLE_LDAP=ON -DHTTP_ONLY=OFF -DCURL_CA_BUNDLE=none -DCURL_CA_PATH=none
ninja && ninja install

echo "== HDF5"
rm -rf $B/hdf5 && mkdir -p $B/hdf5 && cd $B/hdf5
cmake -S $SRC/hdf5 -B . "${CM[@]}" -DBUILD_TESTING=OFF -DHDF5_BUILD_TOOLS=OFF \
  -DHDF5_BUILD_UTILS=OFF -DHDF5_BUILD_EXAMPLES=OFF -DHDF5_BUILD_FORTRAN=OFF \
  -DHDF5_BUILD_CPP_LIB=OFF -DHDF5_BUILD_JAVA=OFF -DHDF5_BUILD_HL_LIB=ON \
  -DHDF5_ENABLE_PARALLEL=OFF -DHDF5_ENABLE_THREADSAFE=OFF -DHDF5_ENABLE_Z_LIB_SUPPORT=ON \
  -DHDF5_ENABLE_SZIP_SUPPORT=OFF -DHDF5_BUILD_DOC=OFF "${ZL[@]}" -DZLIB_USE_EXTERNAL=OFF \
  -DHDF5_USE_ZLIB_STATIC=ON -DONLY_SHARED_LIBS=OFF -DHDF5_INSTALL_NO_DEVELOPMENT=OFF
ninja && ninja install
echo "hdf5, sndfile, portaudio, curl done"
