#!/bin/bash
# 20-deps.sh: zlib, qhull (reentrant), GLPK, qrupdate and ARPACK-ng, static.
set -e
. "$(dirname "$0")/env.sh"
B=$W/build-deps; mkdir -p $B

echo "== zlib"
rm -rf $B/zlib && cp -r $SRC/zlib $B/zlib && cd $B/zlib
CHOST=$HOST CFLAGS="$FL" ./configure --static --prefix=$SYS
make -j2 libz.a && make install

echo "== qhull"
rm -rf $B/qhull && mkdir -p $B/qhull && cd $B/qhull
cmake -S $SRC/qhull-2020.2 -B . -G Ninja -DCMAKE_TOOLCHAIN_FILE=$CMAKE_TOOLCHAIN \
  -DCMAKE_INSTALL_PREFIX=$SYS -DBUILD_SHARED_LIBS=OFF -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
  -DBUILD_APPLICATIONS=OFF -DCMAKE_C_FLAGS="$FL" -DCMAKE_CXX_FLAGS="$FL"
ninja qhullstatic_r
mkdir -p $SYS/include/libqhull_r
cp $SRC/qhull-2020.2/src/libqhull_r/*.h $SYS/include/libqhull_r/
cp libqhullstatic_r.a $SYS/lib/libqhull_r.a

echo "== glpk"
rm -rf $B/glpk && mkdir -p $B/glpk && cd $B/glpk
$SRC/glpk-5.0/configure --build=x86_64-pc-linux-gnu --host=$HOST --prefix=$SYS \
  --disable-shared --enable-static --with-pic CFLAGS="$FL"
make -j2 && make install

echo "== qrupdate"
rm -rf $B/qrupdate && cp -r $SRC/qrupdate-1.1.2 $B/qrupdate && cd $B/qrupdate
make -C src FC=$FC FFLAGS="$FL" AR=$AR lib
cp libqrupdate.a $SYS/lib/ && $RANLIB $SYS/lib/libqrupdate.a

echo "== arpack-ng"
rm -rf $B/arpack && mkdir -p $B/arpack && cd $B/arpack
cmake -S $SRC/arpack-ng-3.9.1 -B . -G Ninja -DCMAKE_TOOLCHAIN_FILE=$CMAKE_TOOLCHAIN \
  -DCMAKE_Fortran_COMPILER=$FC -DCMAKE_INSTALL_PREFIX=$SYS -DBUILD_SHARED_LIBS=OFF \
  -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DMPI=OFF -DICB=OFF -DEXAMPLES=OFF -DTESTS=OFF \
  -DBLAS_LIBRARIES=$SYS/lib/libopenblas.a -DLAPACK_LIBRARIES=$SYS/lib/libopenblas.a \
  -DCMAKE_C_FLAGS="$FL" -DCMAKE_Fortran_FLAGS="$FL"
ninja && ninja install
echo "deps done"
