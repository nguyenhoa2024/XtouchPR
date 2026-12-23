"""The built-in shell against dash, bash and the GNU tools: same command line, then exit code, stdout, stderr and the files left behind are compared.
   python3 tests/shell_compare.py <engine> [suite…] [--seed N] [--count N] [--show N] [--cmd TEXT | --bash TEXT]
Both sides run in a box of their own (bwrap) at the same path; only that folder can be written, there is no network and no other process. The box of the engine has no program folders, like a phone:
/usr/bin, /bin, /usr/sbin and /usr/local/bin are empty there, so whatever works is a command of ours. Fixed cases: tests/shell_cases.txt. Random cases: tests/shell_random.py."""
import argparse, json, os, re, shutil, struct, subprocess, sys, tempfile, time
from pathlib import Path

HERE = Path(__file__).resolve().parent
WORK = "/tmp/w"
HIDDEN = [p for p in ("/usr/bin", "/usr/sbin", "/usr/local/bin", "/usr/local/sbin", "/bin", "/sbin") if os.path.isdir(p) and not os.path.islink(p)]

REFERENCE = r'''
import json, os, subprocess, sys
for n, (shell, cmd) in enumerate(json.load(open("cases.json"))):
    os.mkdir("c/%d" % n)
    env = {"LC_ALL": "C", "PATH": "/usr/bin:/bin", "HOME": "/tmp/w", "TMPDIR": "/tmp/w"}
    try:
        r = subprocess.run([shell, "-c", cmd], executable="/bin/" + ("dash" if shell == "sh" else "bash"), cwd="c/%d" % n, env=env, stdin=subprocess.DEVNULL, capture_output=True, timeout=5)
        out = [r.returncode if r.returncode >= 0 else 128 - r.returncode, r.stdout, r.stderr]
    except subprocess.TimeoutExpired: out = [-1, b"", b"time is over"]
    sys.stdout.write(json.dumps([out[0], out[1].decode("latin1"), out[2].decode("latin1")]) + "\n")
'''
ENGINE = r'''
local base = file.currentdir()
local data = file.reads(base .. '/cases.bin')
local n, at = string.unpack('<I4', data)
local put = io.open(base .. '/results.bin', 'wb')
while at <= #data do
  local cmd cmd, at = string.unpack('<s4', data, at)
  local dir = base .. '/c/' .. n
  file.mkdir_p(dir) assert(lfs.chdir(dir))
  local ok, _, _, code, out, err = pcall(os.run, cmd)
  if not ok then code, out, err = -2, '', tostring(_) end
  lfs.chdir(base)
  put:write(string.pack('<i4s4s4', code, out, err)) put:flush()
  n = n + 1
end
put:close()
'''


def box(folder, hide):
    hidden = [x for p in HIDDEN if hide for x in ("--tmpfs", p)]
    return ["bwrap", "--ro-bind", "/", "/", "--dev", "/dev", "--proc", "/proc", *hidden, "--tmpfs", "/tmp", "--bind", str(folder), WORK,
            "--unshare-all", "--die-with-parent", "--new-session", "--chdir", WORK]


def files(folder):
    found = {}
    for p in sorted(folder.rglob("*")):
        name = str(p.relative_to(folder))
        found[name] = os.readlink(p) if p.is_symlink() else p.read_bytes() if p.is_file() and os.access(p, os.R_OK) else "folder"
    return found


def run(cases):
    """[(shell, command)] -> [(reference, ours)], each (code, stdout, stderr, files)"""
    results = []
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        ref, our = tmp / "ref", tmp / "our"
        for d in (ref, our): (d / "c").mkdir(parents=True)
        (ref / "cases.json").write_text(json.dumps(cases))
        (our / "run.lua").write_text(ENGINE)
        shutil.copy(ARGS.engine, our / "engine")
        r = subprocess.run([*box(ref, False), "/usr/bin/python3", "-I", "-c", REFERENCE], capture_output=True, stdin=subprocess.DEVNULL)
        want = [json.loads(l) for l in r.stdout.decode().splitlines()]
        if len(want) != len(cases): sys.exit("the reference stopped: " + r.stderr.decode()[-2000:])
        env = dict(os.environ, LC_ALL="C", PATH="/usr/bin:/bin", HOME=WORK, TMPDIR=WORK, MOC_NO_SHELL="1")
        texts, got = [quoted(*c).encode() for c in cases], []
        while len(got) < len(cases):                                     # a case that hangs or kills the engine is noted, the next run goes on behind it
            rest, results_file = texts[len(got):], our / "results.bin"
            (our / "cases.bin").write_bytes(struct.pack("<I", len(got)) + b"".join(struct.pack("<I", len(b)) + b for b in rest))
            results_file.write_bytes(b"")
            log = open(tmp / "log", "wb+")
            p = subprocess.Popen([*box(our, True), WORK + "/engine", WORK, WORK + "/run.lua"], env=env, stdout=log, stderr=log, stdin=subprocess.DEVNULL)
            size, since = 0, time.monotonic()
            while p.poll() is None:
                time.sleep(0.05)
                now = results_file.stat().st_size
                if now != size: size, since = now, time.monotonic()
                elif time.monotonic() - since > (8 if size else 90): p.kill(); p.wait()        # hbt runs tests of its own first
            data, at, before = results_file.read_bytes(), 0, len(got)
            while at < len(data):
                code, n = struct.unpack_from("<iI", data, at); at += 8
                out = data[at:at + n]; at += n
                n, = struct.unpack_from("<I", data, at); at += 4
                got.append((code, out.decode("latin1"), data[at:at + n].decode("latin1"))); at += n
            if len(got) < len(cases):
                log.seek(0); got.append((-3, "", "stopped: " + log.read()[-600:].decode("latin1")))
                if len(got) == before + 1 and before == 0 and len(cases) > 1 and "HANDBOOK" not in got[-1][2] and size == 0 and p.returncode not in (-9, 137): sys.exit("the engine does not start: " + got[-1][2])
        for d in (ref, our): subprocess.run(["chmod", "-R", "u+rwX", str(d / "c")])
        for n in range(len(cases)): results.append(((*want[n], files(ref / "c" / str(n))), (*got[n], files(our / "c" / str(n)))))
    return results


