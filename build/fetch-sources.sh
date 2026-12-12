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
