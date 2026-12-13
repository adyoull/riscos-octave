#!/usr/bin/env python3
"""Compile the Octave Forge packages' C, C++ and Fortran code for the RISC OS
Octave, one relocatable object per package (OUTDIR/<package>.o).

Each package's .oct file is a "module": its sources are compiled with
-DOCTAVE_DLD_AS_BUILTIN (DEFUN_DLD becomes DEFUN), linked with ld -r, and
every global symbol except its F<name> entry points and weak (template,
inline) definitions is made local, so modules can't clash (as separate
.oct files can't).  The modules of a package are then linked into one
object with a generated riscos_forge_install (symbol_table&), which
registers the entry points with their docstrings.  forge_link.py finishes
each object as the package's ForgeCode file, which Octave loads itself
when the package is loaded (libinterp/corefcn/riscos-forge-load.cc).

Usage: build_forge.py OUTDIR
Environment: FORGE_SRC (the unpacked packages), FORGE_INC (from
make-include.sh), SYS (the sysroot).
"""
import os, re, subprocess, sys, glob, shutil

SRC = os.environ["FORGE_SRC"]
CFG = os.path.join(os.path.dirname(os.path.abspath(__file__)), "cfg")
INC = os.environ["FORGE_INC"]
SYS = os.environ["SYS"]
HOST = "arm-riscos-gnueabihf"
ARCH = "-O2 -mfpu=vfpv3 -mfloat-abi=hard -fstack-clash-protection -fno-pic"
CXXF = (f"-std=gnu++17 -I{INC} -I{INC}/octave -I{SYS}/include "
        f"-DOCTAVE_DLD_AS_BUILTIN -pthread {ARCH} -w")
CF = f"-I{SYS}/include {ARCH} -w"
FF = f"{ARCH} -w -fallow-argument-mismatch"

def P(pkg, *f):
    return os.path.join(SRC, pkg, *f)

