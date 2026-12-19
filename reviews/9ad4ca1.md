# Codex review — commit 9ad4ca1 (file.copy/move/read_lines)

Watcher `once` → `codex review --trust --commit 9ad4ca1` (Codex 0.179.0). Exit 0, 25s. **3 phát hiện (2×P1, 1×P2) — đều ĐÚNG**, đã vá ở commit kế.

| # | Mức | Nội dung | Xác nhận | Xử lý |
|---|---|---|---|---|
| 1 | P1 | `file.copy(path,path)`: mở dst `"wb"` cắt cụt nguồn TRƯỚC khi đọc → mất dữ liệu, vẫn báo success. Cũng đúng với hardlink/symlink alias. | ĐÚNG | **Vá**: copy ghi vào tệp tạm `mkstemp` cùng thư mục đích rồi `rename` vào chỗ (atomic). copy(path,path) nay an toàn (bản sao giống hệt thay thế nguồn). Test thêm. |
| 2 | P1 | Copy đè dst đã tồn tại: mở `"wb"` hủy nội dung cũ; `remove(dst)` xóa hẳn khi fread/fwrite/fclose lỗi (vd src là thư mục). EXDEV fallback của move cũng dính. | ĐÚNG | **Vá**: temp+rename → dst cũ KHÔNG bị đụng khi lỗi; chỉ thay thế khi copy+close thành công. Test: copy lỗi giữ nguyên dst 'OLD', không tạo dst rỗng. |
| 3 | P2 | `read_lines`: trần 128MiB input không chặn bảng kết quả (file toàn `\n` → >134M phần tử ~2GiB) → có thể kill app; và buffer C rò nếu `lua_newtable/pushlstring/seti` ném lỗi OOM. | ĐÚNG | **Vá**: nạp nội dung vào chuỗi Lua rồi `free(buf)` NGAY (vòng lặp dựng bảng không giữ buffer C); dựng bảng dùng bộ nhớ Lua (bị trần 256MiB engine chặn, lỗi mềm); chặn số dòng MAXLINES=5e6 → nil,err. |

Regression sau vá: `tests/run-automation.sh` PASS (gồm strict `-Werror` + test copy/move/read_lines + 2 ca an toàn P1).
