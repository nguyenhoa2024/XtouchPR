# lsqlite3 (LuaSQLite3) — nguồn gốc & tích hợp (vendored)

| Mục | Giá trị |
|---|---|
| Thư viện | LuaSQLite3 — binding SQLite 3 cho Lua (`lsqlite3.c`, một tệp) |
| Phiên bản | **0.9.6** |
| Tác giả | Tiago Dionizio, Doug Currie |
| Giấy phép | **MIT** (xem `LICENSE`, chép từ đầu `lsqlite3.c`) |
| Nguồn chính thức | http://lua.sqlite.org/home/zip/lsqlite3_v096.zip?uuid=v0.9.6 |
| SHA-256 (zip) | `ecc6e7636a54f021bca5b4a01b35af06fd7a6fc8b21c4b3eccd4fdb5dd32ad82` |
| SHA-256 (`lsqlite3.c` nguyên bản) | `a3de0d56dcdd7df85e334174cd46e70451f996bc843e735ab1d8a8e8804f9486` |
| Dùng cho | `require('sqlite3')` / `require('lsqlite3')` trong script (handbook gốc: open-source/luasqlite3) |

KHÔNG kèm mã SQLite: `sqlite3.c`/`sqlite3.h` trong zip bị bỏ. iOS liên kết `libsqlite3.tbd` của hệ thống; test Linux dùng
`libsqlite3.so.0` với `tests/sqlite/sqlite3.h` (chỉ khai báo công khai).

## Sửa cục bộ
Toàn bộ thay đổi nằm trong `moc.patch` (`diff -u` với bản gốc). `tests/run-automation.sh` gỡ patch rồi so SHA-256 với bản gốc:
`patch -R -o - lsqlite3.c moc.patch | sha256sum`.

1. **Không nạp extension** — `db:load_extension(<tên>)` trả `false, lý do`; không còn tham chiếu `sqlite3_load_extension`/
   `sqlite3_enable_load_extension` (SQLite của iOS không có).
2. **Dừng được** — `moc_lsqlite_set_host(stopping, check)` do engine gắn khi `require`. Một progress handler (mỗi 1000 lệnh máy ảo) hỏi nút Dừng
   và gọi tiếp `db:progress_handler` của script (chu kỳ của script > 1000 được làm tròn lên bội 1000). `db:busy_timeout` và `PRAGMA busy_timeout = N`
   chờ theo lát 10 ms thay cho `sqlite3_busy_timeout` (câu PRAGMA đó không trả dòng nào; `PRAGMA busy_timeout` đọc ra 0). `backup:step` chép theo
   lát 64 trang. Sau lời gọi bị Dừng: ném "Đã dừng" ngay.
3. **Callback an toàn** — mọi callback chạy trong `lua_pcall` (thiếu bộ nhớ thành lỗi SQL, không longjmp xuyên qua SQLite) trên luồng Lua ĐANG gọi
   (bản gốc dùng luồng lúc `open`, có thể là coroutine đã bị gom). `close`/`close_vm`/`finalize`/`reset`/`step` gọi từ callback của chính câu lệnh đang
   chạy -> lỗi rõ thay vì dùng bộ nhớ đã giải phóng.
4. `sqlite3.open_ptr` chỉ nhận con trỏ của CSDL đang mở và trả đúng đối tượng đó (một trạng thái Lua). `temp_directory` chép giá trị cũ TRƯỚC khi giải
   phóng. `close` khi còn backup: vẫn trả `BUSY` nhưng dùng `sqlite3_close_v2` để không rò. Trần một chuỗi/BLOB 128 MiB. `lversion()` = "0.9.6".
5. **Hai lỗi của bản gốc** — `db:rows/nrows/urows(sql, {bảng})` chỉ gán tham số đầu, các tham số sau thành NULL; `db:exec` nhiều câu lệnh trả cho
   callback tên cột và giá trị thừa của câu trước.
6. **I/O errors say more** — `errmsg` and the message of `open` add the extended code and the errno to "disk I/O error" (10) and "unable to open database file" (14).

## Tích hợp
- `Lua/extlibs/extlibs.c` tham chiếu `luaopen_lsqlite3`/`moc_lsqlite_set_host` dạng **weak**; bản dựng không liên kết -> `require` báo lỗi rõ.
- `sqlite3_trace`/`sqlite3_aggregate_count` bị SQLite đánh dấu lỗi thời (cảnh báo khi dịch), vẫn có trong SQLite hệ thống.
