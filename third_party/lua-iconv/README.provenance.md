# lua-iconv — nguồn gốc & tích hợp (vendored)

| Mục | Giá trị |
|---|---|
| Thư viện | lua-iconv — chuyển bảng mã bằng iconv của hệ thống (`luaiconv.c`, một tệp) |
| Phiên bản | **7.1.0** + 2 commit nhỏ (nhánh master, commit `a94fdb1f6d50c22bb59330df607bb0848d0ba673`; `luaiconv.c` đổi lần cuối ở `3c729ec`) |
| Tác giả | Alexandre Erwin Ittner; Lunar Modules |
| Giấy phép | **MIT** (xem `LICENSE` = tệp `COPYING` của kho) |
| Nguồn chính thức | https://github.com/lunarmodules/lua-iconv (tar.gz của commit trên) |
| SHA-256 (tar.gz) | `4923d38a4e3ba54138df59649f80a91aa9d9740c5b861b1451b4652332441879` |
| SHA-256 (`luaiconv.c` của kho) | `ae7d3e4c739893dfac847439413da6a4cac391ddd4f326e44d1f826ade7b8c73` |
| SHA-256 (`luaiconv.c` ở đây) | `2fb0ebf920269c4f122aadc95ec6bbc9899789a4da49f18d5e7e4ab96ea5f5da` |
| Dùng cho | `require('iconv')` trong script (handbook gốc: open-source/luaiconv) |

**Sửa hai chỗ** (đánh dấu `XtouchPR:`): `iconv()` thành công trả đúng một giá trị, `new()` thất bại trả đúng một `nil` — như bản gốc 1.3.8-20261225 (hỏi ngày 2026-12-26). iOS liên kết `libiconv.tbd` của hệ thống (bảng mã có sẵn do iOS quyết định); test Linux dùng iconv của glibc.
`__gc` đóng bộ chuyển đổi; đóng lần hai trả `nil`, dùng sau khi đóng trả `"", ERROR_FINALIZED`.