def quoted(shell, cmd):
    return cmd if shell == "sh" else "bash -c '" + cmd.replace("'", "'\\''") + "'"


def failures(cases, size=2500):
    bad = []
    for i in range(0, len(cases), size):
        for case, (want, got) in zip(cases[i:i + size], run(cases[i:i + size])):
            if want[0] != -1 and tuple(want) != tuple(got): bad.append((case, want, got))
    return bad


def shrink(case):
    """Removes pieces as long as the difference stays."""
    shell, cmd = case
    for _ in range(40):
        t = re.findall(r"\n|[ \t]+|\w+|.", cmd, re.S)
        tries = {"".join(t[:a] + t[a + n:]) for n in (24, 16, 10, 6, 4, 3, 2, 1) for a in range(0, len(t) - n + 1)}
        tries = sorted((x for x in tries if x.strip() and not SHAPE.search(x)), key=len)[:1500]
        bad = [c for c, want, got in failures([(shell, x) for x in tries]) if want[0] != -1] if tries else []
        if not bad: break
        cmd = min((c[1] for c in bad), key=len)
    return (shell, cmd)


SHAPE = re.compile(r"/(?!dev/null)\w*/|\.\.|\brm\b|~")          # what the shrinker must not make up


def show(name, bad):
    for case, want, got in bad[:ARGS.show]:
        print("--- %s [%s]\n%s" % (name, case[0], case[1]))
        for k, label in enumerate(("code", "out", "err", "files")):
            if want[k] != got[k]: print("  %-5s wanted %r\n        got    %r" % (label, want[k], got[k]))


def fixed():
    """tests/shell_cases.txt: "=== sh" or "=== bash" starts a block of one command per line; "--- sh", "--- bash" one command of several lines."""
    cases, shell, block = [], None, None
    for line in (HERE / "shell_cases.txt").read_text().splitlines() + ["=== end"]:
        m = re.fullmatch(r"(===|---) (sh|bash|end)( .*)?", line)
        if m:
            if block: cases.append((shell, "\n".join(block) + "\n"))
            shell, block = m[2], [] if m[1] == "---" else None
        elif block is not None: block.append(line)
        elif line and not line.startswith("#"): cases.append((shell, line))
    return cases


p = argparse.ArgumentParser()
p.add_argument("engine"); p.add_argument("suite", nargs="*"); p.add_argument("--seed", type=int, default=1); p.add_argument("--count", type=int); p.add_argument("--show", type=int, default=8)
p.add_argument("--cmd", action="append", default=[]); p.add_argument("--bash", action="append", default=[]); p.add_argument("--shrink", type=int, default=1)
ARGS = p.parse_args()
if not os.access(ARGS.engine, os.X_OK) or not all(shutil.which(x) for x in ("dash", "bash", "bwrap", "sed", "grep")):
    print("SKIP: needs the engine, dash, bash, bwrap"); sys.exit(0)
if ARGS.cmd or ARGS.bash:
    cases = [("sh", c) for c in ARGS.cmd] + [("bash", c) for c in ARGS.bash]
    for case, (want, got) in zip(cases, run(cases)): print("same" if want == got or tuple(want) == tuple(got) else "DIFFERENT", case, "\n  wanted", want, "\n  got   ", got)
    sys.exit(0)
sys.path.insert(0, str(HERE))
import shell_random
total = wrong = 0
for name in ["fixed", *shell_random.SUITES]:
    if ARGS.suite and name not in ARGS.suite: continue
    cases = list(dict.fromkeys(fixed() if name == "fixed" else shell_random.make(name, ARGS.seed, ARGS.count)))
    bad = failures(cases)
    total += len(cases); wrong += len(bad)
    print("%s: %d command lines, %d differences" % (name, len(cases), len(bad)), flush=True)
    show(name, bad)
    if bad and name != "fixed":
        for case, _, _ in bad[:ARGS.shrink]: print("reduced: %r" % (shrink(case),), flush=True)
print("%s: %d command lines, %d differences" % ("FAIL" if wrong else "PASS", total, wrong))
sys.exit(1 if wrong else 0)
