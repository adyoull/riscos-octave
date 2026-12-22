# GNU Octave for RISC OS

A port of [GNU Octave](https://octave.org) 11.3.0 to RISC OS 5 as a desktop application. It has its own windows, draws figures with the graphics hardware (EGL and RISC3D), and does its maths on every core of a multi-core machine (MWC).

**Download:** see [Releases](https://github.com/adyoull/riscos-octave/releases). Unzip `Octave-11.3.0-riscos12.zip` with SparkFS or another unzipper that keeps RISC OS filetypes. It holds a folder called `Octave`, with `!Octave` and `Forge` (the Octave Forge packages) inside: keep them together, and double-click `!Octave`.

![Octave on the RISC OS desktop: console with a figure, Files and Study windows](screenshots/desktop.png)

| | |
|---|---|
| ![A 3D surface, rotated with the mouse](screenshots/surface-figure.png) | ![Domain colouring of a complex function](screenshots/domain-colouring.png) |
| ![The Study window: datasets, columns and recorded steps](screenshots/study-window.png) | ![A study published as a web page, in NetSurf](screenshots/published-report.png) |
| ![A figure with controls: slider, buttons, check box, lists](screenshots/controls.png) | ![Dialog boxes from scripts: questdlg, inputdlg, listdlg](screenshots/dialogs.png) |
| ![The Debug window stopped at a breakpoint](screenshots/debugger.png) | ![The variable editor](screenshots/variable-editor.png) |

## What works
- The Octave language and its function library:
  - linear algebra (OpenBLAS, threaded on MWC worker cores);
  - FFTs (FFTW), sparse matrices (SuiteSparse) and DAE solvers (SUNDIALS IDA);
  - optimisation (GLPK), Qhull and ARPACK;
  - classdef classes, strings, cells and structs.
- Figures in their own windows: 2D and 3D plots, images and surfaces. You can rotate, zoom and pan them, and save them from a RISC OS save box (drag to a Filer window, or into Draw or Paint) as **Draw files** (lines and text kept, in RISC OS fonts), sprites, PNG or JPEG, or as PDF, EPS, PostScript, SVG or TikZ (`print -ddraw`, `print -dpdf`, through gl2ps).
- Console, Files, Workspace, Command History and Help windows, each with a toolbar, and a Side by side layout that puts your script, its figures, the console and the Workspace in view together.
- Scripts open in StrongED (or Zap or Edit, your choice), with an Octave colouring mode that comes with the app; F10 in StrongED runs the script in Octave.
- `*Octave NAME/m` runs a script in the Octave that's running, from a task window, an Obey file or another program.
- Dialog boxes from scripts: `questdlg`, `inputdlg`, `listdlg`, `msgbox`, `errordlg`, `waitbar`, `uigetfile`, `uiputfile` and `uigetdir`.
- Controls in figures: `uicontrol` (every style), `uipanel`, `uibuttongroup`, `uimenu`, `uicontextmenu`, `uitable`, toolbar buttons, mouse and key callbacks, `ginput`.
- A debugger window (breakpoints, Step, Step in, Step out, Continue) and a variable editor (`openvar`).
- The Study window builds a data study from menus (CSV import, tidy, plot, fit) and publishes it as a web page.
- `publish`, `help`, `doc` and `pkg`. Zip and tar go through SparkFS.
- JSON: `jsonencode` and `jsondecode` (RapidJSON).
- Tab completion in the console: function and variable names, and file and folder names.
- HDF5 files: `save -hdf5`, and loading MATLAB v7.3 `.mat` files.
- Sound: `audioread`, `audiowrite` and `audioinfo` (WAV, AIFF, AU and other uncompressed formats, through libsndfile); `sound`, `audioplayer` and `playblocking` play through UnixLib's `/dev/dsp` (PortAudio). Recording isn't possible.
- The internet: `urlread`, `urlwrite`, `webread` and `webwrite`, over https too, through the AcornSSL module.
- Spreadsheets: `xlsread`/`xlswrite` (.xlsx) and `odsread`/`odswrite` (.ods) from the io package, through SparkFS. The old binary .xls format needs Java, so it can't be read.
- Java: `javaObject`, `javaMethod`, `javaArray` and the rest, with !OpenJDK 25.0.5-riscos1.2 or later installed. Calls go to !OpenJDK's OpenJDKLink task through libjdklink. Java calling back into Octave isn't supported yet.
- Octave Forge packages, compiled code included (see below): control (with SLICOT), signal, statistics, optim, image, io, struct and datatypes (`table`, `datetime` and friends).
- A user guide (HTML, in `!Octave.Guide`).

Not yet working:
- Java.

| ![Spreadsheets, https, JSON from the web and sound, on an ARMX6](screenshots/riscos9-checks.png) |
|---|

| ![Side by side: a script in StrongED with the Octave mode, its figure, the console and the Workspace](screenshots/side-by-side.png) |
|---|

| ![A figure saved as a Draw file, open in Draw with its title selected](screenshots/draw-figure.png) | ![The figure's save box: Draw, Sprite, PNG, JPEG, PDF, SVG, EPS](screenshots/save-box.png) |
|---|---|

## Octave Forge packages
The zip holds a folder called `Octave` with `!Octave` and `Forge` side by side. Each folder in `Forge` is a package. Nothing needs installing: `pkg list` shows what is there, and

```
pkg load signal
upfirdn ([1 2 3], 1, 2)
```

works as on other systems. `pkg unload` takes a package's functions away again.

| ![signal's butter and filtfilt, and control's step response](screenshots/forge-plots.png) | ![pkg list, and a datatypes table](screenshots/forge-packages.png) |
|---|---|

RISC OS has no `dlopen` for Octave, so a package's compiled functions are in its folder's `ForgeCode` file (an ELF relocatable object), which Octave loads itself on `pkg load` (`libinterp/corefcn/riscos-forge-load.cc`). A `ForgeCode` file is stamped with the Octave API version it was built for, and Octave refuses one built for another version, so packages work with every build of the same Octave version. The packages are built by `build/85-forge.sh` with the scripts in `forge/`.

## Requirements
- RISC OS 5, with !SharedLibs and SOManager.
- !MesaLibs (riscos-mesa 20.3.5-27 or later).
- MWC, if you want multi-core maths.
- SparkFS and NetSurf.
- AcornSSL (it comes with RISC OS 5.28 and later), for https.
- !OpenJDK 25.0.5-riscos1.2 or later, for Java (optional).
- At least 128 MB of free memory.

Tested on a Raspberry Pi 4 (RISC OS 5, MWC 0.46), an ARMX6 (i.MX6, RISC OS 5, MWC 0.47) and on RISC OS on Linux.

## This repository
| Folder | What's in it |
|---|---|
| `patches/octave` | The RISC OS changes to Octave 11.3.0, as a `git format-patch` series, against tag `release-11-3-0`. They cover the desktop front end, RISC OS file names, EGL/RISC3D figures, MWC threads, and builds without shared libraries. |
| `patches/openblas` | OpenBLAS 0.3.34: RISC OS detection, CPU count, no SysV IPC, no fork handler. |
| `patches/gnulib` | One gnulib fix, against the commit Octave 11.3.0 bootstraps with. |
| `patches/forge` | Changes to two packages: datatypes takes the time zone from RISC OS's territory settings; io reads and writes .xlsx and .ods through Octave's `unzip` and `zip` (SparkFS), not the `unzip` and `zip` commands. |
| `patches/curl` | libcurl 8.11.1: a TLS backend for the AcornSSL module (`lib/vtls/acornssl.c`). |
| `third_party/jni` | OpenJDK 25's `jni.h` and `jni_md.h` (GPL 2 with the Classpath Exception), for ov-java and libjdklink. |
| `forge` | Scripts that compile the Octave Forge packages into `ForgeCode` files and lay out the `Forge` folder, with the `config.h` files their configure scripts would make. |
| `build` | Scripts that fetch the sources, build every library and Octave, and make the zip. See `build/README.md`. |
| `app/!Octave` | The application, without the program and the data tree: `!Run`, `!Boot`, `!Help`, sprites, guide, examples and licences. |
| `tests` | Scripts used to check each build on RISC OS. |
| `screenshots` | Pictures for this page and the release notes. |
| `tools/untar` | A small UnixLib tar unpacker, used while testing. |
| `UNIXLIB-GAPS.md` | Everything the port found missing or wrong in UnixLib, and what happened to it. |

## Licence
Octave is free software under the GNU General Public Licence, version 3 or later (see `LICENSE`). The patches and scripts here are under the same licence, except `tools/untar` (MIT).

The licences of the libraries built into the program are in `app/!Octave/Licences`. Each release also carries archives of the complete corresponding source.
