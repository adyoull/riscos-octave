# What UnixLib lacks: found while porting GNU Octave (started 7 Dec 2026)

For the UnixLib project, to look at implementing. Kept up to date as the Octave port goes on; each entry says what's missing, who needed it, what the port did instead, and how much it matters.

Built with: crossdev 1.15-mwc2 (GCC 10.2) headers, UnixLib 5.0.3.13-rc41's `libunixlib.a`. Run on: Pi 4, RISC OS 5, MWC 0.40.

| # | Missing / wrong | Needed by | Workaround in the port | Matters |
|---|---|---|---|---|
| 1 | `<sys/shm.h>`: SysV shared memory (`shmget`, `shmat`, `shmdt`, `shmctl`) | OpenBLAS 0.3.34 (`common.h`, `driver/others/memory.c`: an optional buffer allocator) | `NO_SYSV_IPC` for RISC OS, as OpenBLAS already does for Android, Haiku and QNX | Low: OpenBLAS falls back to mmap. Octave doesn't use SysV IPC. |
| 2 | `<sys/ipc.h>`: `key_t`, `ftok`, `IPC_PRIVATE`, `IPC_CREAT`, `IPC_RMID` | OpenBLAS `memory.c` (includes it even with `NO_SYSV_IPC`, an upstream slip) | Include moved under `NO_SYSV_IPC` | Low; part of SysV IPC with item 1. |
| 3 | **`sysconf` is declared `__attribute__ ((__const__))`** in `<unistd.h>`. Since rc9 its answer for `_SC_NPROCESSORS_ONLN` / `_CONF` changes when the program calls `pthread_mwc_default_np (1)`, and it reads `UnixLib$Processors`. `const` lets GCC call it earlier than written, or reuse an earlier answer. | Found by the OpenBLAS benchmark on the Pi. `pthread_mwc_default_np (1); n = sysconf (_SC_NPROCESSORS_ONLN);` gave 1 (MWC 0.40, 3 workers). The disassembly shows sysconf called *before* the opt-in. The documented MWC pattern (Reel's `reelcore_use_cores`, CuraEngine's `-m`) is open to the same thing whenever GCC decides to move the call. | Call it through a volatile function pointer: `long (*volatile sc) (int) = sysconf;` | **FIXED in rc42 (P61)**: declared with `__THROW` only. Programs built against older headers keep the risk until rebuilt; the volatile pointer stays harmless. |

