# hostpool.py: every host function of the engine (extern … moc_host_*) either gets an autorelease pool for each call (iOS/HostPool.h) or is listed here with the reason why it needs none.
import glob, re, sys
NONE = {"should_stop": "asked by every hook, reads a flag", "should_pause": "asked by every hook, reads a flag", "screen_size": "a kept number", "random": "libSystem", "meminfo": "Mach calls",
        "cfversion": "a constant", "pose_touch": "goes to the main thread", "gcm": "CryptoKit on Swift values", "cbc": "CommonCrypto", "p256": "CryptoKit on Swift values", "aes_ecb": "CommonCrypto",
        "aes128_ecb": "CommonCrypto", "from_gbk": "Core Foundation, created and released", "dialog": "on a thread of its own that ends with the call", "network": "on a thread of its own that ends with the call"}
bad = 0
have = set(re.findall(r"#define moc_host_(\w+)\(", open("iOS/HostPool.h", encoding="utf-8").read()))
for f in ["iOS/AutoBridge.c", "iOS/HostExtras.h", "iOS/ModelBridge.h", *sorted(glob.glob("Lua/compat/*.c")), "Lua/extlibs/extlibs.c"]:
    s = open(f, encoding="utf-8").read(); at = 0 if f == "iOS/HostExtras.h" else s.find('#include "HostPool.h"')        # (included by AutoBridge.c)
    for m in re.finditer(r"(?m)^\s*extern\s[^;(]*?\(?\bmoc_host_(\w+)\)?\s*\(", s):
        n, late = m[1], at >= 0 and m.start() > at
        if n.startswith(("cv_", "zip_")) or n in NONE: continue
        if n.startswith("ml_"): continue                                  # CoreMLHost.swift: autoreleasepool in the function
        if n not in have: bad += 1; print(f"FAIL {f}: moc_host_{n} has no pool (iOS/HostPool.h)")
        elif late and "(moc_host_" not in m[0]: bad += 1; print(f"FAIL {f}: write (moc_host_{n}) in the declaration")
        elif at < 0 and re.search(r"[^(\w]moc_host_" + n + r"\(", s[m.end():]): bad += 1; print(f"FAIL {f}: calls moc_host_{n} without HostPool.h")
print("HOST POOLS OK" if not bad else f"{bad} host functions without a pool"); sys.exit(bad != 0)
