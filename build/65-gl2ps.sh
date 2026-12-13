#!/bin/bash
# 65-gl2ps.sh: gl2ps 1.4.2 (PDF, EPS, PostScript, SVG, TikZ and, with the
# port's patch, RISC OS Draw output from print), static, with zlib and
# libpng.  Its OpenGL calls are renamed to gl2ps_egl_* and fetched from EGL
# by gl2ps-egl.c, as Octave's own are, so the program links only libEGL.
set -e
. "$(dirname "$0")/env.sh"
cd $SRC/gl2ps-1.4.2
D=""
for f in glBegin glEnd glFeedbackBuffer glGetBooleanv glGetFloatv \
         glGetIntegerv glIsEnabled glPassThrough glRenderMode glVertex3f; do
  D="$D -D$f=gl2ps_egl_$f"
done
I="-I$SYS/include -I$RISCOS_DEVKIT/include"
$HOST-gcc $FL -fPIC -DGL2PS_HAVE_ZLIB -DGL2PS_HAVE_LIBPNG $I -include GL/gl.h $D \
  -c gl2ps.c -o gl2ps.o
$HOST-gcc $FL -fPIC $I -c gl2ps-egl.c -o gl2ps-egl.o
rm -f libgl2ps.a && $HOST-ar rcs libgl2ps.a gl2ps.o gl2ps-egl.o
cp libgl2ps.a $SYS/lib/ && cp gl2ps.h $SYS/include/
echo "gl2ps done"
