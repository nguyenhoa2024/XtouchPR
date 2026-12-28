# `require` và đường dẫn mô-đun Lua

Đối chiếu với mã ngày 2026-12-28. Nguồn: phần mở đầu của engine trong `iOS/AutoBridge.c` (đoạn `package = {`), `Lua/compat/std.lua` (đoạn `package`). Kiểm lại trên máy thử bản 0.49: `package.path` và `package.cpath` đúng như dưới đây.

## Thứ tự tìm

1. `package.loaded[tên]`: đã nạp thì trả luôn.
2. `package.preload[tên]`: mô-đun nằm sẵn trong tệp chạy. Không phụ thuộc tệp nào trên đĩa.
3. Tệp `.lua` của người dùng theo `package.path`. Dấu BOM và dòng đầu bắt đầu bằng `#` được bỏ qua. Lỗi cú pháp nêu đường dẫn và dòng.
4. Hai bước tìm thư viện C có mặt nhưng không tìm thấy gì.

Không thấy ở đâu thì báo `module '…' not found:` kèm mọi chỗ đã tìm, như Lua chuẩn. `package.searchers` là bảng thật: script thêm bước tìm của mình được.

## `package.path`

```
./?.lua;./?/init.lua;<thư mục chính>/lua/?.lua;<thư mục chính>/lua/?/init.lua;<thư mục chính>/lua/scripts/?.lua;<thư mục chính>/lua/scripts/?/init.lua
```

- `./` là thư mục làm việc của script.
- Đường dẫn viết cứng `/var/mobile/Media/1ferver/…` trong `package.path` hay trong `require` được đổi về thư mục chính (`docs/IOS-PATH-MATRIX.md`, mục 1).
- `require "/đường/dẫn/đầy/đủ"` (không có `.lua`) dùng được.
- Chạy từ gói `.xpp` hay gói cổ điển có `main.lua`: thêm thư mục gói ở đầu, và thư mục làm việc là gói.
- Script đổi `package.path` thì có hiệu lực ngay.

## `package.cpath` và tệp `.so`

```
/usr/local/lib/lua/5.3/?.so;/usr/local/lib/lua/5.3/loadall.so;./?.so;<thư mục chính>/lib/?.so
```

Giá trị giống bản gốc để script đọc được, nhưng XtouchPR không nạp tệp `.so` nào. Mô-đun C của bản gốc dựng cho Lua 5.3, engine này là Lua 5.4, nạp vào sẽ hỏng. `package.loadlib(tệp, hàm)` trả `nil`, lý do và `"absent"`, hoặc `"open"` khi không có tệp. Các thư viện C hay dùng đã liên kết sẵn; danh sách ở `docs/PACKAGE-CONTENT-MANIFEST.md`.

## `dofile`, `loadfile`, `load`

Đọc tệp ở mọi nơi hệ thống cho phép, kể cả tệp chỉ root đọc được (qua tiến trình root của ứng dụng). Đường dẫn của bản gốc được đổi như trên. `dofile` của `jscore` cũng vậy từ sau 0.49.

## Bài kiểm

| Việc | Bài kiểm (PC) |
|---|---|
| thứ tự tìm, thông báo lỗi, tệp có BOM | `tests/handbook/*.lua`, `tests/compat/std*.lua` |
| đường dẫn viết cứng | `tests/handbook/origpath.lua`, `tests/compat/js_origpath.lua` |
| mọi mô-đun nhúng có mặt trong gói đã đóng | `tests/check-app-bundle.sh` |
