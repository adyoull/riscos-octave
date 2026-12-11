# env.sh: settings shared by every build step. Source it: . build/env.sh
# Change the four paths at the top to suit your machine.

# riscos-crossdev 1.15-mwc4 toolchain, with UnixLib 5.0.3.13-rc64
# (libunixlib.a and headers) installed into it.
: "${RISCOS_TOOLCHAIN:=$HOME/riscos/toolchain}"
# A checkout of riscos-crossdev (for cmake/riscos.cmake).
: "${RCD:=$HOME/riscos/riscos-crossdev}"
# The riscos-mesa devkit 20.3.5-27 (EGL, GLU, MesaGPU, and bin/mkrozip.py).
: "${RISCOS_DEVKIT:=$HOME/riscos/riscos-mesa-devkit-20.3.5-27}"
# Where sources are unpacked, builds happen and the sysroot is made.
: "${W:=$HOME/riscos/octave-build}"

export RISCOS_TOOLCHAIN RCD RISCOS_DEVKIT W
export SRC=$W/src SYS=$W/sysroot
export PATH=$RISCOS_TOOLCHAIN/bin:$PATH
export PKG_CONFIG_LIBDIR=$SYS/lib/pkgconfig PKG_CONFIG_PATH=$SYS/lib/pkgconfig
export CMAKE_TOOLCHAIN=$RCD/cmake/riscos.cmake
# This repository (build/..).
export REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

export HOST=arm-riscos-gnueabihf
export CC=$HOST-gcc CXX=$HOST-g++ FC=$HOST-gfortran AR=$HOST-ar RANLIB=$HOST-ranlib
# Flags every library here is built with (VFPv3, hard float; -fPIC so the
# static archives can go into the mixed program).
export FL="-O2 -mfpu=vfpv3 -mfloat-abi=hard -fstack-clash-protection -fPIC"
mkdir -p "$SRC" "$SYS/lib" "$SYS/include"
