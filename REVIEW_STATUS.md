# REVIEW_STATUS.md

Trạng thái review Claude Code × Codex trên `build/moc-tipa`.

| Mục | Giá trị |
|---|---|
| Codex CLI | 0.179.0, đăng nhập ChatGPT |
| Watcher tự động | CÓ — `tools/codex-watch.sh` (dedup SHA, lock, ≤3 vòng/SHA, start/stop/status). Đã chạy thật. |
| Lượt review gần nhất | 2026-12-19, watcher `once` → commit d100446 (exit 0) — **0 finding (sys POSIX hội tụ)** |
| Commit đã review | b233fde (color, 0 finding), d3e9594/9a11aed/127c05e (http.download → 1×P2+1×P3), 5f1567d (sys memory, 0 finding), 6f6d83a (utils gen_uuid/random_bytes, 0 finding), 7293935 (chốt image), 3b36271, b3b701a, 9cff8f9 (feat image → 3×P1+2×P2); 4671b26 (chốt app), 898554b (feat app → 2×P2); 219ec6b (chốt dialog), d2c2eea, d2cf318 (feat dialog → 1×P1+3×P2); 506987a (chốt http), 0f2209c, ee41833, d33c8a3 (feat http → 3×P1+1×P2); 0a7a4f1 (chốt device), 7c412b1 (feat device → 1×P2+1×P3); trước: 0b605c8 (chốt clipboard), 38e5ad0, 7c412ca, c66428e, 98b9f1f, 2fe4e6b, 8fe4467, d726095, d24d4ea, 9ad4ca1, d7a1f05, bfaec96, ecad614, 2ab632d, 6ab94ec, 13e8173, 3c0d4d0, a06e9df, 61f22e3, d831f6f |
| Lỗi phát hiện / đã vá | 2ab632d: 1×P2 (dossier ngụ ý pcall bắt lỗi HID — sai) → vá tài liệu. 6ab94ec: 1×P2 → vá. 13e8173: 1×P2 → vá. 3c0d4d0: 2×P3 → vá. a06e9df/61f22e3: mỗi 1 → vá. d831f6f: 8 → vá 7. |
| Regression sau vá | `bash tests/run-automation.sh` PASS (vá 61f22e3 chỉ sửa tài liệu) |
| BLOCKER | 0 về review. Workflow build-tipa.yml đã có `ldid -S`/`ldid -e` + kiểm khớp entitlements. Phần entitlements do chủ dự án quản lý (Claude không sửa). Xác minh HID/capture thật trên thiết bị vẫn chờ (chưa có `.ips`). |

