# Lua Runtime Audit (DEEP AUDIT V5)

> 2026-12-19 · Engine `moc_auto_run` trong `iOS/AutoBridge.c`. Bằng chứng: source + `tests/*.c`.

## VM & phiên bản
- **Lua 5.4** — xác nhận API `lua_newuserdatauv`, `luaL_setmetatable`, `lua_toclose`, toán tử bitwise `~`/`&`/`|` (dùng trong crypto.hmac). Biên dịch vào binary (nguồn `Lua/`).

## Standard library (có kiểm soát)
- Mở: `_G, string, table, utf8, math, coroutine, os` (os giới hạn), `io` (hạn chế). `luaL_requiref` tại khối khởi tạo.
- **Không mở**: `package.loadlib`, `dofile`/`loadfile` tuỳ ý đĩa, `os.execute` (chặn — `no_os_execute`), FFI.

## Module loader (require sandbox)
- `require` tự định nghĩa: CHỈ tra `package.preload` nội bộ, **KHÔNG nạp .lua/.so từ đĩa** → chặn thực thi mã ngoài (http.lua). `package.path/cpath` không dùng.
- Preload: lfs, posix.unistd/sys.stat/time/stdlib/syslog, posix (gộp). Module không back được → `require` **lỗi rõ ràng** (test `dataapi.c`: require 'posix.fcntl' và 'socket' phải false).
- Bằng chứng load THẬT (không phải "file tồn tại"): `dataapi.c` gọi require rồi dùng hàm trả về (getpid()>0, stat('.').type=='directory', require cache ==).

## Coroutine
- `thread.start` = coroutine hợp tác (test `apicover.c`). Không đa luồng OS trong VM (an toàn, 1 Lua state/queue).

## GC & bộ nhớ
- `lua_gc(LUA_GCCOLLECT)` sau thao tác ảnh/zip lớn (trả RAM sớm). Ngân sách ảnh `IMG_MAX_BYTES 64M`/`IMG_RUN_BUDGET 128M` + zip `ZIP_MAX_*`. Mô hình sở hữu P2a (userdata rỗng trước host call → `__gc` không leak khi OOM longjmp). Bằng chứng không leak: ASan sạch (`TEST-COVERAGE.md`).

## Error handling
- Hàm trả `nil, "thông báo"` (soft) hoặc `luaL_error`/`error()` (raise) nhất quán; hook `should_stop` → `luaL_error("Đã dừng")` cho hủy. pcall bắt được (test stress/dataapi). `out` buffer nhận thông báo lỗi prelude/load/runtime.

## UTF-8
- `utf8` lib mở; host string cắt theo ranh giới scalar (`mocUTF8Prefix` ở Swift) tránh hỏng tiếng Việt/Trung; base64 UTF-8 roundtrip test.

## Compatibility
- Tương thích script bản gốc ở mức API đã đối ứng (`PARITY-AUDIT.md`); phần không hỗ trợ (FFI/socket/exec) lỗi rõ ràng thay vì giả lập. Alias tên gốc (ocr_text/input_text/zeversion) để script cũ chạy.
