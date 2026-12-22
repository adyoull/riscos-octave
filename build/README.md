# Building Octave for RISC OS

The scripts cross-compile on an x86-64 Linux machine. They were written from the commands used for 11.3.0-riscos1 and riscos2. Each step was run in turn while porting, but the scripts have not been run end to end on a clean machine as one sequence. If a step fails, its log and the matching section here should show why.

## What you need
- **riscos-crossdev 1.15-mwc4** (GCC 10.2, with gfortran), built and installed, with **UnixLib 5.0.3.16** (`libunixlib.a` and headers) installed into it.
- A **riscos-crossdev checkout**, for `cmake/riscos.cmake`.
- The **riscos-mesa devkit 20.3.5-27**:
  - its `include` and `lib/shared` provide EGL, GLU and MesaGPU;
  - its `bin/mkrozip.py` makes the zip.
- On the build machine: git, curl, cmake, ninja, autoconf, automake, libtool, gperf, flex, bison, Python 3 and a native gcc (OpenBLAS builds host tools).

Set the four paths at the top of `env.sh`, or set them in the environment: `RISCOS_TOOLCHAIN`, `RCD`, `RISCOS_DEVKIT`, and `W` (the work folder).

## Steps
```
build/fetch-sources.sh          # sources at the release versions, patches applied
build/10-openblas.sh            # libopenblas.a (sysroot) and libopenblas.so.0
build/20-deps.sh                # zlib, qhull, GLPK, qrupdate, ARPACK-ng
build/30-fftw.sh                # FFTW double and single
build/40-pcre2.sh               # PCRE2, and the fast_float headers
build/50-suitesparse-sundials.sh
build/60-freetype-libpng.sh
build/65-gl2ps.sh               # gl2ps, for PDF, EPS, SVG from print
build/66-rapidjson.sh           # RapidJSON headers, for jsonencode/jsondecode
build/67-hdf5-audio-curl.sh     # HDF5, libsndfile, PortAudio (OSS), libcurl (AcornSSL)
build/68-jdklink.sh             # libjdklink (Java link, from riscos-openjdk) and octave.jar
build/70-octave-configure.sh    # bootstrap with the patched gnulib, configure
build/80-octave-build.sh        # libraries, link, strip
build/85-forge.sh               # Octave Forge packages: the Forge folder
build/90-share.sh               # the data tree
build/95-package.sh             # the Octave folder (!Octave, Forge) and the zip, in $W/out
```

## Notes
- **Octave is a mixed program.** It is static except for `libopenblas.so.0`, which ships in `!Octave.lib`, and Mesa's `libEGL`, `libGLU` and `libMesaGPU` from !MesaLibs. Ship the stripped ELF as `octave,e1f`. Don't run `elf2aif` on it: that only works on static programs.
- **OpenBLAS's shared library is linked with `-Bsymbolic-functions`**, so that its constructor and destructor run under ld-riscos.
- **FreeType and libpng:** the release used the static copies from the riscos-gtk-sdk sysroot (dev build 2d69841-mwc2). Those are FreeType 2.10.1 with zlib and PNG support (no bzip2 or HarfBuzz) and libpng 1.6.37. `60-freetype-libpng.sh` builds the same versions with the same options.
- **`stb_image` and `stb_image_write`** (public domain) are in the patched Octave tree, under `libinterp/corefcn/riscos-stb`.
- **Octave exports its own libraries, and links libstdc++ and libgfortran whole** (`80-octave-build.sh`), so that a package's `ForgeCode` finds everything it needs in any build of the same Octave version. `80` also writes `$W/out/exports.txt`, the names the program exports.
- **Forge packages** (`85-forge.sh`): `forge/make-include.sh` makes a flat copy of Octave's headers; `forge/build_forge.py` compiles each package's .oct modules (`-DOCTAVE_DLD_AS_BUILTIN`, `-fno-pic`), links them into one object per package with a generated `riscos_forge_install`; `forge/install_pkgs.py` lays out the package folders as `pkg install` would; `forge/forge_link.py` adds what Octave doesn't export (libgcc helpers) and stamps the Octave API version. The packages' own configure scripts are not run: `forge/cfg` has the `config.h` files they would make.
- **The data tree** gets the filetype Text (`,fff`) for every file, so the zip keeps the names Octave looks for.
- **No network?** Each release also carries `riscos-octave-11.3.0-riscosN-sources.tar.xz`. It holds every source above at the right version, with the patches already applied. Unpack it as `$W/src` and skip `fetch-sources.sh`.
