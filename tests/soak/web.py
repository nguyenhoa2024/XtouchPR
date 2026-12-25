# web.py <webserver program> [requests]: browsers that stay for hours. Several watch the screen, ask for the state and read the log at the same time; the server must not grow, and must rest when nobody asks.
import atexit, os, shutil, sys, threading, time
exe, N = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 6000
os.environ.update(MOCK_CAPTURE_US="3000", GLIBC_TUNABLES="glibc.malloc.tcache_count=0:glibc.malloc.mxfast=0:glibc.malloc.arena_max=2"); sys.argv = ["client.py", exe]; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "webserver"))
import client as c
atexit.register(lambda: (c.srv.kill(), shutil.rmtree(c.base, ignore_errors=True)))
pid = c.srv.pid; bad = 0
def fail(what): global bad; bad += 1; print("FAIL " + what)
def numbers(): return [int(x) for x in c.tell("facts").split()]                                   # bytes in use, from the system, waits, processor time
def size(): return numbers()[0] >> 10
def switches(): return numbers()[2]
def facts(): return "%d KiB resident, %d threads, %d files" % (int(open("/proc/%d/statm" % pid).read().split()[1]) * os.sysconf("SC_PAGESIZE") >> 10, len(os.listdir("/proc/%d/task" % pid)), len(os.listdir("/proc/%d/fd" % pid)))
def crowd(n, count, one):
    errors = []
    def go(k):
        for i in range(count // n):
            try:
                if not one(k, i): errors.append((k, i))
            except Exception as e: errors.append(repr(e))
    ts = [threading.Thread(target=go, args=(k,)) for k in range(n)]; [t.start() for t in ts]; [t.join() for t in ts]
    if errors: fail("%d requests failed: %s" % (len(errors), errors[:3]))
def picture(k, i):
    if k == 0 and i % 3 == 0: c.tell("screen %d" % (i % 250 + 1))
    return c.req("GET", "/snapshot?ext=jpg&compress=0.6&zoom=0.%d&t=%d" % (4 + k % 3, i)).status == 200
def mixed(k, i):
    w = (k + i) % 8
    if w == 0: return c.req("GET", "/api/status").status == 200
    if w == 1: return c.post("/api/login", {"password": ""}, Content_Type="application/json").status == 200
    if w == 2: return c.post("/file_list", {"directory": "/"}).status == 200
    if w == 3: return c.req("GET", "/no").status == 404
    if w == 4: return c.post("/proc_put", {"key": "k", "value": str(i)}).status == 200
    if w == 5: s = c.connect(); s.sendall(b"GET /half"); s.close(); return True                       # gives up in the middle
    if w == 6: return c.req("PUT", "/api/file?path=/soak.txt", b"x" * 3000).status == 204
    return c.req("GET", "/script_choose.html").status == 200
def rest(): time.sleep(11); c.calls(); return size()                                                # limits of connections run out, idle threads go
def growth(name, count, n, one, room):
    crowd(n, max(200, count // 5), one); a = rest(); t = time.time(); crowd(n, count, one); took = time.time() - t; b = rest()
    print("%s: %d requests of %d clients in %.0f s, %d -> %d KiB (%+d); %s" % (name, count, n, took, a, b, b - a, facts()))
    if b - a > room: fail("%s grew by %d KiB" % (name, b - a))
# monitor: libdispatch on Linux looks at its worker threads once a second from the first use of a concurrent queue on (_dispatch_workq_monitor_pools); iOS has no such timer.
# It is taken off, and the time is long enough for a timer of our own of one second to show above the cost of the questions, which differs by a few wake-ups.
def quiet(name, most, seconds=4, monitor=0):
    time.sleep(1); z = switches(); a = switches(); time.sleep(seconds); n = max(0, switches() - a - (a - z) - monitor * seconds) / seconds      # without those of the question itself
    print("%s: %.1f wake-ups a second" % (name, n))
    if n > most: fail("%s: %.1f wake-ups a second" % (name, n))
c.write("soak.txt", "x"); c.tell("start"); c.until(lambda: c.tell("state").startswith("true"))
quiet("nobody asks", 1)
growth("pictures", N, 6, picture, 128)
growth("everything else", N, 8, mixed, 128)
quiet("nobody asks any more", 0.8, 10, 1)
streams = [c.stream() for _ in range(3)]; rest(); quiet("three browsers read a log without new lines", 2, 16)      # one heartbeat to each of them
# A flood of lines with one browser that does not read: nothing queues up for it.
a = size()
for i in range(3000): c.tell("log " + "line %d " % i + "x" * 900)
time.sleep(1); b = size(); print("3000 lines of 900 bytes to three browsers that do not read: %+d KiB" % (b - a))
if b - a > 12 << 10: fail("log lines pile up: %d KiB" % (b - a))
for s in streams: s.close()
if not c.until(lambda: c.tell("open") == "0", 20): fail("connections stay open: " + c.tell("open"))
a = rest()
for i in range(300): s = c.stream(); s.recv(300); s.close()
if not c.until(lambda: c.tell("open") == "0", 20): fail("log readers stay: " + c.tell("open"))
b = rest(); print("300 log readers came and went: %+d KiB" % (b - a))
if b - a > 64: fail("log readers leave %d KiB behind" % (b - a))
quiet("log readers have gone", 0.8, 10, 1)
c.srv.stdin.close(); c.srv.wait(10); print("SOAK WEB OK" if not bad and not c.bad else "SOAK WEB FAILED"); sys.exit(bool(bad or c.bad))