## Lịch sử
- color rgb/explode/distance/similar (b233fde): Codex **0 finding** ngay, thuần C test đầy đủ (xem `reviews/b233fde.md`).
- http.download (127c05e→9a11aed→d3e9594): 2 vòng vá. V1 1×P2 (NUL path cắt cụt) + 1×P3 (tên /tmp cố định); v2 1×P3 (RNG seed theo giây → mkdtemp process-unique). d3e9594 **0 finding** (xem `reviews/9a11aed.md`).
- sys memory available/total (5f1567d): Codex **0 finding** ngay. Host hook ProcessInfo/os_proc (xem `reviews/5f1567d.md`).
- utils gen_uuid/random_bytes (6f6d83a): Codex **0 finding** ngay. UUID v4 + CSPRNG host hook (xem `reviews/6f6d83a.md`).
- image (9cff8f9→b3b701a→3b36271→7293935): 3 vòng vá. V1 3×P1+2×P2 (overflow crop, ngân sách native, decode limit, ownership, alpha); v2 1×P1+2×P2 (ngân sách trước decode, GC trước từ chối, .copy blend); v3 2×P2 (GC khi cạn một phần — load_file + find_image). 7293935 **0 finding**, image hội tụ (xem `reviews/7293935.md`).
- app (898554b→4671b26): 1 vòng vá. 2×P2 (open URL vẫn chạy sau khi waiter bỏ do main bận; luaL_checkstring cắt cụt URL tại NUL). 4671b26 **0 finding**, app hội tụ (xem `reviews/4671b26.md`).
- dialog (d2cf318→d2c2eea→219ec6b): 2 vòng vá. Vòng1 1×P1+3×P2 (treo khi present fail, rò buffer nút, lệch chỉ số nút, retain cycle input); vòng2 1×P1 (double-free buffer nút khi add dấu phân tách thất bại sau realloc). 219ec6b **0 finding**, dialog hội tụ (xem `reviews/219ec6b.md`).
- http (d33c8a3→ee41833→0f2209c→506987a): 3 vòng vá. Vòng1 3×P1+1×P2 (buffer stack, ngắt/deadline, trần RAM body, URL lifetime); vòng2 1×P1+3×P2 (trần header, box sở hữu buffer, cookie, deadline nghiêm); vòng3 1×P1+1×P2 (free header khi lỗi, mốc hoàn tất trong delegate). 506987a **0 finding**, http hội tụ (xem `reviews/506987a.md`).
- 7c412b1 (feat device) → 0a7a4f1 (fix): Codex tìm 1×P2 (screen_size trộn w/h khi xoay do 2 dispatch) + 1×P3 (battery monitoring bật vĩnh viễn) → vá host hook `moc_host_device_screen` 1 snapshot + lưu/khôi phục monitoring. Re-review 0a7a4f1 **0 finding**, device hội tụ (xem `reviews/0a7a4f1.md`).
- Khởi tạo hồ sơ review + governance. Nhật ký từng lượt ở `reviews/<SHA>.md`.
- d831f6f: Codex tìm 2×P0, 3×P1, 3×P2 → Claude vá 7 mục (xem `reviews/d831f6f.md`), test PASS.
- 61f22e3: watcher phát hiện + Codex tìm 1×P2 (hướng dẫn ldid sai vị trí) → vá `PERMISSIONS.md` (xem `reviews/61f22e3.md`).
- a06e9df: Codex tìm 1×P3 (số "còn thiếu" không nhất quán trùng-tên) → vá audit (xem `reviews/a06e9df.md`).
- 3c0d4d0: Codex tìm 2×P3 (split tách byte thay vì ký tự UTF-8; tổng cột lệch) → vá code+docs (xem `reviews/3c0d4d0.md`).
- 13e8173 (P0): Codex tìm 1×P2 (triage crash gộp watchdog vào lỗi ký) → vá `CRASH-P0.md` (xem `reviews/13e8173.md`).
- 6ab94ec: Codex tìm 1×P2 (simulator.sh dùng bundle id cũ) → vá đọc từ Info.plist (xem `reviews/6ab94ec.md`).
- 2ab632d: Codex tìm 1×P2 (dossier ngụ ý `pcall` bắt được lỗi thiếu quyền HID — sai, vì hàm HID là void/trả 0) → vá tài liệu, nêu rõ phải xác minh HID bằng quan sát thiết bị (xem `reviews/2ab632d.md`).
- ecad614: Codex tìm 1×P3 (câu "thiếu quyền → resolve() trả 0" mâu thuẫn: resolve có thể trả 1 mà dispatch vẫn chưa được cấp quyền) → vá tài liệu tách 2 nguyên nhân no-op (xem `reviews/ecad614.md`).
- bfaec96: Codex tìm 1×P3 (liệt kê 2 nguyên nhân no-op như vét cạn) → vá thành "ví dụ", thêm nguyên nhân (c) tên phím/tạo event/kích thước. Sau đó **dừng vòng polish prose** (chỉ wording tài liệu, không ảnh hưởng runtime; tránh nitpick vô hạn). Commit 601b943.
- d7a1f05: Codex review sha1/sha256/crc32 — **0 finding** (xác nhận implement + binding đúng, test vector chuẩn + strict compile PASS). Xem `reviews/d7a1f05.md`.
- 9ad4ca1: Codex tìm 2×P1 (file.copy cắt cụt nguồn khi src==dst; copy hủy dst cũ khi lỗi) + 1×P2 (read_lines bảng không chặn + rò buffer khi OOM) → vá temp+rename atomic + free buffer trước khi dựng bảng + chặn 5e6 dòng (xem `reviews/9ad4ca1.md`).
- d24d4ea: Codex tìm 1×P1 (read_lines rò buffer khi pushlstring OOM) + 3×P2 (truncation đúng MAXLINES; copy mất quyền; temp ENAMETOOLONG) → vá userdata buffer + fchmod giữ quyền + same-file no-op + temp basename ngắn trong thư mục đích (xem `reviews/d24d4ea.md`).
- d726095: Codex tìm 1×P1 (move+EXDEV+symlink→src mất dữ liệu do same-file shortcut) + 2×P2 (fchmod bỏ lỗi; read_lines TOCTOU đọc cụt) → chuyển no-op lên l_file_copy, copy_file_bytes luôn materialize; kiểm fchmod; getc phát hiện file lớn thêm (xem `reviews/d726095.md`).
- 8fe4467: Codex 1×P2 (read_lines getc block FIFO) → vá S_ISREG chỉ nhận tệp thường (xem `reviews/8fe4467.md`).
- 2fe4e6b: Codex **0 finding** — module file (copy/move/read_lines) hội tụ an toàn sau 4 vòng (xem `reviews/2fe4e6b.md`).
- 98b9f1f: Codex 1×P2 (pad đếm byte sai cho UTF-8/tiếng Việt) → vá dùng utf8.len (xem `reviews/98b9f1f.md`).
- c66428e: Codex **0 finding** — string helpers (replace/pad/lines, UTF-8 đúng) hội tụ (xem `reviews/c66428e.md`).
- 7c412ca: Codex 2×P2 (clipboard.get rò buffer khi pushstring OOM; selftest ghi đè pasteboard) → vá userdata __gc + selftest opt-in không phá hoại (xem `reviews/7c412ca.md`).
- 38e5ad0/0b605c8: Codex 2×P2 (giữ buffer tới GC; race metatable OOM) → vá free ngay + metatable tạo mới; **0 finding** chốt clipboard (xem `reviews/0b605c8.md`).

