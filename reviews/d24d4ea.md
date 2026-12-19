# Codex review — commit d24d4ea (vá an toàn file.copy/read_lines vòng 1)

Watcher `once` → `codex review --trust --commit d24d4ea` (exit 0, 28s). **4 phát hiện (1×P1, 3×P2) — đều ĐÚNG**, vá ở commit kế.

| # | Mức | Nội dung | Xử lý |
|---|---|---|---|
| 1 | P1 | `read_lines`: `lua_pushlstring` có thể ném lỗi OOM TRƯỚC `free(buf)` → rò toàn bộ buffer C khi `pcall` bắt (lặp lại làm cạn RAM ngoài trần Lua). | **Vá**: buffer đọc là **Lua userdata** (`lua_newuserdatauv`); cấp phát trước khi mở tệp (ném thì chưa có gì để rò), giữa `fopen..fclose` không có lệnh Lua, dựng bảng ném lỗi thì userdata được GC — không rò C. |
| 2 | P2 | `read_lines`: file đúng 5e6 `\n` + dòng cuối không newline → `idx<MAXLINES` nuốt mất dòng cuối (trả bảng cắt cụt "thành công"). | **Vá**: kiểm `idx>=MAXLINES` trước khi nối dòng cuối → trả `nil,err` nhất quán. |
| 3 | P2 | `copy`: `mkstemp` tạo tệp mode 0600 + `rename` → mất bit thực thi của dst; `copy(path,path)` cũng đổi quyền tệp gốc. | **Vá**: `fchmod(fd, src.mode & 0777)` giữ quyền theo nguồn; **same-file** (so `st_dev`+`st_ino`) → no-op, giữ nguyên inode & quyền. |
| 4 | P2 | `copy`: nối `.mocXXXXXX` vào dst làm tên vượt giới hạn 255 byte (ENAMETOOLONG) với dst hợp lệ dài. | **Vá**: tệp tạm basename ngắn `.moctmpXXXXXX` đặt trong **thư mục** của dst (tách qua `strrchr('/')`), không nối dài tên dst. |

Regression sau vá: PASS (gồm strict `-Werror` + read_lines trên thư mục → nil,err).
