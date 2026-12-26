#!/usr/bin/env python3
"""Rebuild this folder from an unpacked ncnn release and the list of files one arm64 build of it read (README.provenance.md has the cmake options).
   python3 -I vendor.py <ncnn source folder> <cmake build folder> <file with one path per line: every source and header the build read> <file: sources that compiled to nothing>"""
import os, re, shutil, sys
src, build, deps, empty = sys.argv[1:5]
here = os.path.dirname(os.path.abspath(__file__))
root = os.path.join(os.path.abspath(src), 'src') + os.sep
skip = {l.strip() for l in open(empty) if l.strip()}
for d in ('src', 'port'): shutil.rmtree(os.path.join(here, d), ignore_errors=True)
count = 0
for line in open(deps):
    p = os.path.abspath(line.strip())
    if not p.startswith(root): continue
    rel = p[len(root):]
    if rel in skip: continue
    to = os.path.join(here, 'src', rel); os.makedirs(os.path.dirname(to), exist_ok=True); shutil.copyfile(p, to); count += 1
os.makedirs(os.path.join(here, 'port'))
gen = os.path.join(build, 'src')
for name in ('ncnn_export.h', 'layer_type_enum.h', 'layer_shader_type_enum.h'): shutil.copyfile(os.path.join(gen, name), os.path.join(here, 'port', name))
# platform.h: the version of the release (cmake writes the day of the build when there is no git checkout); the arm switch follows the compiler
tag = re.search(r'(\d{8})', os.path.basename(os.path.abspath(src))).group(1)
text = open(os.path.join(gen, 'platform.h')).read()
text = re.sub(r'#define NCNN_VERSION_STRING "[^"]*"', '#define NCNN_VERSION_STRING "1.0.%s"' % tag, text)
text = re.sub(r'#define NCNN_VERSION_NUMBER \d+', '#define NCNN_VERSION_NUMBER %s' % tag, text)
text, n = re.subn(r'#define NCNN_VFPV4 1\n', '#if defined(__aarch64__)\n#define NCNN_VFPV4 1\n#else\n#define NCNN_VFPV4 0\n#endif\n', text); assert n == 1
open(os.path.join(here, 'port', 'platform.h'), 'w').write(text)
# The layers written for arm64 are only there for arm64; every other processor gets the plain ones (the PC tests).
out = []
for l in open(os.path.join(gen, 'layer_declaration.h')):
    out.append('#if defined(__aarch64__)\n' + l + '#endif\n' if '_arm' in l or '/arm/' in l else l)
open(os.path.join(here, 'port', 'layer_declaration.h'), 'w').write(''.join(out).replace('#endif\n#if defined(__aarch64__)\n', ''))
text = open(os.path.join(gen, 'layer_registry.h')).read()
head, arch = text.split('static const layer_registry_entry layer_registry_arch[] = {')
plain = re.sub(r'(\w+)_arm_layer_creator', r'\1_layer_creator', arch)
open(os.path.join(here, 'port', 'layer_registry.h'), 'w').write(head + '#if defined(__aarch64__)\nstatic const layer_registry_entry layer_registry_arch[] = {' + arch + '#else\nstatic const layer_registry_entry layer_registry_arch[] = {' + plain + '#endif\n')
print(count, 'files')
