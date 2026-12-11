#!/bin/bash
# 90-share.sh: install Octave's data tree (m-files, docstrings, fonts, tests,
# startup files) into $W/out/share.
set -e
. "$(dirname "$0")/env.sh"
B=$W/build-octave; cd $B
D=$W/out/destdir; rm -rf $D
printf 'print-pkg-add:\n\t@echo $(PKG_ADD_FILES) $(DLDFCN_PKG_ADD_FILE)\nprint-tst:\n\t@echo $(LIBINTERP_TST_FILES) $(LIBOCTAVE_TST_FILES)\n' > /tmp/riscos-sh.mk
make libinterp/DOCSTRINGS scripts/DOCSTRINGS \
  $(make -s -f Makefile -f /tmp/riscos-sh.mk print-pkg-add) \
  $(make -s -f Makefile -f /tmp/riscos-sh.mk print-tst)
# install-data also tries to install programs and icons that are not built
# for RISC OS; -k carries on past those, and the data parts install.
make -k install-data DESTDIR=$D || true
make install-startup-files install-pkg-add install-built-in-docstrings DESTDIR=$D
make -C test all
make -C test install-data DESTDIR=$D
# Empty PKG_ADD files (install-pkg-add skips them; Octave reads them if present).
for f in $(make -s -f Makefile -f /tmp/riscos-sh.mk print-pkg-add); do
  case $f in scripts/*) t=$D/octave/share/octave/11.3.0/m/${f#scripts/}
    [ -f "$t" ] || { mkdir -p "$(dirname "$t")"; : > "$t"; } ;; esac
done
rm -rf $W/out/share && mkdir -p $W/out/share
cp -r $D/octave/share/octave $W/out/share/
echo "share tree in $W/out/share/octave"
