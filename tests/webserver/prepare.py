# prepare.py <out folder> <files…>: copies Swift sources of the app and turns their iOS branches on, without the Apple frameworks that tests/webserver/mock.swift plays.
import os, re, sys
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
for f in sys.argv[2:]:
    s = open(f, encoding="utf-8").read()
    s = re.sub(r"\bos\(iOS\)|canImport\(Combine\)", "true", s)
    s = re.sub(r"(?m)^\s*import (Combine|Network|Security|CommonCrypto|Photos|UIKit|Darwin|SwiftUI|CryptoKit)$", "", s)
    s = re.sub(r"\bNSObjectProtocol\b", "AnyObject", s)
    if os.path.basename(f) == "WebControlPanel.swift":         # only the address of the device is needed, not the screen
        s = "import Glibc\nenum WebControlPanel {\n" + s[s.index("    nonisolated static func wifiIPv4"):s.index("    #endif\n}\n", s.index("func wifiIPv4"))] + "}\n"
        s = re.sub(r"\b(IFF_[A-Z]+)\b", r"Int32(\1)", s)
    if os.path.basename(f) == "DraftStore.swift": s = s.replace("AppScope.documents", "Explorer.home").replace('AppScope.support?.appendingPathComponent("Drafts", isDirectory: true)', "nil")
    if os.path.basename(f) == "TcpLink.swift":                 # the tests break the port of the last server and make it wait
        s = "import Glibc\nimport Foundation\n" + s.replace("    init?(port: UInt16, identity", "    nonisolated(unsafe) static weak var last: WebDoor?\n    init?(port: UInt16, identity").replace("        self.port = port\n", "        self.port = port; defer { Self.last = self }\n", 1)
        s = s.replace("private var queue: DispatchQueue?, source", "private(set) var queue: DispatchQueue?, source").replace("    private func open(_ round: Int) {\n", "    private func open(_ round: Int) {\n        if ProcessInfo.processInfo.systemUptime < NWListener.busyUntil { mock_call(\"refused\"); stopped = true; onState?(.failed(.posix(EADDRINUSE))); return }\n")
    if os.path.basename(f) == "TcpLink.swift": s = s.replace("static func loopbackTaken(_ port: UInt16) -> Bool {", "nonisolated(unsafe) static var stranger = false\n    static func loopbackTaken(_ port: UInt16) -> Bool {\n        if stranger { return true }")      # Linux lets nobody share the port
    if os.path.basename(f) == "PageServer.swift": s = s.replace("private let queue", "let queue").replace("private var door", "var door")
    open(os.path.join(out, os.path.basename(f)), "w", encoding="utf-8").write(s)
