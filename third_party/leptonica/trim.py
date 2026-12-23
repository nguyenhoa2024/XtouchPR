# trim.py <src folder of a Leptonica release> [functions.txt]: writes the parts of the release that Tesseract 3.02 can reach beside this file. A function is copied word for word or left out; everything
# else of its file stays. functions.txt: "file: function function …" (or "file: *"), found by linking with --gc-sections (README.provenance.md).
import os, re, sys
src, here = sys.argv[1], os.path.dirname(os.path.abspath(__file__)); used = [l.split(':') for l in open(sys.argv[2] if len(sys.argv) > 2 else os.path.join(here, 'functions.txt')) if ':' in l]
for name, want in used:
    if want.strip() == '*': open(os.path.join(here, name + '.c'), 'wb').write(open(os.path.join(src, name + '.c'), 'rb').read()); continue
    want = set(want.split()); lines = open(os.path.join(src, name + '.c'), encoding='latin-1').read().split('\n'); out, i, seen = [], 0, set()
    while i < len(lines):
        m = re.match(r'((?:static )?\w+ \**)?([A-Za-z_]\w*)\s*\(', lines[i]); body = None; typed = m and m.group(1)
        if m and out and (typed or re.match(r'[A-Za-z_][\w \*]*$', out[-1])):
            k = i
            while k < len(lines) and lines[k] != '{' and not lines[k].rstrip().endswith(';'): k += 1
            if k < len(lines) and lines[k] == '{':
                body, depth = k, 0                                         # the end: a bracket outside of any #if inside the function
                while lines[body] != '}' or depth: depth += bool(re.match(r'\s*#\s*if', lines[body])) - bool(re.match(r'\s*#\s*endif', lines[body])); body += 1
        if body is None: out.append(lines[i]); i += 1; continue
        if m.group(2) in want: seen.add(m.group(2)); out += lines[i:body + 1]; i = body + 1; continue
        if not typed: out.pop()                                            # the line with the type, then blank lines and the comment above
        while out and not out[-1].strip(): out.pop()
        if out and out[-1].rstrip().endswith('*/'):
            k = len(out) - 1
            while not out[k].lstrip().startswith('/*'): k -= 1
            if out[k].startswith('/*!'): del out[k:]
            else: out.append('')
        else: out.append('')
        i = body + 1
        while i < len(lines) and not lines[i].strip(): i += 1
    if seen != want: sys.exit('%s: not found: %s' % (name, ' '.join(sorted(want - seen))))
    open(os.path.join(here, name + '.c'), 'w', encoding='latin-1').write('\n'.join(out))
