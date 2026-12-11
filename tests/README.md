# Tests

Scripts used to check each build on RISC OS. Copy them to a folder, start Octave, `cd` to that folder, and run:

- `engine_tests`: 18 checks of the language, linear algebra, FFTs, sparse solvers, classdef (it needs `Polynom.m` alongside), file I/O, and images. All 18 pass on 11.3.0-riscos1.
- `sparse_ode_tests`: the sparse and ODE/DAE solvers.

Octave's own test suite is in `!Octave.share.octave.11/3/0.etc.tests` and runs with `test` or `__run_test_suite__`.
