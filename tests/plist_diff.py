#!/usr/bin/env python3
# Differential test: đọc các dòng BIN:/XML:<hex> do tests/plistenc.c phát ra trên stdin,
# giải mã bằng thư viện chuẩn Python `plistlib`, và so với cấu trúc canonical kỳ vọng.
# Chạy với `python3 -I` (biệt lập). Thoát 0 nếu khớp, khác 0 nếu lệch.
import sys, plistlib, datetime

EXPECTED_COMMON = {
    'name': 'Mộc',
    'ascii': 'hello',
    'count': 42,
    'big': 9007199254740993,          # 2^53 + 1, kiểm số nguyên 64-bit
    'neg': -1234567890123,
    'ratio': 1.5,
    'on': True,
    'off': False,
    'arr': [1, 2, 3, 'x'],
    'nested': {'a': {'b': {'c': 1}}},
    'blob': b'\x00\x01\x02\xff',
    'when': datetime.datetime(2001, 1, 1, 0, 0, 0),  # plist.date(0) = 2001-01-01 UTC
}

def expected_bin():
    e = dict(EXPECTED_COMMON)
    e['uid7'] = plistlib.UID(7)       # bplist: uid -> UID
    return e

def expected_xml():
    e = dict(EXPECTED_COMMON)
    e['uid7'] = {'CF$UID': 7}          # XML: uid -> dict CF$UID (giới hạn đã ghi)
    return e

def main():
    seen = {}
    for line in sys.stdin:
        line = line.strip()
        for tag in ('BIN:', 'XML:'):
            if line.startswith(tag):
                seen[tag[:-1]] = bytes.fromhex(line[len(tag):])
    if 'BIN' not in seen or 'XML' not in seen:
        print('plist_diff: THIẾU dòng BIN:/XML: (có %s)' % list(seen), file=sys.stderr)
        return 1

    got_bin = plistlib.loads(seen['BIN'])
    if got_bin != expected_bin():
        print('plist_diff: BINARY lệch plistlib', file=sys.stderr)
        print('  got =', got_bin, file=sys.stderr)
        print('  exp =', expected_bin(), file=sys.stderr)
        return 1

    got_xml = plistlib.loads(seen['XML'])
    if got_xml != expected_xml():
        print('plist_diff: XML lệch plistlib', file=sys.stderr)
        print('  got =', got_xml, file=sys.stderr)
        print('  exp =', expected_xml(), file=sys.stderr)
        return 1

    # Chứng minh thêm: plistlib tự round-trip lại bản Lua tạo ra (cả 2 format).
    assert plistlib.loads(plistlib.dumps(got_bin, fmt=plistlib.FMT_BINARY)) == got_bin
    assert plistlib.loads(plistlib.dumps(got_xml, fmt=plistlib.FMT_XML)) == got_xml
    print('plist_diff: BINARY + XML khớp Python plistlib ✓')
    return 0

if __name__ == '__main__':
    sys.exit(main())
