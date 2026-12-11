#!/bin/bash
# 50-suitesparse-sundials.sh: SuiteSparse 7.14.1 and SUNDIALS 7.9.0 (IDA + KLU), static.
set -e
. "$(dirname "$0")/env.sh"
B=$W/build-suitesparse; rm -rf $B; mkdir -p $B; cd $B
cmake -S $SRC/SuiteSparse -B . -G Ninja -DCMAKE_TOOLCHAIN_FILE=$CMAKE_TOOLCHAIN \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=$SYS \
  -DSUITESPARSE_ENABLE_PROJECTS="suitesparse_config;amd;btf;camd;ccolamd;colamd;cholmod;cxsparse;klu;umfpack;spqr" \
  -DBUILD_SHARED_LIBS=OFF -DBUILD_STATIC_LIBS=ON \
  -DSUITESPARSE_USE_CUDA=OFF -DSUITESPARSE_USE_OPENMP=OFF \
  -DSUITESPARSE_USE_FORTRAN=OFF -DSUITESPARSE_DEMOS=OFF \
  -DBLA_VENDOR=OpenBLAS -DBLAS_LIBRARIES=$SYS/lib/libopenblas.a \
  -DLAPACK_LIBRARIES=$SYS/lib/libopenblas.a \
  -DCMAKE_C_FLAGS="-fPIC" -DCMAKE_CXX_FLAGS="-fPIC"
ninja && ninja install

B=$W/build-sundials; rm -rf $B; mkdir -p $B; cd $B
cmake -S $SRC/sundials -B . -G Ninja -DCMAKE_TOOLCHAIN_FILE=$CMAKE_TOOLCHAIN \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=$SYS \
  -DBUILD_SHARED_LIBS=OFF -DBUILD_STATIC_LIBS=ON \
  -DBUILD_IDA=ON -DBUILD_IDAS=OFF -DBUILD_ARKODE=OFF -DBUILD_CVODE=OFF \
  -DBUILD_CVODES=OFF -DBUILD_KINSOL=OFF -DBUILD_FORTRAN_MODULE_INTERFACE=OFF \
  -DEXAMPLES_ENABLE_C=OFF -DEXAMPLES_ENABLE_CXX=OFF -DEXAMPLES_INSTALL=OFF \
  -DSUNDIALS_ENABLE_KLU=ON -DKLU_INCLUDE_DIR=$SYS/include/suitesparse \
  -DKLU_LIBRARY=$SYS/lib/libklu.a \
  -DSUNDIALS_INDEX_SIZE=32 -DSUNDIALS_PRECISION=DOUBLE \
  -DCMAKE_C_FLAGS="-fPIC"
ninja && ninja install
echo "SuiteSparse and SUNDIALS done"
