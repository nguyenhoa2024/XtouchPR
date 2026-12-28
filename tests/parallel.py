# parallel.py [-j N] [words…]: runs tests/run-automation.sh in pieces at the same time (one piece per "# 3…" section), every piece in a folder of its own. With words: only pieces whose
# text contains one of them. Prints each failing piece with the end of its output. Engine programs can delete files and send signals: the whole run happens in a box where only the
# work folder can be changed (tests/box.sh explains; needs bwrap).
import atexit, fcntl, os, re, shutil, signal, subprocess, sys, tempfile, time
from concurrent.futures import ThreadPoolExecutor
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); os.chdir(root)
args = sys.argv[1:]
# The machine also runs servers: lowest useful priority, at most a third of the processors (MOC_TEST_CPUS=n for another number, 0 = no limit), and one regression at a time.
cpus = sorted(os.sched_getaffinity(0)); use = int(os.environ.get("MOC_TEST_CPUS") or max(2, os.cpu_count() // 3)); jobs = 12
if 0 < use < len(cpus): os.sched_setaffinity(0, cpus[-use:]); jobs = use
if os.nice(0) < 15: os.nice(15 - os.nice(0))
os.environ["MOC_GENTLE"] = "1"
lock = open(os.path.join("/tmp", "moc-tests-%d.lock" % os.getuid()), "w")
try: fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
except OSError: print("waiting for another regression on this machine", flush=True); fcntl.flock(lock, fcntl.LOCK_EX)
if "-j" in args: i = args.index("-j"); jobs = int(args[i + 1]); del args[i:i + 2]
lines = open("tests/run-automation.sh", encoding="utf-8").read().split("\n")
depth, cuts = 0, []
for n, l in enumerate(lines):
    if re.match(r"# 3\S*\)", l) and depth == 0: cuts.append(n)
    if re.match(r"(if|for|while|case)\b", l) and not re.search(r"\b(fi|done|esac)\s*(#.*)?$", l): depth += 1
    if re.match(r"(fi|done|esac)\b", l) or re.match(r"else .*; fi$", l): depth -= 1
head = "\n".join(lines[:cuts[0]]); first = next(i for i, l in enumerate(lines) if l.startswith("# 1)"))
base = "\n".join(lines[:first])                                         # options, folder, LUA
defs = "\n".join(l for l in lines[first:] if re.match(r"[a-z_]+\(\) \{.*\}\s*$", l) or re.match(r"[A-Z]+=[^(]", l))
pieces = [("start", "\n".join(lines[first:cuts[0]]))] + [(lines[a][2:70], "\n".join(lines[a:b])) for a, b in zip(cuts, cuts[1:] + [len(lines)])]
# A long "if swiftc" block is one suite after another, each ending with its PASS line: its assignments go to all of them.
split = []
for name, text in pieces:
    m = re.match(r"((?:#.*\n)*)if command -v swiftc >/dev/null 2>&1; then\n(.*?)\nelse\n.*?\nfi\n?(.*)$", text, re.S)
    if not m or m[2].count('echo "PASS') < 4: split.append((name, text)); continue
    body = m[2].split("\n"); shared = "\n".join(l for l in body if re.match(r"  [A-Z_]+=", l)); part = []
    for l in body:
        if not re.match(r"  [A-Z_]+=", l): part.append(l)
        if re.match(r'  echo "PASS', l): split.append((name.split(")")[0] + ") " + l.strip()[6:66], shared + "\n" + "\n".join(part))); part = []
    if any(x.strip() for x in part): split.append((name + " (rest)", shared + "\n" + "\n".join(part)))
    # A suite that uses a file another one has built stays with it.
    mine = [p for p in split if p[1].startswith(shared + "\n")]; split = [p for p in split if p not in mine]; owner, groups = {}, []
    for title, t in mine:
        names = {x for x in ("mz", "xo") if re.search(r'\$dir"?/' + x + r"\b", t)}; deps = sorted({owner[x] for x in names if x in owner}); g = deps[0] if deps else len(groups)
        if not deps: groups.append([title, ""])
        for d in deps[1:]: groups[g][1] += groups[d][1]; groups[d][1] = ""; owner = {k: g if v == d else v for k, v in owner.items()}
        groups[g][1] += "\n" + t; owner.update({x: g for x in names})
    split += [(t, shared + "\n" + x) for t, x in groups if x]
    if m[3].strip(): split.append((name + " (after)", m[3]))
pieces = split
if args: pieces = [p for p in pieces if any(w.lower() in p[1].lower() for w in args)]
for old in os.listdir("/tmp"):                          # logs of failed runs are kept for a day
    if old.startswith("moc-par.") and os.stat("/tmp/" + old).st_uid == os.getuid() and time.time() - os.stat("/tmp/" + old).st_mtime > 86400: shutil.rmtree("/tmp/" + old, ignore_errors=True)
work = tempfile.mkdtemp(prefix="moc-par."); src = work + "/src"; keep = []
atexit.register(lambda: [shutil.rmtree(d, ignore_errors=True) for d in ([src] + [f"{work}/{i}" for i in range(len(pieces))] if keep else [work])])
signal.signal(signal.SIGTERM, lambda *a: sys.exit(143))
files = subprocess.run(["git", "ls-files", "-co", "--exclude-standard", "-z"], capture_output=True).stdout.split(b"\0")
subprocess.run(["git", "clone", "-q", "-s", root, src], check=True)
tar = subprocess.Popen(["tar", "--null", "-T", "-", "-cf", "-"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL); out = subprocess.Popen(["tar", "-xf", "-", "-C", src], stdin=tar.stdout)
tar.stdin.write(b"\0".join(f for f in files if f and os.path.lexists(f))); tar.stdin.close(); out.wait()
for f in files:
    if f and not os.path.lexists(f) and os.path.lexists(os.path.join(src.encode(), f)): os.remove(os.path.join(src.encode(), f))
def run(item):
    i, (name, text) = item; tree = f"{work}/{i}"; shutil.copytree(src, tree, symlinks=True)
    script = f"{tree}/tests/piece.sh"; open(script, "w", encoding="utf-8").write(base.replace("set -euo pipefail", "set -Eeuo pipefail\ntrap 'echo \"stopped at: $BASH_COMMAND\" | cut -c1-240' ERR") + "\n" + defs + "\n" + text + "\n")
    t = time.time()
    ro = [x for v in ("MOC_OPENCV_PREFIX", "MOC_ORT_PREFIX", "MOC_OPENSSL_PREFIX", "MOC_OPENCV3_PREFIX", "MOC_OPENCV3_VIDEO_PREFIX", "MOC_OPENCV3_ARM_PREFIX", "MOC_OPENCV3_SRC", "MOC_DARWIN_INCLUDE", "MOC_DARWIN_CXX", "MOC_DARWIN_TBD", "MOC_PADDLE_PREFIX", "MOC_ARM_ROOT", "MOC_QEMU_ARM", "MOC_LUAC53", "MOC_LUA53") if os.environ.get(v, "").startswith("/tmp/") for x in ("--ro-bind", os.environ[v], os.environ[v])]
    x11 = ["--ro-bind", "/tmp/.X11-unix", "/tmp/.X11-unix"] if os.path.isdir("/tmp/.X11-unix") else []
    box = ["bwrap", "--ro-bind", "/", "/", "--dev", "/dev", "--proc", "/proc", "--tmpfs", "/tmp", *ro, *x11, "--bind", tree, tree, "--unshare-pid", "--unshare-ipc", "--die-with-parent", "--new-session", "--tmpfs", os.path.expanduser("~/Documents"), "--tmpfs", os.path.expanduser("~/.cache"),
           "--setenv", "TMPDIR", "/tmp", "--dir", "/tmp/home", "--setenv", "HOME", "/tmp/home", "--setenv", "SWIFTLY_HOME_DIR", os.path.expanduser("~/.local/share/swiftly"),
           "--setenv", "SWIFTLY_BIN_DIR", os.path.expanduser("~/.local/share/swiftly/bin"), "--chdir", tree]
    r = subprocess.run([*box, "bash", "tests/piece.sh"], capture_output=True, text=True, errors="replace"); log = r.stdout + r.stderr
    open(f"{work}/{i}.log", "w").write(log); shutil.rmtree(tree, ignore_errors=True)
    return i, name, r.returncode, time.time() - t, log
# A check that was left out is no pass: it is listed by name and the head line counts it.
skip_line = re.compile(r"\bSKIP(PED)?\b|\bskipped[ :(]+(MOC_|need)|not set\)")
bad = 0; skips = []; start = time.time()
with ThreadPoolExecutor(jobs) as ex:
    for i, name, rc, t, log in ex.map(run, enumerate(pieces)):
        skips += [(name, l.strip()) for l in log.split("\n") if skip_line.search(l)]
        if rc:
            bad += 1; keep.append(i); print(f"FAIL [{t:.0f} s] {name}"); print("\n".join("    " + l[:260] for l in log.split("\n") if l.strip() and "tmpnam" not in l and "loslib" not in l)[-1500:])
shutil.rmtree(src, ignore_errors=True)
for name, l in skips: print(f"SKIPPED [{name[:40]}] {l[:200]}")
print(f"{'PARALLEL OK' if not bad else 'PARALLEL FAIL'}: {len(pieces) - bad}/{len(pieces)} pieces, {len(skips)} checks SKIPPED, {time.time() - start:.0f} s" + (f", logs in {work}" if bad else "")); sys.exit(bad != 0)
