#!/bin/bash
# Parse-check (chỉ cú pháp, KHÔNG type-check/không resolve symbol) mọi file Swift truyền vào,
# hoặc toàn bộ iOS/*.swift + MocWidget/*.swift nếu không truyền tham số.
# Lưu ý: swiftc -parse trên Linux KHÔNG dựng được app iOS — chỉ bắt lỗi cú pháp.
set -u
cd "$(dirname "$0")/.."
files=("$@")
if [ ${#files[@]} -eq 0 ]; then
  mapfile -t files < <(ls iOS/*.swift MocWidget/*.swift 2>/dev/null)
fi
fail=0
for f in "${files[@]}"; do
  if swiftc -parse "$f" >/tmp/swiftparse.$$ 2>&1; then
    echo "PARSE OK  $f"
  else
    echo "PARSE FAIL $f"; cat /tmp/swiftparse.$$; fail=1
  fi
done
rm -f /tmp/swiftparse.$$
if [ $fail -eq 0 ]; then echo "ALL SWIFT PARSE OK"; else echo "SWIFT PARSE FAILED"; fi
exit $fail