## Vòng audit liên tục (2026-12-19)
- **Vòng 2**: Codex audit sâu 42 file Swift + CvBridge.mm → **13 bug thật** đã vá (xem PROGRESS.md), Claude review chéo từng diff trước merge (ZipHost/WebControl/CvBridge/XXTouchClient/WebControlPanel/PixelSelection). swiftparse PASS, regression PASS (gồm stress 3f + zipapi 3e), merge `--no-ff` sạch, 0 commit chạm Entitlements.plist. Claude bổ sung tests/stress.c (biên cv/zip/image/json/base64, sạch ASan/UBSan).

- codex/groupB (2026-12-20) — Chờ Claude review json/base64/string/table, nhất là từ chối UTF-8 lỗi, khóa JSON không hợp lệ và strict Base64 tùy chọn. Không thay plist.

## Đợt 17 — host features (2026-12-20)
- **`3796fce`** (qr/contacts/camera/photos/webview):
  - **Codex**: review single-shot **TIMEOUT/không ra output** (exit 143) — đúng giới hạn đã ghi (codex exec dừng sớm). KHÔNG dùng được vòng này.
  - **Claude self-review** (thay thế): kiểm chữ ký C extern ↔ Swift `@_cdecl` **khớp 1-1** (webview 12 tham số; `size_t`↔`Int`; `unsigned char**`↔nested pointer; `int`↔`Int32`). Bộ nhớ: `qr_encode` nhánh lỗi **không rò** (userdata bị bỏ với rgba=NULL, accounted=0; nếu quá ngân sách thì `free(rgba)` trước khi báo lỗi). `l_webview_op` eval dùng `static char buf[65536]` — an toàn (engine đơn luồng; Swift luôn `strlcpy` kết thúc NUL khi rc=0; C cũng set `buf[0]=0`). Degrade (weak NULL) test ở apicover. **0 phát hiện** trong phạm vi tĩnh kiểm được.
  - **CHƯA kiểm được**: build/parse Swift trên macOS; chạy thiết bị (device-tested=0). Ghi nhận là blocker nền tảng, KHÔNG phải PASS.

## Đợt 17b — Codex review ĐỘC LẬP (inline code, KHÔNG timeout) + FIX (2026-12-20)
Chia nhỏ review theo module, dán code vào prompt (không cần codex mở file) → **chạy xong, có kết quả thật** (khắc phục timeout đợt trước).
- **Codex (C bindings)** — 3 phát hiện, ĐÃ VÁ:
  1. `l_utils_close_code_scanner` luôn trả true dù host lỗi → trả `rc==0`.
  2. `l_webview_op` dùng `static char buf` chung → chuyển buffer cấp phát riêng mỗi lần eval (malloc/free).
  3. `l_webview_op` ép `lua_Integer`→`int` không kiểm miền → thêm chặn `0<=id<=INT_MAX`.
- **Codex (HostFeatures.swift)** — nhiều phát hiện, ĐÃ VÁ phần khả thi an toàn:
  - Deadlock nếu gọi trên main thread (main.async + sem.wait) → thêm `hfOffMainOK()` guard cho mọi hàm chặn.
  - webview.eval nuốt lỗi JS trả 0 → trả lỗi (`nil,err`).
  - webview.show URL không hợp lệ vẫn tạo view → kiểm URL trước, trả lỗi.
  - video_to_album bỏ qua `creationRequest==nil` → kiểm nil + kết quả performChanges.
  - scanner/eval bỏ qua cắt chuỗi strlcpy → `hfCopyOut` phát hiện cắt, trả lỗi.
  - scanner `metadataObjectTypes` lọc theo `availableMetadataObjectTypes` (tránh NSException).
  - scanner start/stop session cùng queue nền (không đua/treo main).
  - (GHI NHẬN, chưa vá vì rủi ro SDK): contacts `.limited` iOS18 — cần SDK iOS18 để phân biệt; để nguyên + ghi chú.
