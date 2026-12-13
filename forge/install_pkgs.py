#!/usr/bin/env python3
"""Lay out the Octave Forge packages the way pkg install would (copy_files
and create_pkgadddel in scripts/pkg/private/install.m), as FORGE/NAME, the
RISC OS Octave's Forge folder (beside !Octave).  pkg list finds every
folder there that holds packinfo/DESCRIPTION; no list file is needed.
The compiled code (ForgeCode) is added by forge_link.py.  No package code
is run.

Usage: install_pkgs.py FORGE
Environment: FORGE_SRC (the unpacked packages).
"""
import os, re, shutil, sys, glob

SRC = os.environ["FORGE_SRC"]
PKGS = ["control-4.3.0", "signal-1.4.9", "io-2.7.2", "struct-1.0.18",
        "statistics-release-2.1.4", "optim-1.6.3", "image-2.20.2",
        "datatypes-1.6.3"]

def desc_field(text, key):
    m = re.search(rf"^{key}:\s*(.*)$", text, re.M | re.I)
    return m.group(1).strip() if m else None

def extract(path, nm, pats):
    out = []
    for ln in open(path, errors="replace"):
        for p in pats:
            m = re.match(p, ln.rstrip("\n"))
            if m:
                out.append(m.group(1) + "\n")
    return out

def main(root):
    os.makedirs(root, exist_ok=True)
    for pk in PKGS:
        src = os.path.join(SRC, pk)
        d = open(os.path.join(src, "DESCRIPTION"), errors="replace").read()
        name = desc_field(d, "Name").lower(); ver = desc_field(d, "Version")
        dest = os.path.join(root, name)
        if os.path.exists(dest):
            shutil.rmtree(dest)
        shutil.copytree(os.path.join(src, "inst"), dest)
        pi = os.path.join(dest, "packinfo"); os.makedirs(pi)
        for f, req in [("DESCRIPTION", 1), ("COPYING", 1), ("CITATION", 0),
                       ("NEWS", 0), ("ONEWS", 0), ("ChangeLog", 0),
                       ("INDEX", 0), ("on_uninstall.m", 0)]:
            p = os.path.join(src, f)
            if os.path.exists(p):
                shutil.copy(p, pi)
            elif req:
                sys.exit(f"{pk}: no {f}")
        if not os.path.exists(os.path.join(pi, "INDEX")):
            # write_index: every function file at the top of inst
            fns = sorted(os.path.splitext(f)[0] for f in os.listdir(dest)
                         if f.endswith((".m", ".oct", ".mex")))
            with open(os.path.join(pi, "INDEX"), "w") as f:
                f.write(f"{name} >> {desc_field(d, 'Title') or name}\n"
                        f"{name}\n" + "".join(f"  {x}\n" for x in fns))
        if os.path.isdir(os.path.join(src, "doc")):
            shutil.copytree(os.path.join(src, "doc"), os.path.join(dest, "doc"))
        # PKG_ADD / PKG_DEL: inst's own file (already copied), then the
        # "## PKG_ADD:" lines of inst/*.m, then the top-level file.  The
        # src/*.cc lines (autoloads of .oct files) are left out: those
        # functions are registered when ForgeCode is loaded.
        for nm in ["PKG_ADD", "PKG_DEL"]:
            lines = []
            for m in sorted(glob.glob(os.path.join(src, "inst", "*.m"))):
                lines += extract(m, nm, [rf"^[#%][#%]* *{nm}: *(.*)$"])
            top = os.path.join(src, nm)
            if os.path.exists(top):
                lines += open(top).readlines()
            f = os.path.join(dest, nm)
            if lines:
                with open(f, "a") as fh:
                    fh.writelines(lines)
            if os.path.exists(f) and os.path.getsize(f) == 0:
                os.unlink(f)
        print(f"installed {name}-{ver}")

if __name__ == "__main__":
    main(sys.argv[1])