| 4 | `link()` | libgfortran configure (crossdev 1.15-mwc3) | none needed | Low |
| 5 | `posix_spawn` | libgfortran (`EXECUTE_COMMAND_LINE` falls back to `system`) | none needed | Low; Octave's `system()` is the same story |
| 6 | `mkostemp` | libgfortran configure | none needed | Low |
| 7 | `getentropy` | libgfortran configure | none needed | Low (Octave's `rand` seeding may look for it too) |
| 8 | `secure_getenv` | libgfortran configure | none needed | Low |
| 9 | BSD FPU-trap functions (`fpsetmask` etc.) | libgfortran `-ffpe-trap` | limited to `<fenv.h>` | Low |

| 10 | **Partial `<pthread.h>` includes (`__need_pthread_t`)** in `<stdio.h>`, `<signal.h>`, `<errno.h>` and `<semaphore.h>`. They define `__need_pthread_t` and include `<pthread.h>` part-way. Two failures in Octave's gnulib: (a) the cycle `<pthread.h>` → `<sched.h>` → `<sys/types.h>` → `<sys/select.h>` → `<sys/time.h>` → `<signal.h>` → `<pthread.h>` (still half read) leaves `pthread_t` undefined in `pthread_kill`'s declaration; (b) when `<pthread.h>` is a wrapper (gnulib's), the wrapper counts the partial include as the real one, so later full includes never declare `pthread_mutex_lock`, `PTHREAD_MUTEX_INITIALIZER`, `PTHREAD_ONCE_INIT`, `pthread_mutexattr_gettype` … | Octave 11.3.0's gnulib (`glthread/lock.c`, `once.c`, `threadlib.c`, `localename.c`) | The port's include directory has `bits/riscos-pthreadtypes.h` (UnixLib's own types block from `<pthread.h>`, guarded by `__pthread_t_defined`, with `clockid_t` defined directly) and copies of rc43's `stdio.h`, `signal.h`, `errno.h`, `semaphore.h` that include it instead | **High** for any port using gnulib or another `pthread.h` wrapper. Fix: put the types in `<bits/pthreadtypes.h>`, as glibc does, and include that from the four headers and from `<pthread.h>`. |
| 11 | **`<stdio_ext.h>` is `#if 0`'d**: only `__fpurge` exists. Missing: `__fbufsize`, `__freading`, `__fwriting`, `__freadable`, `__fwritable`, `__flbf`, `__fpending`, `_flushlbf`, `__fsetlocking`; also gnulib's `__freadahead`/`__fseterr` equivalents | gnulib `freading`, `fseterr`, `fseeko` (they `#error` on an unknown `FILE`) | gnulib taught UnixLib's `FILE` (EABI layout): `freading` from `__mode.__bits` and `i_cnt`/`__pushedback`; `fseterr` sets `__error`; `fseeko` defers to UnixLib's own | Medium: implementing glibc's `<stdio_ext.h>` would let gnulib (and other ports) use it without knowing the `FILE` layout. |
| 12 | **`locale_t` gives no way to get a locale's name** (no `getlocalename_l`, POSIX 2024; no `nl_langinfo_l (_NL_LOCALE_NAME …)`) | gnulib `getlocalename_l-unsafe` / `localename` | gnulib's "nameless locales" mode (it wraps `newlocale`/`duplocale`/`freelocale` and remembers names) | Low–medium. `getlocalename_l` would be the clean fix. |
| 13 | `link()`, `mprotect()`, `setsid()` are **stubs** (`__stub_*` in the headers, so autoconf's "choke me" check says they're absent) | gnulib `link` (`#error`: no replacement); configure | `ac_cv_func_link=yes`: Octave's `link` fails with UnixLib's error at run time | `link`: can't be implemented on FileCore (no hard links). `mprotect`: worth implementing on top of dynamic-area page access, if ever needed. |
| 14 | POSIX.1-2008 `*at` functions: `openat`, `fstatat`, `faccessat`, `fdopendir`, `readlinkat`; also `canonicalize_file_name`, `eaccess`, `getlogin_r`, `getrandom`, `reallocarray`, `strptime`, `timespec_get` (declared, not in the library), `pthread_spinlock_t`/`pthread_spin_*`, `sched_getaffinity` | Octave configure (gnulib substitutes all of them) | none needed: gnulib's replacements | Low each. `strptime` matters for Octave's own `strptime`; `getrandom` for seeding; `timespec_get` is declared in `<time.h>` but missing from the library (a header/library mismatch). |

Not UnixLib (GCC 10's libstdc++): no `std::from_chars` for floating point (GCC 11+). Octave then needs the fast_float headers (MIT, v9.0.0), which the port supplies.

UnixLib's answers (rc42 notes): SysV IPC (items 1–2) not planned, `NO_SYSV_IPC` is right; could be built on W31-style shared areas if a port really needs it.

## Not UnixLib, noted here so they aren't reported twice
- **Global constructors and destructors in shared libraries don't run** in mixed programs (ld-riscos / SOManager). Static ones do. Crossdev 1.15-mwc3 adds `-Wl,-Bsymbolic-functions` to `RISCOS_SO_LDFLAGS` and a check; the loader itself is GCCSDK's (not reported to them yet).
- **A Fortran compiler:** delivered in crossdev 1.15-mwc3 (gfortran + libgfortran in both toolchains, tested on the Pi). Its configure's findings are items 4–9.

## Checked and fine (so nobody looks again)
- `gettimeofday` and `clock_gettime` on MWC worker threads read the generic timer with no SWI (P47). OpenBLAS's idle threads call `gettimeofday` in their spin loop, so this matters: no forwarded-SWI flood.
- `sysconf (_SC_NPROCESSORS_ONLN)` = workers + 1 once opted in, and 1 before. That's exactly what a BLAS needs to stay single-threaded without MWC.
- `<sys/resource.h>` (`getrlimit`, `RLIMIT_*`), `<signal.h>` (`raise`, `SIGINT`), `<sched.h>`, `mmap`: present.

## Status after UnixLib rc44 (8 Dec 2026)
- **10 fixed (P64):** pthread types in `<bits/pthreadtypes.h>`; `stdio.h`, `signal.h`, `errno.h`, `semaphore.h` no longer include `<pthread.h>` part-way. The port's `include-overrides/` can go once built against rc44's headers.
- **11 fixed (P65):** `<stdio_ext.h>` in full (glibc's set plus musl's `__freadahead`, `__freadptr`, `__freadptrinc`, `__fseterr`). gnulib should then use them; the port's gnulib `freading`/`fseterr`/`fseeko` branches become unnecessary (keep `fseeko`'s if configure still replaces it).
- **12 fixed (P66):** `getlocalename_l`. gnulib's nameless-locale patch becomes unnecessary.
- **13:** `mprotect` (and `madvise`) no longer stubs on EABI (P67); `link` and `setsid` stay stubs.
- **14 partly (P68):** added `timespec_get`, `reallocarray`, `canonicalize_file_name`, `secure_getenv`, `mkostemp(64)`, `getlogin_r`, `eaccess`, `euidaccess`, `getrandom`/`getentropy` (`<sys/random.h>`), `pthread_spin_*`. Still missing: `strptime`, the `*at` functions, `fdopendir`, `posix_spawn`, `sched_getaffinity`, FPU traps (gnulib covers them).
- Items 5–8 (libgfortran's): `mkostemp`, `getentropy`, `secure_getenv` now present; `link`, `posix_spawn` not.

## Found 8 Dec (test 1, the .m tree on the Pi)
| # | What | Needed by | Workaround | Matters |
|---|---|---|---|---|
| 15 | **`@` at the start of a name is mapped to `_` and doesn't come back**: `@ftp` → `_ftp` on disc, and `readdir` returns `_ftp` (checked on the Pi with `__riscosify_std` and Octave's `readdir`/`genpath`). Other names round-trip (`foo.m` ↔ `foo/m`, `11.3.0` ↔ `11/3/0`, `.oct-config` ↔ `/oct-config`). | Octave's class directories (`@ftp`, `@inline`, `@audioplayer`, `@audiorecorder`, and any user class): Octave recognises a class by the `@` in its directory name. | Octave patch (port): a listed directory `_x` (not `__x`) is read as class directory `@x` in load-path.cc; works on the Pi (`inline`). | Medium for Octave (old-style classes, including users' own). A reversible mapping for `@` (FileCore can't store it) would fix it; otherwise the port must patch Octave's class lookup. |
| 16 | **`clock()` and `getrusage()` count from machine start-up, not program start.** `clock()` returns `OS_ReadMonotonicTime` (or the MWC counter on a worker) unchanged, and `getrusage (RUSAGE_SELF)` puts `clock()` into `ru_utime`. On the Pi Octave's `cputime` (which is `getrusage`) said 72,113 s, about 20 hours of uptime, at start-up. C says `clock()` is processor time used by the program. | Octave `cputime`, and any program that times itself with `clock()` | none yet (Octave's `tic`/`toc` use wall time and are fine) | Medium: easy fix — subtract the monotonic time at program start (`__unixlib_start_time` or similar) in both. |
| 17 | **A directory named after a suffix (`c`, `h`, `cc`, `s`, `o`…) can't hold arbitrary files.** Creating `run/c/partC.m` fails, apparently because UnixLib's suffix handling treats a `c` directory specially (exact mechanism not yet traced); `untar` reported it as its one error out of 660 files. The suffix list comes from `UnixEnv$<prog>$sfix`/the built-in default. | Any Unix tree with a directory called `c`, `h`, `cc`, etc.: source trees, test kits, Octave packages (`pkg install` unpacks tarballs with `src/` but packages can contain any name) | Rename the directory (port test kit now uses `run/fx`); a program can set `__riscosify_control` / its `sfix` variable to turn suffix swapping off | Low–medium: surprising, silent in most programs. Worth an option to apply suffix swapping only when the directory *exists* as a suffix directory, or only for files with that extension. |