def modules():
    m = []   # (package, module name, [sources], extra flags)
    s = "signal-1.4.9/src"
    for n in ["__fwht__", "__ultrwin__", "medfilt1", "remez", "sosfilt",
              "upfirdn"]:
        m.append(("signal", n, [f"{s}/{n}.cc"], ""))
    m.append(("signal", "cl2bp", [f"{s}/cl2bp.cc", f"{s}/cl2bp_lib.cc"], ""))
    m.append(("signal", "firpm", [f"{s}/firpm.cc", f"{s}/mmfir.c"], ""))

    s = "io-2.7.2/src"
    for n in ["csvexplode", "csv2cell", "csvconcat", "cell2csv", "col2num",
              "num2col"]:
        m.append(("io", n, [f"{s}/{n}.cc"], ""))

    s = "struct-1.0.18/src"
    for n in ["fields2cell", "fieldempty", "structcat", "cell2fields"]:
        m.append(("struct", n, [f"{s}/{n}.cc", f"{s}/error-helpers.cc"],
                  f"-I{CFG}/struct -DHAVE_CONFIG_H"))

    s = "optim-1.6.3/src"
    for n in ["__bfgsmin", "numgradient", "numhessian", "__disna_optim__",
              "__max_nargin_optim__"]:
        m.append(("optim", n, [f"{s}/{n}.cc", f"{s}/error-helpers.cc"],
                  f"-I{CFG}/optim -DHAVE_CONFIG_H -include octave/oct.h -include octave/interpreter.h -include octave/pt-misc.h"))

    s = "image-2.20.2/src"
    fl = f"-I{CFG}/image -DHAVE_CONFIG_H"
    for n in ["__spatial_filtering__", "__bilateral__", "__eps__",
              "__custom_gaussian_smoothing__", "__boundary__",
              "__graycomatrix__", "__text_to_pixels__", "bwfill",
              "rotate_scale", "hough_line", "graycomatrix_old", "bwdist",
              "intlut", "nonmax_suppress"]:
        m.append(("image", n, [f"{s}/{n}.cc"], fl))
    for n in ["conndef", "bwlabeln", "imreconstruct", "bwconncomp",
              "watershed"]:
        m.append(("image", n, [f"{s}/{n}.cc", f"{s}/connectivity.cc"], fl))
    m.append(("image", "imerode", [f"{s}/imerode.cc", f"{s}/strel.cc"], fl))

    s = "statistics-release-2.1.4/src"
    for n in ["editDistance", "libsvmread", "libsvmwrite", "fcnntrain",
              "fcnnpredict", "gamtrain", "gampredict", "gamboosttrain",
              "gamboostpredict", "gamboostpairs", "gamboostinter",
              "__lbfgs__", "__bhtsne__", "__knnselect__", "__knnbrute__",
              "treetrain", "treepredict", "__treeprune__", "__shapleytree__",
              "__nomdist__"]:
        m.append(("statistics", n, [f"{s}/{n}.cc"], ""))
    for n in ["svmpredict", "svmtrain"]:
        m.append(("statistics", n, [f"{s}/{n}.cc", f"{s}/svm.cpp",
                                    f"{s}/svm_model_octave.cpp"], ""))

    s = "datatypes-1.6.3/src"
    m.append(("datatypes", "__datetime__",
              [f"{s}/__datetime__.cc", f"{s}/tz.cpp"],
              f"-I{P(s, 'date')} -DHAS_REMOTE_API=0 -DUSE_OS_TZDB=0 "
              "'-DINSTALL=<Octave$Dir>/share'"))
    for n in ["__table2ods__", "__ods2table__", "__xlsx2table__"]:
        m.append(("datatypes", n, [f"{s}/{n}.cc", f"{s}/ods/pugixml.cpp",
                                   f"{s}/ods/miniz.c"],
                  f"-I{P(s, 'ods')} -D_LARGEFILE64_SOURCE"))
    m.append(("datatypes", "__table2xlsx__",
              [f"{s}/__table2xlsx__.cc", f"{s}/ods/miniz.c"],
              f"-I{P(s, 'ods')} -D_LARGEFILE64_SOURCE"))
    for n in ["__ldml__", "__table2csv__", "__csv2table__", "__ckeyHash__",
              "__nkeyHash__", "__json2dictionary__", "__dictionary2json__"]:
        m.append(("datatypes", n, [f"{s}/{n}.cc"], ""))

    s = "control-4.3.0/src"
    fl = f"-I{CFG}/control -DHAVE_CONFIG_H"
    slicot = sorted(glob.glob(P(s, "slicot", "src", "*.f"))
                    + glob.glob(P(s, "slicot", "src", "lapack_aux", "*.f"))
                    + glob.glob(P(s, "*.f")))
    # The package's own TB01ZD.f replaces SLICOT's.
    slicot = [f for f in slicot
              if not (os.path.basename(f) == "TB01ZD.f" and "/slicot/" in f)]
    slicot = [os.path.relpath(f, SRC) for f in slicot]
    m.append(("control", "__control_slicot_functions__",
              [f"{s}/__control_slicot_functions__.cc", f"{s}/common.cc"]
              + slicot, fl))
    m.append(("control", "__control_helper_functions__",
              [f"{s}/__control_helper_functions__.cc"], fl))
    return m

def run(cmd):
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True)
    if r.returncode:
        sys.stderr.write(cmd + "\n" + r.stdout + r.stderr)
        raise SystemExit(1)
    return r.stdout

# --- DEFUN_DLD scanning --------------------------------------------------

def included_sources(path, seen):
    if path in seen or not os.path.exists(path):
        return
    seen.append(path)
    txt = open(path, errors="replace").read()
    for inc in re.findall(r'#\s*include\s+"([^"]+\.(?:cc|cpp))"', txt):
        included_sources(os.path.join(os.path.dirname(path), inc), seen)

