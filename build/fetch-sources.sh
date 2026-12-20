#!/bin/bash
# fetch-sources.sh: get every source at the version the release was built from,
# and apply this repository's patches.
set -e
. "$(dirname "$0")/env.sh"
cd "$SRC"
clone () { # dir url tag
  [ -d "$1" ] || git clone --depth 1 --branch "$3" "$2" "$1"
}
clone octave     https://github.com/gnu-octave/octave.git         release-11-3-0
clone OpenBLAS   https://github.com/OpenMathLib/OpenBLAS.git      v0.3.34
clone SuiteSparse https://github.com/DrTimothyAldenDavis/SuiteSparse.git v7.14.1
clone sundials   https://github.com/LLNL/sundials.git             v7.9.0
clone pcre2      https://github.com/PCRE2Project/pcre2.git        pcre2-10.49
clone fast_float https://github.com/fastfloat/fast_float.git      v9.0.0
clone zlib       https://github.com/madler/zlib.git               v1.3.1
clone freetype   https://github.com/freetype/freetype.git      VER-2-10-1
clone libpng     https://github.com/pnggroup/libpng.git           v1.6.37
# HDF5, libsndfile, PortAudio and libcurl (67-hdf5-audio-curl.sh).
clone hdf5       https://github.com/HDFGroup/hdf5.git             hdf5_1.14.6
clone libsndfile https://github.com/libsndfile/libsndfile.git     1.2.2
clone portaudio  https://github.com/PortAudio/portaudio.git       v19.7.0
clone curl       https://github.com/curl/curl.git                 curl-8_11_1
# libcurl's TLS backend for the AcornSSL module (lib/vtls/acornssl.c).
[ -f curl/.riscos-patched ] || {
  git -C curl apply "$REPO"/patches/curl/curl-8.11.1-acornssl.patch
  touch curl/.riscos-patched; }
# libjdklink (Octave's Java link) from the RISC OS OpenJDK port.
clone riscos-openjdk https://github.com/adyoull/riscos-openjdk.git v25.0.5-riscos1.2
# gnulib: the commit Octave 11.3.0 was bootstrapped against.
if [ ! -d gnulib ]; then
  git clone https://github.com/coreutils/gnulib.git gnulib
  git -C gnulib checkout -q 8e0af4b8fcba7e38c06af5db29030715189a102b
fi
# Release tarballs (the same as Debian/Ubuntu's .orig tarballs).
get () { # url file dir
  [ -d "$3" ] && return
  curl -fL -o "$2" "$1" && tar xf "$2"
}
get https://ftp.gnu.org/gnu/glpk/glpk-5.0.tar.gz glpk-5.0.tar.gz glpk-5.0
get https://github.com/qhull/qhull/archive/refs/tags/2020.2.tar.gz qhull-2020.2.tar.gz qhull-2020.2
get https://github.com/opencollab/arpack-ng/archive/refs/tags/3.9.1.tar.gz arpack-ng-3.9.1.tar.gz arpack-ng-3.9.1
get https://fftw.org/fftw-3.3.10.tar.gz fftw-3.3.10.tar.gz fftw-3.3.10
get https://sourceforge.net/projects/qrupdate/files/qrupdate/1.2/qrupdate-1.1.2.tar.gz/download qrupdate-1.1.2.tar.gz qrupdate-1.1.2
# gl2ps 1.4.2 (vector output from print): Debian's copy of the release
# tarball (sha256 f5a390ea332e756f8d08d2058b54d3d48600dc9e31d28146b6b780270ea26f94).
get https://deb.debian.org/debian/pool/main/g/gl2ps/gl2ps_1.4.2+dfsg1.orig.tar.xz gl2ps-1.4.2.tar.xz gl2ps-1.4.2
# RapidJSON (jsonencode/jsondecode): the commit the port was built with.
if [ ! -d rapidjson ]; then
  git clone https://github.com/Tencent/rapidjson.git rapidjson
  git -C rapidjson checkout -q 297637bc0a0f00dc504dbc1a47ebdaa577f8ae19
