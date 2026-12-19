# Review — file line-ops (parity XXTouch)

Thêm file.get_lines/line_count/get_line/set_line/insert_line/remove_line/find (+is_link). PRELUDE trên file.read/write.
Hội tụ sau **5 vòng Codex**:
- V1 30f9ba9: 1×P1 (insert phá tệp đọc lỗi) + 3×P2 (find symlink loop; không giữ CRLF/newline-cuối; chỉ số không nguyên) → a89b25e
- V2 a89b25e: 2×P2 (mất dòng rỗng cuối; đồng hoá sep file hỗn hợp) → f904525 (mô hình split/join giữ sep theo từng dòng)
- V3 f904525: 2×P2 (regression newline-cuối khi insert/remove) → 517be2e (created flag + kế thừa sep khi xóa)
- V4 517be2e: 1×P2 (đổi sep dòng sống sót file hỗn hợp khi xóa) → d6e0dc4 (chỉ xóa sep khi dòng cuối chưa kết newline)
- V5 d6e0dc4: **0 finding** (hội tụ)

"Correctly preserves the surviving line's original separator in mixed-EOL files while retaining existing behavior
for files without a trailing newline. The new regression test covers the reported issue, and all automation tests passed."

Test: tests/fileapi.c — line-ops cơ bản, CRLF/LF/hỗn hợp, newline-cuối, chỉ số không nguyên, tệp mới vs rỗng-sẵn, find đệ quy.
Trạng thái: **I&T** (logic test Linux); hành vi thiết bị như mọi file.* = sandbox app, chưa test iOS.

## Đợt 2 — file hash/path/metadata (51810f9 → 8630c1d)
Thêm file.md5/sha1/sha256/crc32 (+alias md/sha/crc), name/dir/ext/base, mode/mtime (C stat), type.
- V1 51810f9: 2×P2 (name/dir không giữ root '/'; ext/base xử sai tệp ẩn '.env') → 8630c1d
- V2 8630c1d: **0 finding** (hội tụ). Test: md5/sha1/sha256 'abc' chuẩn, root path, hidden file, mode range, type.
file namespace: 12 → **26/32** (I&T). Parity tổng: ~32% → **~35%**.
