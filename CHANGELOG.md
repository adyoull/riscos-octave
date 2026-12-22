# Changes

## 11.3.0-riscos12 (23 December 2026)
Multicore (MWC):
- With MWC loaded, Octave's Wimp_Poll uses MWC's forward word as its poll word, so when one of Octave's threads on a worker core needs core 0, Octave gets its turn at once instead of at the next key press or redraw. Without MWC (or with `Octave$NoMWC`) nothing changes.
- Sound played in the background with `play` keeps playing while Octave waits at the prompt. It used to slow down there, often to about a quarter of its speed on an ARMX6, with or without MWC.
- The threads have names in MWC's !Cores: "BLAS 1", "BLAS 2"… for OpenBLAS's threads and "Octave signals" for the signal watcher.

Built with UnixLib 5.0.3.16.

## 11.3.0-riscos11 (20 December 2026)
Fixed:
- `xlsread ("name", ...)` without the file's extension failed with "flist(2): out of bound" (or returned nothing); sheet names are now matched without regard to case (`"sheet1"` finds `Sheet1`), as in Excel and MATLAB. Both are upstream io bugs. Reported by Norman Lawrence.
- `pkg load io` and `xlsread` no longer start Java (and !OpenJDK's OpenJDKLink) just to look for Java spreadsheet readers; the built-in reader needs none. io now looks for Java spreadsheet libraries (jar files) in a RISC OS place: a folder called `Java` beside `!Octave` and `Forge` in the Octave folder, or the folder `OCTAVE_IO_JAVALIBS` names. It starts Java and loads them only if there are some (it used to search Unix and Windows folders). New built-in `__java_running__ ()` tells whether Java is running without starting it.

## 11.3.0-riscos10 (19 December 2026)
New:
- **Java.** `javaObject`, `javaMethod`, `javaArray`, `java_get`/`java_set`, `javaaddpath`, `javaclasspath`, `usejava ("jvm")` and Java exceptions as Octave errors work with **!OpenJDK 25.0.5-riscos1.2 or later**. Octave doesn't run a Java VM itself. Instead, libjdklink (from the RISC OS OpenJDK port, in `!Octave.lib`) passes each Java call to !OpenJDK's OpenJDKLink task, which starts on the first Java call. It quits by itself 2 minutes after the last program has finished with it (`OpenJDK$LinkLinger`). Octave keeps the desktop running while it waits for Java, and rests the machine during long Java calls.
  - Without !OpenJDK, Octave starts as before and Java calls give "Java isn't available: Java needs !OpenJDK …".
  - If OpenJDKLink is quit while Octave uses it, the next Java call says "Java stopped: …" and the one after starts Java again.
  - Each Java call goes to another task, so keep bulk work on the Java side. One call takes about 15 ms on a Pi 4, and 75 ms on an ARMX6.
  - Not yet: Java calling back into Octave (listeners and callbacks).
  - `Octave$JavaTrace` (a file name) logs Octave's side of each Java wait, for reports.
- `*Set Octave$RunFile name ` with a trailing space now works.

Built with UnixLib 5.0.3.14 and libjdklink 1.5.

## 11.3.0-riscos9 (18 December 2026)
New:
- **Tab completion** in the console: Tab completes the word before the cursor with function, variable and keyword names, and with file and folder names (a `/` follows a folder). If several fit, Tab fills in what they share, or lists them.
- **HDF5**: `save -hdf5` and `load` of HDF5 files, and **MATLAB v7.3 `.mat` files** (HDF5 1.14.6).
- **Sound files**: `audioread`, `audiowrite` and `audioinfo` (libsndfile 1.2.2: WAV, AIFF, AU and other uncompressed formats; not FLAC, Ogg or MP3).
- **Playing sound**: `sound`, `soundsc`, `audioplayer` and `playblocking` play through UnixLib's `/dev/dsp` (PortAudio 19.7.0, OSS). `audiodevinfo` lists the output. Recording (`audiorecorder`) isn't possible: RISC OS's `/dev/dsp` only plays.
- **The internet**: `urlread`, `urlwrite`, `webread` and `webwrite` (libcurl 8.11.1), with **https through the AcornSSL module**: AcornSSL checks the certificates, and asks you if it can't. Octave keeps the desktop going while a secure connection is made. `webread` returns JSON as text, as on other systems: `jsondecode (webread (url))` gives a struct.
- **Spreadsheets** (from Norman Lawrence's report): `xlsread`, `xlswrite`, `xlsfinfo`, `odsread` and `odswrite` from the io package now work. The package unpacked .xlsx and .ods files with the `unzip` and `zip` commands, which RISC OS doesn't have; it now uses Octave's own `unzip` and `zip` (SparkFS). The old binary .xls format needs Java, so it still can't be read: save it as .xlsx or .ods.
- `unzip`/`zip`/`tar` now handle names with `[`, `]`, `*` or `?` (every .xlsx has `[Content_Types].xml`).

Built with UnixLib 5.0.3.14.

## 11.3.0-riscos8 (16 December 2026)
From Jean-Michel Brück's reports on riscos7:
- **Closing the console no longer quits Octave**: it only hides the console; click Octave's icon bar icon to bring it back, and choose Quit from its menu to leave.
- The windows are titled **Octave console** and **Octave Study**.
- **StrongED's Run in Octave (F10)** calls `!Octave.OctRun` directly, and `!Run` sets `*Octave` too, so an older copy of Octave seen by the Filer can't take it over (the script then didn't find its files). StrongED asks once more whether to allow the action.
- **Moving a figure on the Pi with GPU present** showed the window that had been under it: a moved figure is now drawn again in its new place.

## 11.3.0-riscos7 (14 December 2026)
From Jean-Michel Brück's reports on riscos6:
- **Run a script in the Octave that's running**: `*Octave NAME/m` (from a task window, an Obey file or another program's run button) hands the script to the running Octave, as a drag onto its icon bar icon does, so it sees and adds to the variables already there. If Octave isn't running it is started and runs the script when ready (`Octave$RunFile`). The small helper `!Octave.OctRun` does this (source in `tools/octrun`).
- The StrongED mode has **Run in Octave** (F10, and a toolbar button): it saves the script and runs it with `*Octave`.
- **Figures are up to date with GPU present** (the Pi): the screen showed the frame before the last one, so a plot changed by a button stayed one click behind and Reset view only showed after moving the window. Octave now draws a figure once more after each change, and again whenever the Wimp redraws it. !MesaLibs 29 fixes this itself, so with it (it sets `MesaLibs$Version`) Octave doesn't do the extra drawing; `*Set Octave$PresentFix 0` or `1` turns it off or on whatever the version.
- **Reset view** goes back to how the plot was before you first turned, zoomed or moved it (a turned 2-D plot goes back to 2-D; limits set by the script stay).
- Dragging a figure's **scroll bar** no longer zooms (it gave "data values greater than float capacity"); its arrows zoom round the middle of the plot.
- StrongED's **Send block to caret** runs each line (a line feed now ends a line in the console).
- The mode's installer now brings an older copy of the Octave mode up to date (only files newer than the ones there are copied, so your own edits are kept).

## 11.3.0-riscos6 (13 December 2026)
From the first reports on riscos5:
- **Figures no longer go black** when they're uncovered on a Raspberry Pi with GPU present: a figure that wasn't the last one drawn is drawn again.
- **New figures cascade**: each opens a little below and right of the last, instead of exactly on top of it.
- **Choose your editor**: Editor on the console's menu (Automatic, StrongED, Zap, Edit) decides where `edit` and New open scripts. If the editor is running it gets the file.
- **Choose where Octave starts**: Start Octave here, on the Files window's menu, makes Octave start in that folder.
- Choices are kept in `<Choices$Write>.Octave.Choices`. `Octave$Editor` and `Octave$StartDir` override them.
- The Draw export screenshot that the riscos5 notes and forum post showed is now in the repository.

## 11.3.0-riscos5 (13 December 2026)
New:
- **Side by side**, on the icon bar menu: your script in its editor down the left of the screen, the figures top right (the current one in front), and the console and Workspace below them, so you can see the code, its variables and its output together.
- **`edit` opens StrongED** when the Filer has seen it, even if another editor was started later (`New` and the Files window too). If StrongED is already running, the file goes to it rather than starting a second copy.
- **Draw and Sprite export.** Save as... on a figure's menu is now a RISC OS save box: choose Draw file, Sprite, PNG, JPEG, PDF, SVG or EPS, then drag the icon to a Filer window, onto Octave's Files window, or straight into Draw or Paint. A Draw file keeps lines, surfaces and text (in RISC OS fonts) as Draw objects you can edit. `print -ddraw` and `print -dsprite` do the same from scripts. Draw files come from a new RISC OS Draw back end in gl2ps.
- **A StrongED mode for Octave scripts**, in `!Octave.StrongED.Octave`: keywords, functions, constants, strings and comments in their own colours, indenting, and a list of the functions in a file (F2). The first time Octave starts it copies the mode into StrongED's user modes, if it isn't already there.
- **Octave Forge packages**, compiled code included: control 4.3.0 (with SLICOT), signal 1.4.9, statistics 2.1.4, optim 1.6.3, image 2.20.2, io 2.7.2, struct 1.0.18 and datatypes 1.6.3. They live in a `Forge` folder beside `!Octave` (both in a folder called `Octave`); `pkg list` finds them with no install step, and `pkg load` loads a package's compiled functions with Octave's own loader (no `dlopen`). Packages are stamped with the Octave API version, so they work with every build of the same Octave version. `pkg unload` removes a package's functions.
- **`jsonencode` and `jsondecode`**, through RapidJSON.
- The zip now holds a folder called `Octave`, with `!Octave` and `Forge` side by side. Keep them together.
- User guide: a new chapter on the packages (chapter 20), and sections on StrongED and Side by side (chapter 6).
- A seasonal example, `xmastree.m`: a Christmas tree drawn from formulae (a cone with a wavy edge, a helix of tinsel, lights on a second helix, a polar star and snow).
- datatypes' `datetime` takes the time zone from `Octave$TimeZone`, else from the RISC OS territory (Europe/London for the UK).

## 11.3.0-riscos3 (12 December 2026)
Fixes:
- **The zip now unpacks correctly with SparkFS.** Octave's class folders (such as `@inline`) came out of SparkFS as `=inline`, and Octave then failed at start-up with "'fobj' undefined" errors. They are now in the zip as `_inline`, the name UnixLib and Octave on RISC OS use. This affected the riscos1 and riscos2 zips.

New:
- **Vector output from `print` and `saveas`:** PDF, EPS, PostScript, SVG and TikZ, through gl2ps 1.4.2 (there is no Ghostscript on RISC OS). Translucent grid lines are mixed with the background in PDF and EPS, and PDF text is aligned as on screen.


## 11.3.0-riscos2 (12 December 2026)
The desktop front end now does what Octave's own GUI does for scripts.

New:
- Dialog boxes from scripts: `questdlg`, `inputdlg`, `listdlg`, `msgbox`, `errordlg`, `warndlg`, `helpdlg`, `waitbar`, `uigetfile`, `uiputfile` and `uigetdir`, as RISC OS windows in the desktop font. Files go in and out by dragging, the RISC OS way.
- Controls in figures: `uicontrol` (push and toggle buttons, check boxes, radio buttons, sliders, edit fields, pop-up menus, lists, text), `uipanel` and `uibuttongroup`, with their callbacks.
- `uimenu` and `uicontextmenu`, `uitable` with editable cells, `uipushtool` and `uitoggletool` on the figure's toolbar.
- Figure mouse and key callbacks (`WindowButtonDownFcn`, `ButtonDownFcn`, `KeyPressFcn` and the rest), so `ginput` works.
- A Debug window: breakpoints by double-click, Step, Step in, Step out, Continue, Quit debug. It follows `dbstop` and `keyboard`.
- A variable editor: `openvar`, or double-click in the Workspace window; edit cells, open fields and cells.
- User guide: two new chapters (dialog boxes and controls; the debugger and variable editor). New examples: `uitest.m` and `dbgdemo.m`.

Fixes:
- Dashed and dotted lines were drawn solid on the Raspberry Pi. Octave now draws the dashes itself.
- A new script saved into the current folder wasn't found until Octave was restarted, because RISC OS discs don't update a folder's date. The current folder and your own folders are now read again each time.
- A figure window is never narrower than its toolbar.
- Panels and button groups left at the default grey now take the figure's colour, so radio buttons in a group no longer sit on a grey box.
- Built with UnixLib 5.0.3.13.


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