fi

# Octave Forge packages (85-forge.sh), in $SRC/forge: Debian's copies of
# the release tarballs (sourceforge is not always reachable), and
# datatypes from its author's repository.
mkdir -p forge
( cd forge
  fget () { # package version sha256
    f=octave-$1_$2.orig.tar.gz
    [ -f "$f" ] || curl -fL -o "$f" https://deb.debian.org/debian/pool/main/o/octave-$1/$f
    echo "$3  $f" | sha256sum -c --quiet
    tar xf "$f"
  }
  [ -d control-4.3.0 ]    || fget control 4.3.0 556b162909fe7d070cdb9a9f971207bde0680a0a40b37d0f82518741e0dae035
  [ -d signal-1.4.9 ]     || fget signal 1.4.9 6a88ceddf8b4161c5c555119019dbaa02f9aeb5754f8e99f480616ca6f106e9e
  [ -d io-2.7.2 ]         || fget io 2.7.2 bcaacaaea0c709afa74115f02e9d5f4b6cceddd812d5a8d843bfc5dbddee60a4
  [ -d struct-1.0.18 ]    || fget struct 1.0.18 fccea7dd84c1104ed3babb47a28f05e0012a89c284f39ab094090450915294ce
  [ -d statistics-release-2.1.4 ] || fget statistics 2.1.4 09f3cca21c2257f92721497e1e28ae259328204ffe4dbbdbf40f36695c7cc051
  [ -d optim-1.6.3 ]      || fget optim 1.6.3 59fb3771a2d2a2313447532c59a2e000a6a7bb7a677f3ef8183fbaaab5493a14
  [ -d image-2.20.2 ]     || fget image 2.20.2 d77b3526cb79f247ca53e3a7f7cafb9ed83b6d5958b3883315249bdaf87b5951
  [ -d datatypes-1.6.3 ]  || git clone --depth 1 --branch release-1.6.3 https://github.com/pr0m1th3as/datatypes.git datatypes-1.6.3
  [ -f datatypes-1.6.3/.riscos-patched ] || {
    patch -d datatypes-1.6.3 -p1 < "$REPO"/patches/forge/datatypes-1.6.3-tz-riscos.patch
    touch datatypes-1.6.3/.riscos-patched; }
  [ -f io-2.7.2/.riscos-patched ] || {
    patch -d io-2.7.2 -p1 < "$REPO"/patches/forge/io-2.7.2-xlsx-riscos.patch
    patch -d io-2.7.2 -p1 < "$REPO"/patches/forge/io-2.7.2-names-riscos.patch
    touch io-2.7.2/.riscos-patched; }
)

# The RISC OS patches (git format-patch series: apply with git am).
am () { # dir series
  git -C "$1" config user.name >/dev/null || git -C "$1" config user.name builder
  git -C "$1" config user.email >/dev/null || git -C "$1" config user.email builder@localhost
  git -C "$1" am -q "$REPO"/patches/"$2"/*.patch
}
[ -f octave/.riscos-patched ]   || { am octave octave;     touch octave/.riscos-patched; }
[ -f OpenBLAS/.riscos-patched ] || { am OpenBLAS openblas; touch OpenBLAS/.riscos-patched; }
[ -f gnulib/.riscos-patched ]   || { am gnulib gnulib;     touch gnulib/.riscos-patched; }
[ -f gl2ps-1.4.2/.riscos-patched ] || {
  patch -d gl2ps-1.4.2 -p1 < "$REPO"/patches/gl2ps/gl2ps-1.4.2-riscos.patch
  cp "$REPO"/patches/gl2ps/gl2ps-egl.c gl2ps-1.4.2/
  touch gl2ps-1.4.2/.riscos-patched; }
echo "sources ready in $SRC"
