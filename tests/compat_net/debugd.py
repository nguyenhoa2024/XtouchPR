#!/usr/bin/env python3
"""The other side of a debugging session (LuaPanda in VS Code, a mobdebug controller), told by the test what to say.
debugd.py <port>: a control connection sends one line of JSON and gets "ready"; the answer, one line of JSON, comes when the plan is done.
  {"steps": [["send", text], ["wait", text], ["close"]]}        the debugged program connects to port + 1
  {"connect": n, "steps": [...]}                                this side connects to port + n (the program listens)
"wait" reads until the text has come and keeps everything read since the last wait; the answer is the list of those texts, plus {"error": why} when one did not come."""
import json, socket, sys, threading, time
BASE = int(sys.argv[1]); inbox = socket.create_server(("127.0.0.1", BASE + 1), backlog=8)
def play(c, steps):
    got, buf = [], b""
    try:
        for s in steps:
            if s[0] == "send": c.sendall(s[1].encode())
            elif s[0] == "close": break
            else:
                want, end = s[1].encode(), time.monotonic() + 10
                while want not in buf:
                    remaining = end - time.monotonic()
                    if remaining <= 0: raise TimeoutError("deadline expired")
                    c.settimeout(remaining)
                    d = c.recv(65536)
                    if not d: raise OSError("closed before " + s[1])
                    buf += d
                n = buf.index(want) + len(want); got.append(buf[:n].decode("utf-8", "replace")); buf = buf[n:]
    except OSError as e: got.append({"error": "%s, waiting for %s, had %s" % (e, s[1:], buf[-300:])})
    finally: c.close()
    return got
def partner(plan):
    if "connect" not in plan: inbox.settimeout(10); return inbox.accept()[0]
    for _ in range(200):
        try: return socket.create_connection(("127.0.0.1", BASE + plan["connect"]), 1)
        except OSError: time.sleep(0.02)
    raise OSError("nobody listens")
def serve(k):
    with k, k.makefile("rwb") as f:
        plan = json.loads(f.readline()); f.write(b"ready\n"); f.flush()
        try: out = play(partner(plan), plan["steps"])
        except OSError as e: out = [{"error": str(e)}]
        f.write(json.dumps(out).encode() + b"\n"); f.flush()
s = socket.create_server(("127.0.0.1", BASE), backlog=8)
while True: serve(s.accept()[0])
