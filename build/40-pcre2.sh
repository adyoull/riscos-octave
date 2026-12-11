#!/bin/bash
# 40-pcre2.sh: PCRE2 10.49, 8-bit, Unicode, no JIT, static.
set -e
. "$(dirname "$0")/env.sh"
B=$W/build-pcre2; rm -rf $B; mkdir -p $B; cd $B
cmake -S $SRC/pcre2 -B . -G Ninja -DCMAKE_TOOLCHAIN_FILE=$CMAKE_TOOLCHAIN \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=$SYS -DBUILD_SHARED_LIBS=OFF \
  -DPCRE2_BUILD_PCRE2_8=ON -DPCRE2_BUILD_PCRE2_16=OFF -DPCRE2_BUILD_PCRE2_32=OFF \
  -DPCRE2_SUPPORT_UNICODE=ON -DPCRE2_SUPPORT_JIT=OFF \
  -DPCRE2_BUILD_PCRE2GREP=OFF -DPCRE2_BUILD_TESTS=OFF \
  -DCMAKE_C_FLAGS="-mfpu=vfpv3 -mfloat-abi=hard -fstack-clash-protection -fPIC"
ninja && ninja install
# fast_float (header only; GCC 10's libstdc++ has no floating-point from_chars).
cp -r $SRC/fast_float/include/fast_float $SYS/include/
echo "PCRE2 and fast_float done"
