# prepare.py <out folder> <files…>: copies Swift sources of the app and turns their iOS branches on, without the Apple frameworks that tests/webserver/mock.swift plays.
import os, re, sys
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
for f in sys.argv[2:]:
    s = open(f, encoding="utf-8").read()
    s = re.sub(r"\bos\(iOS\)|canImport\(Combine\)", "true", s)
    s = re.sub(r"(?m)^\s*import (Combine|Network|Security|CommonCrypto|Photos|UIKit|Darwin|SwiftUI|CryptoKit)$", "", s)
    s = re.sub(r"\bNSObjectProtocol\b", "AnyObject", s)
    if os.path.basename(f) == "WebControlPanel.swift":         # only the address of the device is needed, not the screen
        s = "import Glibc\nenum WebControlPanel {\n" + s[s.index("    nonisolated static func wifiIPv4"):s.index("    #endif\n}\n\n/// Port field")] + "}\n"
        s = re.sub(r"\b(IFF_[A-Z]+)\b", r"Int32(\1)", s)
    if os.path.basename(f) == "DraftStore.swift": s = s.replace("AppScope.documents", "Explorer.home").replace('AppScope.support?.appendingPathComponent("Drafts", isDirectory: true)', "nil")
    open(os.path.join(out, os.path.basename(f)), "w", encoding="utf-8").write(s)
