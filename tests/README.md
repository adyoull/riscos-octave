# Tests

Scripts used to check each build on RISC OS. Copy them to a folder, start Octave, `cd` to that folder, and run:

- `engine_tests`: 18 checks of the language, linear algebra, FFTs, sparse solvers, classdef (it needs `Polynom.m` alongside), file I/O, and images. All 18 pass on 11.3.0-riscos3.
- `sparse_ode_tests`: the sparse and ODE/DAE solvers.
- `print_tests`: PDF, SVG and EPS output (writes `pt_line.*` in the current folder).
- `uitest`: one figure with a control of every kind; clicking them changes the plot.
- `files_audio_tests`: HDF5 save and load, a MATLAB v7.3 `.mat` file (`m73.mat`), and `audioread`/`audiowrite`/`audioinfo` (`tone.wav`).
- `net_tests`: http and https (AcornSSL) with `urlread`, `webread` with `jsondecode`, `urlwrite`. Needs the network.
- `sound_tests`: plays three short tones (`sound`, `audioplayer` with `playblocking`, `soundsc`) and prints how long each took.
- `xlsx_tests`: `xlsread` of `excel1.xlsx` (made outside Octave), `xlswrite`/`xlsread` and `odswrite`/`odsread` round trips. Needs SparkFS; writes `xlres.txt`, `out1.xlsx` and `out2.ods`.
- `java_tests`: Java objects, static methods, arrays, a Java exception caught in Octave, the time of 200 calls and of a 3 s `Thread.sleep`. Needs !OpenJDK 25.0.5-riscos1.2 or later; without it every call gives "Java isn't available".
- `dbgdemo`: a small function to try the debugger on (`dbstop ("dbgdemo", "4")`, then `dbgdemo (3)` gives 42).

Octave's own test suite is in `!Octave.share.octave.11/3/0.etc.tests` and runs with `test` or `__run_test_suite__`.
