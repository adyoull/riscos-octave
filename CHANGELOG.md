# Changes

## Unreleased (next: 11.3.0-riscos4)
New:
- **Octave Forge packages**, compiled code included: control 4.3.0 (with SLICOT), signal 1.4.9, statistics 2.1.4, optim 1.6.3, image 2.20.2, io 2.7.2, struct 1.0.18 and datatypes 1.6.3. They live in a `Forge` folder beside `!Octave` (both in a folder called `Octave`); `pkg list` finds them with no install step, and `pkg load` loads a package's compiled functions with Octave's own loader (no `dlopen`). Packages are stamped with the Octave API version, so they work with every build of the same Octave version. `pkg unload` removes a package's functions.
- **`jsonencode` and `jsondecode`**, through RapidJSON.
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
