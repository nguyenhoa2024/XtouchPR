#!/usr/bin/env python3
"""bar_items.py [root]: every button in a navigation bar needs its own colour (`.barItem()` or an explicit one): SwiftUI draws it in the accent colour, which cannot be seen on the coloured bar.
Buttons above the keyboard are exempt."""
import glob
import os
import re
import sys


def block(text, at):
    """End of the block whose brace opens at `at`; strings are skipped."""
    depth, i, quoted = 0, at, False
    while i < len(text):
        c = text[i]
        if quoted:
            if c == "\\":
                i += 1
            elif c == '"':
                quoted = False
        elif c == '"':
            quoted = True
        elif c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return i + 1
        i += 1
    return len(text)


def faults(text):
    out = []
    for m in re.finditer(r"\.toolbar\s*\{", text):
        body = text[m.end() - 1:block(text, m.end() - 1)]
        for k in list(re.finditer(r"ToolbarItemGroup\(placement: \.keyboard\)\s*\{", body))[::-1]:
            body = body[:k.start()] + body[block(body, k.end() - 1):]
        buttons = len(re.findall(r"\b(?:Edit)?Button\b\s*[({]", body))
        coloured = body.count(".barItem()") + body.count(".foregroundColor(Color(uiColor: theme.barText))")
        if buttons > coloured:
            out.append((text.count("\n", 0, m.start()) + 1, buttons, coloured))
    return out


assert faults('.toolbar { Button("{") { x() } }') and not faults('.toolbar { Button("}") { x() }.barItem() }')
root, bad = sys.argv[1] if len(sys.argv) > 1 else ".", 0
for path in sorted(glob.glob(os.path.join(root, "iOS", "*.swift"))):
    with open(path, encoding="utf-8") as f:
        for line, buttons, coloured in faults(f.read()):
            print(f"{os.path.basename(path)}:{line}: {buttons} buttons in the bar, {coloured} with a colour")
            bad += 1
print("BARITEMS FAIL" if bad else "BARITEMS OK")
sys.exit(1 if bad else 0)