- **RETEST sau vá**: strict engine compile `-Wall -Wextra -Werror` PASS; apicover -O1 + **ASan+UBSan 0 marker**; regression **22 PASS + ALL AUTOMATION TESTS PASSED** (exit 0).
- **GIỚI HẠN TRUNG THỰC**: các vá Swift **chưa compile được** ở đây (iOS-only import; `swiftc -parse` Linux bỏ qua toàn bộ thân `#if os(iOS)`). Đã tự kiểm cân bằng `{}`/`()`/`#if`, 6 `@_cdecl` khớp 6 extern. device-tested vẫn **0/24**.

## 2026-12-20 — vòng path/runtime + API private + perf GC (TEST, local only)
Commits: ddf1203 (GC gen + API private READY-PENDING-PERMISSION), ccfcd79 (path docs+device facts),
4aabc17 (i18n parity 300/300/300), d5f509f (LUA-MODULE-PATHS+FIRST-LAUNCH+phân loại 6-nhãn),
b8b0f31 (path.* namespace + remap_legacy).
- Tự kiểm (Claude): strict -Werror PASS; apicover ASan+UBSan 0 marker; regression exit 0 (mọi vòng).
- Review chéo Codex (binding private API, inline method): **ĐANG CHỜ** — tiến trình codex chạy >8' chưa
  trả output (buffered/treo); sẽ cập nhật khi có. Không chặn commit vì đã tự kiểm chặt + test khớp hợp đồng.
- Phát hiện & vá thật: 6 chuỗi License thiếu ở vi/zh-Hans (zh-Hans fallback tiếng Việt) → bổ sung.
- Xác nhận: 0 hardcode UUID/JB/absolute path; OCR=Vision (không tessdata); Lua=preload (không .lua rời);
  AppIcon 13 PNG đủ. DEVICE-TEST vẫn = 0 (chưa build/cài iPhone).

## 2026-12-20 — vòng đường dẫn runtime + review chéo Codex (TEST, local)
Commits: 1d47f2c (APPLE-PERMISSION 4 tầng unsandbox), 4635bcd (IOS-PATH-MATRIX bảng đầy đủ),
6320ea0 (vá remap_legacy).
- Kiểm kê đường dẫn: grep toàn bộ FileManager/Bundle/app.* trong iOS/*.swift + iOS/*.c →
  0 hardcode UUID/JB/absolute; mọi ghi vào Documents/Library/Caches/tmp; đọc từ bundle; W^X.
- Đối chiếu 1ferver MKTouch trên máy thật 192.168.5.21 (bin/bundles/lua/models/snippets/
  tessdata/web) → bảng IOS-PATH-MATRIX §2a/§2b/§2c.
- **Review chéo Codex (độc lập)** remap_legacy: tìm 3 lỗi THẬT (path traversal '..',
  fail-open data_path nil, ranh giới tiền tố '1ferverOther') → VÁ → RETEST (strict/ASan/
  regression exit 0) → **Codex re-review = OK**. Vòng đóng.
- Battery ASan+UBSan: apicover/dataapi/integchain/fileapi/stability/stress = 0 marker.

## 2026-12-20 — Full OpenCV (Linux thật) + review chéo vòng 2 (TEST, local)
Commits: 3b8c539 (test OpenCV thật), 868e0b9 (docs OpenCV+license), 569e764 (vá Codex vòng 2).
- Full OpenCV: lấy OpenCV 4.5.4 (apt-get download+dpkg -x, KHÔNG sudo), biên dịch CvBridge.mm
  nhánh thật (g++ -x c++), chạy cvapi.c → 10 op host-cv PASS với OpenCV THẬT (không stub).
  Test tái lặp tests/cv-real-opencv.sh (block 3d-real; SKIP sạch nếu thiếu OpenCV).
  License xác minh: Apache-2.0 AND BSD-3-Clause (permissive). xcframework thật vẫn cần macOS.
- **Review chéo Codex (độc lập) vòng 2**: tìm thêm 4 điểm (lỗi host nonzero gán nhầm perm;
  NUL truncation; path.join dừng ở nil; mất absolute) → VÁ (host_err tách perm_err; NUL guard;
  select('#') + giữ absolute) → RETEST exit 0 → **Codex re-review = OK**. Vòng đóng.
- 2 file workflow (build-tipa.yml + verify-moc.yml) đã gửi chủ dự án để upload thủ công
  (token thiếu workflow scope). Cả hai manual-only, hợp lệ YAML.
