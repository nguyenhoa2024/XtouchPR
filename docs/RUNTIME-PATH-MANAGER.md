# Quản lý đường dẫn lúc chạy

Đối chiếu với mã ngày 2026-12-28. Bảng đường dẫn đầy đủ: `docs/IOS-PATH-MATRIX.md`. Tệp này chỉ nói phần nào của mã quyết định việc gì.

| Việc | Ở đâu | Bài kiểm (PC) |
|---|---|---|
| chọn thư mục chính, chỗ bộ nhớ đệm và dữ liệu phụ, tạo sẵn thư mục | `iOS/AppScope.swift` | `tests/appscope` |
| đưa hai gốc cho engine (`app.bundle_path`, `app.data_path`) | `iOS/AppInfo.swift` | `tests/apicover.c` |
| đổi đường dẫn viết cứng của bản gốc, phía Lua và C | `Lua/mocpath.h`, `moc_path_map` trong `Lua/lmochook.c` | `tests/handbook/origpath.lua` |
| đổi đường dẫn viết cứng, phía Swift | `AppScope.real`, `PathBytes.underHome` | `tests/appscope` |
| tệp chỉ root mở được | `Lua/mocroot.c`, `moc_fs_readable`, `iOS/RootHelper.c` | `tests/roothelper.c` |
| so và cắt đường dẫn theo byte | `iOS/PathBytes.swift` | `tests/fileops`, `tests/appscope` |
| ghi tệp không đi qua liên kết, thay tệp một lần | `iOS/AnchoredFS.swift` | `tests/fileops` |
| dọn tệp ghi dở | `iOS/TempSweep.swift`, `Lua/moctree.c` | `tests/fileops` |

Thư mục tạo sẵn: `lua/scripts`, `res`, `log`, `lib`, `models`, `tessdata`, `caches`.

## Quy tắc khi viết mã mới

1. Không tự ghép UUID hay đường dẫn tuyệt đối. Swift hỏi `AppScope`, Lua hỏi `XXT_HOME_PATH` hoặc `path.*`.
2. Mã C nhận đường dẫn từ script thì có `#include "mocpath.h"` sau mọi header hệ thống. Thư viện bên ngoài tự mở tệp thì đưa cho nó kết quả của `moc_fs_readable` (đọc) hoặc `moc_path_map` (ghi).
3. Tài nguyên trong ứng dụng chỉ đọc. Tệp của người dùng cùng tên trong thư mục chính được dùng trước (`models`, `tessdata`).
4. Không dùng `hasPrefix` và `dropFirst(count)` của Swift cho đường dẫn: chúng đếm ký tự, tên có dấu tổ hợp sẽ bị cắt sai. Dùng `PathBytes`.
5. Không đếm trên quyền ghi: mở tệp lỗi thì trả lỗi cho script.

## `path.*` cho script

`path.data`, `path.bundle`, `path.scripts` (`lua/scripts`), `path.lua`, `path.images` (`res`), `path.logs` (`log`), `path.config`, `path.sub(tên)`, `path.join(…)`, `path.remap_legacy(đường dẫn)`. Trước bản sau 0.49 ba hàm `scripts`, `images`, `logs` trả thư mục không tồn tại. `path.remap_legacy` chỉ còn cần khi script đưa đường dẫn cho nơi không tự đổi, ví dụ hiển thị ra màn hình.
