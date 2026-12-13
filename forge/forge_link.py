#!/usr/bin/env python3
"""Finish one package's ForgeCode object for the RISC OS Octave.

    forge_link.py PKG.o EXPORTS.txt OUT MERGE.ld

PKG.o is the package's "ld -r" object (build_forge.py). EXPORTS.txt lists
the names the Octave program and its shared libraries export (one per
line). Octave's loader resolves the package's undefined names against
those; a name it doesn't export (a libgcc helper such as __divsi3, or a
libstdc++/libgfortran function Octave itself never uses) is pulled into
the object here, from the toolchain's static libraries, member by member.

It also stamps the object with the Octave API it was built against
(riscos_forge_api = OCTAVE_API_VERSION from Octave's version.h), which
Octave's loader checks.  Environment: FORGE_INC (from make-include.sh).
"""
import os, subprocess, sys, tempfile, shutil

HOST = "arm-riscos-gnueabihf"
# Names the loader supplies or never looks up (R_ARM_NONE markers).
LOADER = {"__dso_handle", "__emutls_get_address", "__aeabi_unwind_cpp_pr0", "__aeabi_unwind_cpp_pr1",
          "__aeabi_unwind_cpp_pr2"}


def out(cmd):
    return subprocess.run(cmd, check=True, capture_output=True, text=True).stdout


def archives():
    libs = [out([f"{HOST}-gcc", "-print-libgcc-file-name"]).strip()]
    for n in ("libstdc++.a", "libgfortran.a", "libunixlib.a", "libm.a"):
        p = out([f"{HOST}-gcc", f"-print-file-name={n}"]).strip()
        if os.path.isabs(p) and os.path.exists(p):
            libs.append(os.path.realpath(p))
    return libs


def definitions(ar):
    """name -> member, for the global definitions in archive AR."""
    defs = {}
    member = None
    for line in out([f"{HOST}-nm", "-A", "--defined-only", ar]).splitlines():
        # archive:member: value type name
        parts = line.split()
        if len(parts) < 3:
            continue
        where, typ, name = parts[0], parts[-2], parts[-1]
        if typ in "TDBRVWi":
            m = where.rsplit(":", 2)[-2] if where.count(":") >= 2 else None
            if m and name not in defs:
                defs[name] = m
    return defs


def undefined(obj):
    names = set()
    for line in out([f"{HOST}-nm", "-u", obj]).splitlines():
        parts = line.split()
        if len(parts) == 2 and parts[0] == "U":
            names.add(parts[1])
    return names


def main():
    pkg, exports_file, dest, merge = sys.argv[1:5]
    exports = set(l.strip() for l in open(exports_file) if l.strip())
    libs = archives()
    defs = [(ar, definitions(ar)) for ar in libs]
    tmp = tempfile.mkdtemp()
    try:
        inc = os.path.join(os.environ["FORGE_INC"], "octave")
        api = None
        for line in open(os.path.join(inc, "version.h")):
            if line.startswith("#define OCTAVE_API_VERSION"):
                api = line.split('"')[1]
        if not api:
            sys.exit("forge_link.py: no OCTAVE_API_VERSION in version.h")
        stamp_c = os.path.join(tmp, "stamp.c")
        with open(stamp_c, "w") as f:
            f.write(f'const char riscos_forge_api[] = "{api}";\n')
        stamp_o = os.path.join(tmp, "stamp.o")
        subprocess.run([f"{HOST}-gcc", "-O2", "-fno-pic", "-mfpu=vfpv3", "-mfloat-abi=hard",
                        "-c", stamp_c, "-o", stamp_o], check=True)
        cur = os.path.join(tmp, "stamped.o")
        subprocess.run([f"{HOST}-ld", "-r", "--force-group-allocation", "-T", merge,
                        "-o", cur, pkg, stamp_o], check=True)
        pulled = []
        for rnd in range(8):
            need = sorted(n for n in undefined(cur) - exports - LOADER)
            todo = []
            for n in need:
                for ar, d in defs:
                    if n in d:
                        todo.append((ar, d[n]))
                        break
                else:
                    print(f"  {os.path.basename(pkg)}: nothing defines {n}")
            todo = sorted(set(todo) - set(pulled))
            if not todo:
                break
            objs = []
            for ar, m in todo:
                sub = os.path.join(tmp, f"{len(pulled)}")
                os.makedirs(sub)
                subprocess.run([f"{HOST}-ar", "x", ar, m], cwd=sub, check=True)
                objs.append(os.path.join(sub, m))
                pulled.append((ar, m))
            nxt = os.path.join(tmp, f"round{rnd}.o")
            subprocess.run([f"{HOST}-ld", "-r", "-o", nxt, cur] + objs, check=True)
            cur = nxt
        shutil.copyfile(cur, dest)
        print(f"{os.path.basename(dest)} ({api}): pulled in "
              + (", ".join(f"{os.path.basename(a)}({m})" for a, m in pulled) or "nothing"))
    finally:
        shutil.rmtree(tmp)


if __name__ == "__main__":
    main()
