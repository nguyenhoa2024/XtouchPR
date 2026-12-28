"""Cuts CodeEditorView out of iOS/CodeEditor.swift (up to the key row and the SwiftUI part) to run it on a behavioural UIKit mock (UIKitMock.swift).
Changes only what Swift on Linux lacks: import, #selector, @objc; opens `storage`, `scanned` to the test. Stops if a replacement misses, never tests code that differs from the real one."""
import re
import sys

src, dst = sys.argv[1:3]
s = open(src, encoding="utf-8").read()


def swap(a, b, times=1):
    global s
    if s.count(a) != times:
        sys.exit(f"cut.py: '{a}' có {s.count(a)} chỗ, cần {times}")
    s = s.replace(a, b)


swap("import SwiftUI\nimport UIKit\n", "import Foundation\n")
end = s.index("/// Hàng phím phụ trên bàn phím ảo")
s = s[:end]
s, n = re.subn(r"#selector\(\w+\)", 'Selector("")', s)
if n == 0:
    sys.exit("cut.py: không thấy #selector")
s = s.replace("@objc private func", "private func")
swap("    private let storage: NSTextStorage\n", "    let storage: NSTextStorage\n")
swap("    private let spot = UIView() ", "    let spot = UIView() ")
swap("    private var version = 0, scanned = -1\n", "    var version = 0, scanned = -1\n    var settled: Bool { scanned == version }\n")
swap("        textView = CodeTextView(frame: .zero, textContainer: container)\n", "        UITextView.pendingStorage = storage\n        textView = CodeTextView(frame: .zero, textContainer: container)\n")
open(dst, "w", encoding="utf-8").write(s)