Not UnixLib (Octave port decision): Unix-form RISC OS paths contain `::` (`/ADFS::HardDisc4.$/…`), so a `:`-separated path list can't hold them. The port builds Octave with `--with-sepchar=";"` (as Windows does, and as crossdev's `LD_LIBRARY_PATH` uses `;` on RISC OS).

## Status after UnixLib rc45 (8 Dec 2026)
- **16 fixed (P69):** `clock ()`, `getrusage` and `times` count from program start. Build 46 (rc44) still showed `cputime` 82,359 s on the Pi; build 47 is linked with rc45.
- **14 more (P70):** the `*at` functions (`openat`, `fstatat`, `faccessat`, `mkdirat`, `unlinkat`, `renameat`, `readlinkat`, `utimensat`, `futimens`…). Relinking an rc44-configured Octave against rc45 fails (gnulib's `fstatat` clashes with UnixLib's), so Octave is reconfigured against rc45 (build 47). `fdopendir` stays gnulib's.
- **15 stays a port patch:** UnixLib can't make `@` round-trip without changing other names; Octave's load-path patch is the right place. A second place needed it: `__run_test_suite__.m` `cd`s into every test directory except class directories (`@x`); on RISC OS they are listed as `_x`, so it went into `_ftp` and the class's `dir.m`/`close.m` shadowed the real functions, stopping the suite. Patched to treat `_x` as a class directory on RISC OS. Other `.m` files that test for a leading `@` may need the same (to audit).
- **New from UnixLib (open):** after `chdir`, `stat` of a relative name can give `ENOENT` (seen in UnixLib's `attest` under `<Wimp$ScrapDir>`). Watch for it in Octave's `cd` + relative names.

## Found 8 Dec afternoon (test suite on the Pi)
| # | What | Needed by | Workaround | Matters |
|---|---|---|---|---|
| 18 | **Main stack fixed at 1 MB under EABI** (`_syslib.s`: StackOp ALLOC 256 pages + guard; `__stack_size` only used by the chunked-stack branch). Recursion probe: depth 500 OK, 700 crashes; overflow ends in a SIGSEGV loop on the same stack. | Octave's tree evaluator (Linux gives 8 MB); likely the `odeset` test crash | none (could run the interpreter on a big-stack thread, but that thread must stay on core 0) | High |
| 19 | **`dlopen (NULL)` / `dlsym` can't find symbols in the program or its libraries** (not UnixLib: ld-riscos/libdl). Octave's `gsvd` looks up `dggsvd3_` that way, got NULL and called it: segfault in the suite. | Octave `gsvd`; anything using `dlsym (RTLD_DEFAULT, …)` | Octave patch: direct weak references on RISC OS | Medium; reported to the crossdev project |
| 20 | **`clock ()` resolution is a centisecond** (`CLOCKS_PER_SEC` 100, from the monotonic timer). Octave's `cputime` and `speed` see 0 for short work ("speed: All running times were zero"). | Octave `cputime`, `speed`, `tic`-less timing | none | Low–medium: a microsecond `clock ()` from the same counter `CLOCK_MONOTONIC` uses would fix it |
| 21 | **"This file is already open" on reopening a closed file by a relative name after `cd`.** Octave's `savepath` test: `cd` into a folder under `<Wimp$ScrapDir>`, `fopen (".octaverc", "wt")`, `fclose`, then `savepath ()` → `getsavepath` does `fopen (".octaverc", "rt")` → "could not open file, …/ScrapDir/oct-xMg9AM/.octaverc: This file is already open". Every open is closed first (checked in the .m code), so this is not Octave holding the file. Possibly the same as UnixLib's own finding (relative `stat` after `chdir` gives `ENOENT`, rc45 notes). | Octave `savepath`; anything that `cd`s and reopens files by relative name | none | Medium: to reproduce in a small C test (`chdir`, `fopen`/`fclose`/`fopen` of a relative name in a ScrapDir subfolder) |

Not UnixLib (test 2, port/runtime): `cp`, `mv`, `ls`, `tar`, `zip` aren't on RISC OS, so `copyfile`, `movefile`, `ls`, `tar`, `unpack`, `zip`, `pkg install` fail (port: implement `copyfile`/`movefile` in C, ship `untar`/a zip tool or call UnixLib-built tools); `isunix ()` is true so `memory ()` reads `/proc/meminfo`; `which`/`type` tests expect `fftw.oct` (now built in).

## Answered 8 Dec, 13:00
- **18 fixed in rc46 (P73):** weak `__stack_size` sets the EABI main stack (256 pages minimum, 256 MB maximum); the signal stack is 16 pages with a guard. Octave to define 8–16 MB. No environment override.
- **19 fixed in crossdev 731e38b:** libdl's `dlopen (NULL)`/`dlsym`/`RTLD_DEFAULT`/`dladdr` work in mixed programs (it was a stub). Loading a library that isn't loaded yet is still unsupported.

## Found 9 Dec (build 48, UnixLib rc46, MWC 0.44)
- **18 confirmed fixed:** with `__stack_size` 16 MB, a recursive `.m` function reaches depth 1,000; at 2,000 Octave stops with its own "max_stack_depth exceeded" (clean error, no crash).
| # | What | Needed by | Workaround | Matters |
|---|---|---|---|---|
| 22 | **`system ()`/`popen` of a `*` command returns status 0 but no captured output** (Octave `[st, out] = unix ("Cat")`: `out` empty). Not yet narrowed down: to try `system ("Echo hello")` and a small C `popen ("Echo hello", "r")` (run from an Obey file in a TaskWindow). | Octave `system`, `unix`, `evalc` of shell commands | none | Medium |

## 9 Dec, late
- **22 is Octave's side:** Octave's `system ()` forks and execs `/bin/sh -c`, which captures nothing on RISC OS; UnixLib's `popen` works. Port fix: procbuf uses `popen` on RISC OS (build 49).
- **23 (new): `fork`'s prepare handlers can't wait.** With MWC, OpenBLAS's atfork handler (`blas_thread_shutdown_`) joins its threads inside `__fork_pre` → `__pthread_block` → `pthread_yield` → `abort ()`. Port fix: OpenBLAS installs no fork handler on RISC OS.

## 10 Dec morning
- **22 done:** build 49's system () via popen captures output on the Pi (Echo → "hello", *Cat 195 chars). Part B: 298 failing tests (build 48: 306).
- **23 worked around:** OpenBLAS without a fork handler; system () no longer aborts.
- **24 (new): redirected stdout left open after exit once popen has been used** (`… > run.b.out 2>&1`; handle stays open; next run can't write it). Workaround: close the handle with OS_Find 0 (BASIC `closeoct`), or write each run's output to a new file name.
- **SOManager (not UnixLib):** an aborted program stays registered as a client; the old library stays loaded. `*SOMAllowQuit` + `*RMReInit SOManager` cleared it.
- **23 fixed in rc50 (P79)**, confirmed 10 Dec 07:46 with the original OpenBLAS (fork handler that joins threads): system () works. Octave build 50 = rc50 relink.
- **24:** not seen in two short runs with rc50; to recheck with a full suite run.
- **24 fixed in rc51 (P80)** for popen/system of a failing command (build 53: all part outputs complete and closed; part B 10,229 pass / 292 fail). **One case left:** a failing command with its own `1>/dev/null 2>&1` (toplev.cc-tst) still cuts the parent's output.
- **24 closed in rc52 (P81: async system's fork).** Build 54: all part outputs complete; part A 5,874 pass / 60 fail / 10 regress, part B 10,228 / 293.

## 10 Dec, midday (build 55, UnixLib rc53)
- **20 half fixed:** `getrusage`/`cputime` now steps by µs. `gettimeofday` (Octave `time`, `tic`/`toc`, the rng seed) still steps by 10 ms, so `speed` and `rng` still fail. Asked UnixLib for µs in `gettimeofday`/`CLOCK_REALTIME`.
- **21 closed, Octave's side:** `savepath` held FILE open for writing while `pathdef` read `./.octaverc` (the same file); FileCore refuses that. Port fix: work out the path first (commit 1557df3); the `savepath` test passes.
| # | What | Needed by | Workaround | Matters |
|---|---|---|---|---|
| 25 | **crossdev, not UnixLib:** libstdc++ `std::random_device` is a fixed mt19937 (built without `getentropy`/`/dev/urandom`) | Octave rng seed; any C++ seeding | time/PID still in the seed | Low (rebuild libstdc++) |
| 26 | `fopen (".h", "wt")` fails with ENOENT and leaves a directory `h`: a dot-name with an empty base looks suffix-swapped (`h` is in `UnixFS$sfix`) | hidden files named like suffixes | avoid such names | Low |


## 10 Dec, 13:20 (build 58: crossdev 1.15-mwc4 + UnixLib rc54)
- **20 closed (rc54 P84):** `gettimeofday` to 10 µs; `speed` 3/3, `tic`/`toc` never 0.
- **25 closed (crossdev mwc4):** `random_device` reads `/dev/urandom`. Needs the files that construct it recompiled, not just relinked (inline constructor). `rng` 20/20.
- **26 closed (rc54 P85):** `.h` is a hidden file `/h`.
- **17 partly open:** files inside a folder named `c` can be written and opened, but `readdir`/`dir`/`glob` of `c` return nothing.
- Port side: `zip`/`tar` now create archives through SparkFS (`*SparkFSCreate 4|7`); `zip` 5/5, `tar` 5/5, `unpack` 9/9.

## 10 Dec, 13:50 (build 59, UnixLib rc55)
- **17 closed (rc55 P86):** a folder named `c` holding dotted names is an ordinary folder: `readdir`/`dir`/`glob` list it, zip/unzip round-trip. A `c` holding only undotted names is still taken as a C-source suffix folder (by design). **All gaps 1–26 answered or closed.**


## Release build (11 Dec 2026)
Octave 11.3.0-riscos1 is built with crossdev 1.15-mwc4 (GCC 10.2) and UnixLib 5.0.3.13-rc64, and run with MWC 0.46c. Every gap above is answered, closed or worked around in the port.

Found while preparing the release (not UnixLib alone; reported to MWC and UnixLib):
- **27: joining a thread after `Wimp_CloseDown` never returns.** MWC stops a Wimp task's threads at `Wimp_CloseDown` and frees their records. OpenBLAS's library destructor then joined them, and `pthread_join` watched a freed state word, spinning for ever on core 0, so the desktop froze on `exit`. Port fix: Octave shuts OpenBLAS's threads down in its own close hook, before `Wimp_CloseDown` (an `atexit` handler is too late). Suggestion: `pthread_join` on a thread MWC has already stopped should return at once.

## riscos9 work (16 Dec 2026): HDF5, libsndfile, PortAudio, libcurl
Found while adding HDF5 1.14.6, libsndfile 1.2.2, PortAudio 19.7.0 (OSS host API) and curl 8.11.1 (AcornSSL backend). UnixLib 5.0.3.13.

| # | What | Needed by | Workaround | Matters |
|---|---|---|---|---|
| 28 | **`feupdateenv` and `fegetexceptflag` are not in `libunixlib.a`**, though `<fenv.h>` declares them. `feupdateenv` is also declared returning `void` (C99: `int`), so `if (feupdateenv (&e) < 0)` doesn't compile. | HDF5 `H5Tinit_float.c` (saves and restores the FP environment around its type probes) | Under `__riscos`, `fesetenv` instead of `feupdateenv` (raised flags are dropped rather than merged, harmless there) | Medium: any numeric library using C99 `<fenv.h>` fully. Fix: add both, and make `feupdateenv` return `int`. |
| 29 | `_POSIX_VERSION` is `199009L` | seen while building the four libraries; no failure traced to it | none needed: their CMake builds test each feature | Low. 200809L would match what UnixLib actually provides. |
| 30 | **`/dev/dsp` has no capture path**: UnixLib's driver only plays (SharedSoundBuffer / DigitalRenderer). The open for reading succeeds, so PortAudio lists an input device (ARMx6: 1 out, 1 in), but nothing is ever recorded. | Octave `audiorecorder` | none: the guide says recording isn't supported; playback (`sound`, `audioplayer`, `playblocking`) works through `/dev/dsp` | Low–medium: recording would need a capture path (e.g. SharedSoundBuffer input where the hardware has it). |
| 31 | **`select`/`poll` on `/dev/dsp` always say ready** (the device uses `__nullselect`) | PortAudio OSS blocking-stream loop | PortAudio's blocking writes still pace correctly (the write itself waits); measured `playblocking` 1.26 s for a 1 s tone on the ARMx6 | Low. Real readiness (buffer space) would let callback-mode streams sleep instead of spinning. |
| 32 | **On ROL, `/dev/dsp` open fails with "File 'System:Modules.DRenderer' not found"** when DigitalRenderer isn't installed | Octave `audiodevinfo`, `sound` | none: no devices are listed (0 out) | Low: a clearer errno (ENODEV) instead of the RISC OS error text would help ports report it. |

Checked and fine: `getaddrinfo`, non-blocking `connect`, `ioctl (FIONBIO)` and `__get_ro_socket` for handing a socket to AcornSSL (curl's AcornSSL backend: http and https both work on native RISC OS 5); `/dev/urandom` for curl's random source; libsndfile file I/O; HDF5 file I/O (save -hdf5 and MATLAB v7.3 load).

### UnixLib 5.0.3.14-rc7 answers (16 Dec 2026, build 161)
- **28 closed (P123):** `fegetexceptflag` and `feupdateenv` are in the library and return `int`. HDF5 is built unpatched again (the `fesetenv` workaround is dropped).
- **29 left as is, by UnixLib's choice:** 200809L would claim all of POSIX.1-2008.
- **30 closed for the listing:** a read-only `/dev/dsp` open gives ENODEV, so `audiodevinfo` shows 0 in on the ARMx6. Recording still isn't possible (no capture path planned).
- **31 left as is:** blocking writes pace playback (ARMx6, rc7: `sound` 1 s tone returned after 1.18 s, `playblocking` 1.23 s).
- **32 closed:** with no sound module, the open fails with ENODEV.
- Checked on the ARMx6 with build 161 (rc7): HDF5 round trip and v7.3 load, audioread/audiowrite, 1 out / 0 in, http, https through AcornSSL, `jsondecode (webread (…))`, `sound`, `playblocking`.

## riscos10 work (19 Dec 2026): Java through libjdklink
libjdklink 1.5 (from the RISC OS OpenJDK port) is linked into Octave in libjvm's place; its JNI calls go to !OpenJDK's OpenJDKLink task over a loopback TCP socket. UnixLib 5.0.3.14.

No new UnixLib gaps. Checked and fine: loopback `socket`/`connect` (non-blocking, finished with `select` and `getsockopt (SO_ERROR)`), `send`/`recv` of the JNI messages, `fgets` of OpenJDKLink's status file, and Octave's wait hook resting the desktop with `Wimp_PollIdle` while a Java call runs.

Two desktop freezes on the ARMX6 during the work were not UnixLib's: a close-hook call that waited for a reply nothing was polling for (fixed in libjdklink 1.3 by not waiting), and a second OpenJDKLink started while the first still held its output file, which stopped the desktop at the "Cannot open … for I/O redirection" prompt inside `Wimp_StartTask` (fixed in libjdklink 1.5, which looks for the running server first). MWC's brownout counter showed none during either.

## riscos12 work (22 Dec 2026): UnixLib 5.0.3.15, MWC 1.18
Relinked with UnixLib 5.0.3.15 (only `stdlib.h` changed among the headers). Nothing in Octave needed changing.

**Gap 33, a thread can't name itself as soon as it starts.** `pthread_setname_np (pthread_self (), …)` at the start of a thread on a worker core sets UnixLib's name, but often not MWC's (!Cores, `*MWCInfo`): `__ul_mwc_set_name` needs `thread->mwc_handle`, which the creator stores only after `MWC_ThreadCreate` (and `MWC_SetPriority`, `MWC_ThreadInfo`) have returned, and by then the new thread may have run. Seen with OpenBLAS's pool threads on RISC OS on Linux (MWC 1.18): named from inside the thread, !Cores showed the program's name; named by the creator after `pthread_create`, "BLAS 1". Octave works round it (the creator names them). A fix in UnixLib: when the thread names itself on a worker, pass 0 for "the calling aux thread" (MWC_SetThreadName allows it), or store the handle before the thread can run.

**UnixLib 5.0.3.16 (22 Dec 2026):** gap 33 is fixed (P169). 5.0.3.16 also fixes 5.0.3.15's lost registers after a SIGSEGV/SIGILL handler that carries on; Octave has no such handler, so it wasn't affected, but it moves to 5.0.3.16. Octave keeps naming the OpenBLAS threads from their creator, which works either way.
