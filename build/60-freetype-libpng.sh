#!/bin/bash
# 60-freetype-libpng.sh: libpng 1.6.37 and FreeType 2.10.1 (with zlib and PNG,
# no bzip2 or HarfBuzz), static.
# The release used the copies in the riscos-gtk-sdk sysroot (dev build
# 2d69841-mwc2), built with the same options; this script builds the same.
set -e
. "$(dirname "$0")/env.sh"
B=$W/build-libpng; rm -rf $B; mkdir -p $B; cd $B
(cd $SRC/libpng && [ -x configure ] || ./autogen.sh)
$SRC/libpng/configure --build=x86_64-pc-linux-gnu --host=$HOST --prefix=$SYS \
  --disable-shared --enable-static --with-pic --enable-arm-neon=no \
  CFLAGS="$FL" CPPFLAGS="-I$SYS/include" LDFLAGS="-L$SYS/lib"
make -j2 && make install

B=$W/build-freetype; rm -rf $B; mkdir -p $B; cd $B
(cd $SRC/freetype && [ -x configure ] || sh autogen.sh)
$SRC/freetype/configure --build=x86_64-pc-linux-gnu --host=$HOST --prefix=$SYS \
  --disable-shared --enable-static --with-pic \
  --with-zlib=yes --with-png=yes --with-bzip2=no --with-harfbuzz=no --with-brotli=no \
  CFLAGS="$FL" CPPFLAGS="-I$SYS/include" LDFLAGS="-L$SYS/lib"
make -j2 && make install
echo "libpng and FreeType done"