def split_args(txt, start):
    """From txt[start] just after '(', return (list of top-level argument
    strings, index after the closing ')')."""
    args, depth, i, cur = [], 0, start, []
    while i < len(txt):
        c = txt[i]
        if c == '"':
            j = i + 1
            while txt[j] != '"':
                j += 2 if txt[j] == '\\' else 1
            cur.append(txt[i:j + 1]); i = j + 1; continue
        if c == "'":
            j = i + 1
            while txt[j] != "'":
                j += 2 if txt[j] == '\\' else 1
            cur.append(txt[i:j + 1]); i = j + 1; continue
        if txt.startswith("//", i):
            j = txt.index("\n", i); i = j; continue
        if txt.startswith("/*", i):
            i = txt.index("*/", i) + 2; continue
        if c in "([{":
            depth += 1
        elif c in ")]}":
            if depth == 0:
                args.append("".join(cur).strip())
                return args, i + 1
            depth -= 1
        elif c == "," and depth == 0:
            args.append("".join(cur).strip()); cur = []; i += 1; continue
        cur.append(c); i += 1
    raise ValueError("unterminated macro")

def defuns(paths):
    out = []   # (kind, name, doc literal text)
    for p in paths:
        txt = open(p, errors="replace").read()
        for mo in re.finditer(r'\b(DEFUN_DLD|DEFMETHOD_DLD|DEFUNX_DLD)\s*\(', txt):
            kind = mo.group(1)
            # skip the macro definitions themselves, if any
            if txt[:mo.start()].rstrip().endswith("#define"):
                continue
            args, _ = split_args(txt, mo.end())
            if kind == "DEFUNX_DLD":
                name = args[0].strip().strip('"'); fname = args[1].strip()
                doc = args[-1]
                out.append(("fun", name, fname, doc))
            elif kind == "DEFMETHOD_DLD":
                out.append(("meth", args[0], "F" + args[0], args[-1]))
            else:
                out.append(("fun", args[0], "F" + args[0], args[-1]))
    return out

# --- build ---------------------------------------------------------------

