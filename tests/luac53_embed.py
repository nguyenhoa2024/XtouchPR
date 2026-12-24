#!/usr/bin/env python3
"""luac53_embed.py <luac 5.3>: compiles the sources in tests/compat/lua53_chunks.lua and writes the chunks next to them (after a change of a source)."""
import re, subprocess, sys
path = 'tests/compat/lua53_chunks.lua'
def chunk(m):
    head, source = m.group(1), m.group(2)
    opts = ['-s'] if 'strip' in head else []
    code = subprocess.run([sys.argv[1], *opts, '-o', '/dev/stdout', '-'], input=source.encode(), stdout=subprocess.PIPE, check=True).stdout
    return '%s[==[%s]==], [[%s]])' % (head, source, code.hex())
text = open(path, encoding='utf-8').read()
new = re.sub(r'(?m)^((?:same|strip)\()\[==\[(.*?)\]==\], \[\[[0-9a-f]*\]\]\)', chunk, text, flags=re.S)
open(path, 'w', encoding='utf-8').write(new)
