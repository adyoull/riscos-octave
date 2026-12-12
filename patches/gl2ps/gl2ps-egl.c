/* RISC OS: gl2ps's OpenGL calls, fetched from EGL with eglGetProcAddress
   as Octave's own are, so the program links only EGL.  gl2ps.c is
   compiled with -DglX=gl2ps_egl_glX for each function used here. */
#include <EGL/egl.h>
#include <GL/gl.h>

#define FN(ret, name, params, args)                                    \
  ret gl2ps_egl_##name params                                          \
  {                                                                    \
    static ret (*f) params = 0;                                        \
    if (! f)                                                           \
      f = (ret (*) params) eglGetProcAddress (#name);                 \
    return f args;                                                     \
  }

FN (void, glBegin, (GLenum m), (m))
FN (void, glEnd, (void), ())
FN (void, glFeedbackBuffer, (GLsizei s, GLenum t, GLfloat *b), (s, t, b))
FN (void, glGetBooleanv, (GLenum p, GLboolean *v), (p, v))
FN (void, glGetFloatv, (GLenum p, GLfloat *v), (p, v))
FN (void, glGetIntegerv, (GLenum p, GLint *v), (p, v))
FN (GLboolean, glIsEnabled, (GLenum c), (c))
FN (void, glPassThrough, (GLfloat t), (t))
FN (GLint, glRenderMode, (GLenum m), (m))
FN (void, glVertex3f, (GLfloat x, GLfloat y, GLfloat z), (x, y, z))