def main(outdir):
    os.makedirs(outdir, exist_ok=True)
    objdir = os.path.join(outdir, "obj"); os.makedirs(objdir, exist_ok=True)
    mods = modules()
    fortran_done = {}
    entries = []      # (pkg, kind, name, fname, doc)
    modobjs = []
    for pkg, mod, srcs, extra in mods:
        objs = []
        for s in srcs:
            path = os.path.join(SRC, s)
            base = re.sub(r"[^A-Za-z0-9_]", "_", s)
            o = os.path.join(objdir, base + ".o")
            if s.endswith(".f"):
                if s not in fortran_done:
                    if not os.path.exists(o):
                        run(f"{HOST}-gfortran {FF} -c '{path}' -o '{o}'")
                    fortran_done[s] = o
                objs.append(o); continue
            if not os.path.exists(o) or os.path.getmtime(o) < os.path.getmtime(path):
                d = os.path.dirname(path)
                if s.endswith(".c"):
                    run(f"{HOST}-gcc {CF} -I'{d}' {extra} -c '{path}' -o '{o}'")
                else:
                    run(f"{HOST}-g++ {CXXF} -I'{d}' {extra} -c '{path}' -o '{o}'")
            objs.append(o)
        # module object
        mo = os.path.join(objdir, f"mod_{pkg}_{mod}.o")
        with open(mo + ".list", "w") as f:
            f.write("\n".join(objs) + "\n")
        run(f"{HOST}-ld -r -o '{mo}' @'{mo}.list'")
        # entry points
        scan = []
        for s in srcs:
            if s.endswith((".cc", ".cpp")):
                included_sources(os.path.join(SRC, s), scan)
        ds = defuns(scan)
        if not ds:
            print(f"warning: no DEFUN_DLD in {pkg}/{mod}")
        nm = run(f"{HOST}-nm '{mo}'")
        nmc = run(f"{HOST}-nm -C '{mo}'")
        keep = []
        for (l1, l2) in zip(nm.splitlines(), nmc.splitlines()):
            f1 = l1.split(); f2 = l2.split(None, 2)
            if len(f1) < 3:
                continue
            if f1[1] in "WVu":
                # weak (COMDAT template/inline) definitions stay global, so
                # the linker merges them as usual
                keep.append(f1[2]); continue
            if f1[1] not in "TDBR":
                continue
            for kind, name, fname, doc in ds:
                if f2[2].startswith(fname + "("):
                    keep.append(f1[2])
        with open(mo + ".keep", "w") as f:
            f.write("\n".join(keep) + "\n")
        run(f"{HOST}-objcopy --keep-global-symbols='{mo}.keep' '{mo}'")
        defined = set()
        for l2 in nmc.splitlines():
            f2 = l2.split(None, 2)
            if len(f2) == 3 and f2[1] in "TDBR":
                defined.add(f2[2].split("(")[0])
        for kind, name, fname, doc in ds:
            if fname in defined:
                entries.append((pkg, kind, name, fname, doc))
            else:
                print(f"  (not built: {name})")
        modobjs.append(mo)
        print(f"{pkg:11s} {mod:32s} {len(ds)} functions")

    # one loadable object per package
    merge = os.path.join(outdir, "merge.ld")
    with open(merge, "w") as f:
        f.write("""SECTIONS
{
  .text : { *(.text .text.* .gnu.linkonce.t.*) }
  .ARM.extab : { *(.ARM.extab .ARM.extab.* .gnu.linkonce.armextab.*) }
  .ARM.exidx : { *(.ARM.exidx .ARM.exidx.* .gnu.linkonce.armexidx.*) }
  .rodata : { *(.rodata .rodata.* .gnu.linkonce.r.*) }
  .data.rel.ro : { *(.data.rel.ro .data.rel.ro.*) }
  .init_array : { *(SORT_BY_INIT_PRIORITY(.init_array.*)) *(.init_array) }
  .fini_array : { *(SORT_BY_INIT_PRIORITY(.fini_array.*)) *(.fini_array) }
  .data : { *(.data .data.* .gnu.linkonce.d.*) }
  .bss : { *(.bss .bss.* .gnu.linkonce.b.*) *(COMMON) }
}
""")
    pkgs = sorted({e[0] for e in entries} | {m[0] for m in mods})
    for pkg in pkgs:
        inst = os.path.join(outdir, f"install-{pkg}.cc")
        pe = [e for e in entries if e[0] == pkg]
        with open(inst, "w") as f:
            f.write(f"// Generated by build_forge.py: the {pkg} package's compiled\n"
                    "// functions, registered when the RISC OS Octave loads them.\n"
                    "#include <octave/oct.h>\n#include <octave/ov-builtin.h>\n"
                    "#include <octave/symtab.h>\n#include <octave/interpreter.h>\n\n")
            seen = set()
            for _, kind, name, fname, doc in pe:
                if fname in seen:
                    continue
                seen.add(fname)
                if kind == "meth":
                    f.write(f"extern octave_value_list {fname} (octave::interpreter&, "
                            "const octave_value_list&, int);\n")
                else:
                    f.write(f"extern octave_value_list {fname} (const octave_value_list&, int);\n")
            f.write('\nextern "C" int\nriscos_forge_install (octave::symbol_table& symtab)\n{\n')
            done = set()
            for _, kind, name, fname, doc in pe:
                if name in done:
                    continue
                done.add(name)
                f.write(f'  symtab.install_built_in_function ("{name}", octave_value '
                        f'(new octave_builtin (::{fname}, "{name}", "{pkg} package",\n'
                        f'    {doc if doc else chr(34)*2})));\n')
            f.write(f"  return {len(done)};\n}}\n")
        io = os.path.join(objdir, f"install-{pkg}.o")
        run(f"{HOST}-g++ {CXXF} -c '{inst}' -o '{io}'")
        pmods = [os.path.join(objdir, f"mod_{p}_{m}.o") for p, m, s, x in mods if p == pkg]
        out = os.path.join(outdir, f"{pkg}.o")
        with open(out + ".list", "w") as f:
            f.write("\n".join(pmods + [io]) + "\n")
        run(f"{HOST}-ld -r --force-group-allocation -T '{merge}' -o '{out}' @'{out}.list'")
        print(f"{pkg}: {len(done)} functions -> {out}")
    with open(os.path.join(outdir, "functions.txt"), "w") as f:
        for pkg, kind, name, fname, doc in entries:
            f.write(f"{pkg} {name}\n")

if __name__ == "__main__":
    main(sys.argv[1])
