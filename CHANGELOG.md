# Changes

## 11.3.0-riscos1 (11 December 2026)
The first release: GNU Octave 11.3.0 for RISC OS 5.

What's in it:
- A desktop front end with these windows: console, Files, Workspace, Command History, Help and Study.
- Figures drawn with EGL and RISC3D.
- OpenBLAS threads on MWC worker cores.
- The libraries: SuiteSparse, SUNDIALS, FFTW, GLPK, Qhull, ARPACK, qrupdate and PCRE2.
- PNG, JPEG, BMP, GIF and TGA images.
- A user guide.

Fixes since the test builds:
- The desktop keeps running while Octave loads. The console comes up at once and takes typed-ahead commands.
- Leaving Octave no longer freezes the desktop on a multi-core machine. The maths library's threads are now stopped before the task closes down.
