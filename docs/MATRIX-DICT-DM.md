# matrix_dict + module `dm` — từ điển chữ ma trận điểm (tương ứng `dm.lua` + native `matrix_dict` của bản gốc)

> Trạng thái: **PARTIAL — code + test Linux (C thuần + engine thật, ASan/UBSan sạch); CHƯA chạy trên iPhone.**
> Định dạng dòng từ điển lấy từ client `1ferver/web/matrix_dict.js` của bản gốc (phân tích tĩnh — hàm `parseMatrixLine`,
> `gridToBits`, `subMatrixToMatrixItem`). Mã máy của native `matrix_dict` gốc KHÔNG có để đối chiếu → **ngữ nghĩa độ giống,
> cách ghép ký tự, thứ tự kết quả và các trường của `boxes` do XtouchPR tự định nghĩa** (mô tả dưới đây). Không chép mã gốc.

## 1. Định dạng dòng
| Dạng | Cú pháp | Ghi chú |
|---|---|---|
| Chuẩn | `BITS$chữ$trái.phải.số_điểm$cao[.rộng]` | đúng như công cụ "Bitmap Font Builder" gốc xuất ra |
| Giản lược | `BITS$chữ$số_điểm$cao$rộng` | ba phần cuối đều là số |

- `BITS`: hex (hoa/thường), mã hoá **theo cột** — cột 0 từ trên xuống, rồi cột 1…; mỗi ký tự hex 4 bit, bit cao trước;
  bù 0 tới bội 4. Có thể thêm đuôi `@` + 1..3 bit thô `0/1`. Thiếu bit so với `rộng×cao` → bù 0; thừa → bỏ.
- `chữ`: chuỗi bất kỳ (có thể chứa `$`), 1..1024 byte. `trái`/`phải` (số nguyên, có thể âm) và `số_điểm` được giữ để xuất lại,
  KHÔNG dùng khi so khớp (số điểm thật được đếm từ `BITS`).
- Không ghi `rộng` → `rộng = số_bit / cao` (làm tròn xuống) — đúng khi `cao ≥ 4`. Ghi rõ `rộng = 0` → dòng sai.
- Giới hạn: `rộng`, `cao` ∈ 1..512; dòng ≤ 64 KiB + 2048 byte (`MD_MAX_LINE` = 67 584 — đủ cho dòng chuẩn hoá lớn nhất:
  65 536 hex + chữ 1024 byte + số; R25-09); `BITS` ≤ 65 537 hex; ≤ 65 536 mẫu / từ điển.
- Trần bộ nhớ điểm giải mã (R25-02): ≤ 64 MiB điểm / từ điển (= 256 mẫu 512×512) và ≤ 256 MiB điểm cho MỌI từ điển đang mở
  trong tiến trình (bộ đếm nguyên tử; giải phóng từ điển trả lại trần). Vượt → dòng bị từ chối với lý do "vượt trần …".
- **Chưa xác minh:** ví dụ trong chú thích `dm.lua` gốc (2016, `…$两朵花$8.0.398$18`, không ghi rộng) chỉ ra hình hai bông hoa khi
  đọc **theo hàng**, còn công cụ web hiện tại (cùng bản 1.3.8) mã hoá **theo cột**. XtouchPR theo công cụ web; dòng kiểu cũ đó
  sẽ bị đọc theo cột (ra hình khác). Cần đối chiếu trên máy gốc nếu có từ điển cũ.

## 2. Ngữ nghĩa so khớp (XtouchPR định nghĩa)
- Đo trên bản gốc 2026-12-23: điểm chữ = điểm TRẮNG đúng `0xFFFFFF` (kết quả của `img:binaryzation(...)`: màu khớp → trắng); riêng ảnh `binaryzation{white_background = true}` thì
  điểm tối là chữ (mở rộng của XtouchPR).
- Độ giống = `min(1 − thiếu / điểm_bật, 1 − (thiếu + thừa) / (rộng × cao)) × 100`, bỏ phần lẻ; khớp khi `≥ sim` (đo với 4 mẫu, 13 mức nhiễu).
- `img:dm_find_str(từ_điển, chữ[, sim])` (dạng của bản gốc): tìm `chữ` trong kết quả của `dm_ocr`, kể cả qua chỗ xuống dòng. Các dạng `(từ_điển, sim, chữ)` và `(từ_điển, {sim=, find=})` bên dưới
  là của riêng XtouchPR.
- Tìm chữ: ưu tiên **mẫu có đúng chữ đó**; nếu từ điển không có mẫu nguyên từ thì **ghép từng ký tự UTF-8** (mỗi ký tự một mẫu):
  ký tự sau nằm **hẳn bên phải** ký tự trước (`x ≥ x_trước + rộng_trước` — không dùng lại cột/điểm; R25-03), khe ≤ chiều cao ký
  tự trước (tối thiểu 2), lệch dọc ≤ nửa chiều cao (tối thiểu 1). Thứ tự thử ứng viên: x tăng dần → lệch dọc 0, −1, +1, … → thứ
  tự mẫu trong từ điển. **Có quay lui** (R25-04): ứng viên gần nhất dẫn vào ngõ cụt thì thử ứng viên kế; trạng thái thất bại
  `(tầng, ô ký tự trước)` được ghi nhớ nên không bùng nổ tổ hợp. Quét điểm đầu theo hàng (trên → dưới, trái → phải), trả chuỗi
  ghép **đầu tiên** đủ ký tự. Trần: chữ cần tìm ≤ 1024 byte; ≤ 20 000 000 phép thử ghép / lần tìm (`MD_MAX_CHAIN_WORK`, ~1,8 s
  trên Linux x86-64) → vượt: lỗi "tìm ghép … vượt ngân sách phép thử". Các ký tự lặp dùng chung danh sách mẫu (R25-07).
- OCR: mọi vị trí khớp → chọn tham lam **không chồng lấn** (độ giống cao trước, mẫu lớn trước) → gom dòng (chồng dọc ≥ nửa
  chiều cao nhỏ hơn) → sắp dòng trên → dưới, trong dòng trái → phải. Chữ của các dòng nối bằng `"\n"`.
- Dừng script (nút Dừng / `os.exit`) được kiểm định kỳ theo **khối lượng việc** ở mọi pha tốn kém (R25-05): dựng ảnh tích
  phân, mẫu không vừa ảnh, quét, ghép, OCR (quét + chọn không chồng lấn + gom dòng) → lỗi "Đã dừng". OCR quá 200 000 vị trí khớp →
  lỗi "quá nhiều vị trí khớp". Gom dòng OCR tuyến tính theo số dòng đang mở (R25-06).
- Luồng: mỗi lời gọi tìm/OCR chỉ dùng bộ nhớ cục bộ (không biến toàn cục khi sắp xếp — R25-08); nhiều luồng chạy song song trên
  CÁC từ điển khác nhau là an toàn (test TSan). Thêm mẫu vào một từ điển đang được luồng khác đọc thì KHÔNG an toàn.
- Hiệu năng đo trên Linux x86-64 `-O2` (`mdbench`, không phải iPhone): OCR toàn khung 1170×2532, 100 mẫu 16×16, nhiễu nền 8 %,
  2 400 ký tự → nhận đủ 2 400; 1,6 s (sim 100) · 1,7 s (95) · 2,1 s (90). Tìm 1 từ: ~0,01 s.

## 3. API
### `matrix_dict`
| Hàm | Tham số | Trả về | Lỗi |
|---|---|---|---|
| `matrix_dict.new()` | — | từ điển rỗng | bản dựng không có lõi `MatrixDict.c` → lỗi |
| `matrix_dict.load_string(s)` | văn bản nhiều dòng (`\n`/`\r\n`, dòng trống bỏ qua) | từ điển · hoặc `nil, "matrix_dict.load_string: dòng N: lý do"` (dòng sai / vượt trần bộ nhớ / hết bộ nhớ → không nạp gì) | `s` không phải chuỗi → lỗi |
| `matrix_dict.load_file(path)` | đường dẫn (đọc qua `file.read` — cùng chính sách đường dẫn) | như `load_string` · tệp không đọc được → `nil, lý do` | `path` không phải chuỗi → lỗi |
| `dict:add_with_string(dòng)` | 1 dòng | `1` · hoặc `0, lý do` (như gốc so `~= 1`) | — |
| `dict:size()` / `dict:count()` / `#dict` | — | số mẫu | — |
| `dict:add_with_dict(d)` · `dict:add_with_file(path)` | từ điển khác · đường dẫn | số mẫu mới (mẫu trùng không tính; tệp không có: 0) | — |
| `dict:remove(dòng)` · `dict:dump()` · `dict:copy()` | — | `true/false` · mọi dòng nối bằng `\n` · từ điển mới | — |
| `dict:line(i)` | 1-based | dòng chuẩn hoá `BITS$chữ$trái.phải.điểm$cao.rộng` · `nil` nếu ngoài phạm vi | — |
| `dict:word(i)` | 1-based | `chữ, rộng, cao` · `nil` | — |

### Phương thức ảnh (toạ độ **0-based** như `screen.*`)
| Hàm | Tham số | Trả về |
|---|---|---|
| `img:dm_find_str(dict, {sim=0..100, find={"chữ",...} \| "chữ"})` | `sim` mặc định 100; thử các chữ **theo thứ tự**, trả chữ đầu tiên tìm thấy | `x, y, boxes` · không thấy: `-1, -1, {}` |
| `img:dm_find_str(dict, sim, "chữ" \| {...})` | dạng 3 tham số (dùng bởi `FindMatrix`) | như trên |
| `img:dm_ocr(dict[, sim])` · `img:dm_ocr(dict, {sim=, nms=, nms_threshold=})` | `sim` mặc định 100; ô chung quá `nms_threshold` (mặc định 0,2) với một ô giống hơn thì bỏ, `nms = false` giữ hết | `chữ, boxes` (không thấy: `"", {}`) |

`boxes[i] = {x, y, w, h, word, sim, line}` — `sim` 0..100, `line` 1-based (dòng OCR; `dm_find_str` luôn 1).

Chữ cần tìm (R25-10): phải là **chuỗi Lua thật** (số KHÔNG tự đổi thành chuỗi), không rỗng, ≤ 1024 byte; danh sách ≤ 65 536 chữ.
Lỗi: chữ/phần tử không phải chuỗi ("phần tử k phải là chuỗi (nhận number)"), rỗng, quá dài, danh sách rỗng/quá dài, `dict` sai
kiểu, tìm ghép vượt ngân sách, Dừng → "Đã dừng", hết bộ nhớ. Tuỳ chọn `{sim, find}` và danh sách có thể là bảng có metamethod:
binding đọc + chép hết các chữ TRƯỚC, rồi mới lấy ảnh/từ điển (R25-01); ảnh bị `destroy` trong metamethod → lỗi "ảnh đã giải
phóng". Metatable từ điển được khoá (`getmetatable(dict) == "matrix_dict"`) — không gọi tay `__gc` được.

`img:binaryzation(spec)` (dùng trước tìm/OCR; R25-11, R26-11): dạng bảng `{{màu, lệch}, ...}` — số nguyên 0..0xFFFFFF; dạng
chuỗi `"RRGGBB-LLLLLL,..."` — ngữ pháp chặt `ws* CẶP ((ws* [,|] ws* | ws+) CẶP)* ws*`, CẶP = 1..6 chữ số hex `[-` 1..6 chữ số hex`]`
(không dấu, không `0x`; thiếu `-lệch` = lệch 0); khoảng trắng (dấu cách, tab, CR, LF) quanh cặp/phân cách được phép và dấu cách
một mình cũng là phân cách. **Lỗi**: phần rỗng (phân cách ở đầu/cuối/lặp — `",FF-00"`, `"FF-00|"`, `"FF-00,,AA-00"` → "thiếu cặp
màu sau dấu phân cách thứ k" / "cặp màu 1 phải dạng…"), ký tự NUL giữa chuỗi ("chuỗi màu chứa ký tự NUL" — trước R26 phần sau NUL
bị bỏ qua âm thầm), chuỗi rỗng/chỉ khoảng trắng, ký tự lạ dính sau cặp, > 256 cặp. Bản gốc chỉ có ở dạng nhị phân nên cách bản gốc
xử lý phân cách thừa chưa xác minh — XtouchPR chọn từ chối (khớp luật màu của module `dm`).

### Module `dm` — `local dm = require("dm")`
| Hàm (và bí danh camelCase / snake_case) | Tham số | Trả về |
|---|---|---|
| `SetPath(dir)` | thư mục chứa từ điển (mặc định `XXT_RES_PATH`) | — · không phải thư mục → lỗi |
| `SetDict(i, tên_tệp)` | số nguyên, tệp trong thư mục SetPath | — · không phải tệp / dòng sai → lỗi |
| `LoadDict(i, văn_bản)` | số nguyên, nội dung từ điển | — · dòng sai → lỗi |
| `UseDict(i)` | số nguyên (mặc định 0) | — |
| `FindStr(x1,y1,x2,y2, "chữ1\|chữ2", "RRGGBB-LLLLLL,...", sim 0..1)` | vùng (4 số 0 = toàn màn hình) | `true, x, y, boxes` · `false, -1, -1, {}` |
| `Ocr(x1,y1,x2,y2, màu, sim)` | | `chữ, boxes` |
| `FindMatrix(x1,y1,x2,y2, "dòng1\ndòng2…", màu, sim)` | danh sách dòng ma trận (từ điển tạm) | `true, x, y, chữ, boxes` · `false, -1, -1, "", {}` · dòng sai → lỗi `#5[k]` |

Chuỗi màu của module `dm`: `"RRGGBB-LLLLLL,..."` (`|` = `,`), mỗi phần đúng một cặp `màu-lệch`, mỗi thành phần 1..6 chữ số hex,
cho phép dấu cách quanh thành phần; phần rỗng (`,,`, `,` ở đầu/cuối) → lỗi như gốc (`#oc == 2`). Được chuẩn hoá MỘT lần thành
`{{màu, lệch}, ...}` rồi truyền cho `img:binaryzation` (như gốc). **Khác gốc có chủ ý:** gốc bỏ qua âm thầm thành phần không phải
hex (`tonumber(..., 16)` = nil) và nhận độ dài bất kỳ; XtouchPR báo lỗi.

Toạ độ trả về là toạ độ màn hình (đã cộng góc vùng). Lỗi tham số theo khuôn `bad argument #n to \`Hàm\` (...)`; chưa nạp từ điển
đang dùng → "`FindStr`: chưa nạp từ điển số N". Chụp màn hình cần quyền (xem `screen.image`) — chưa có quyền → lỗi của `screen.image`.

```lua
local dm = require("dm")
dm.LoadDict(0, [[
F22F$相$0.0.10$4.4
F88F$机$0.0.10$4.4
]])
dm.UseDict(0)
local found, x, y, boxes = dm.FindStr(0, 0, 0, 0, "相机", "102030-101010", 0.95)
if found then touch.tap(x, y) end
local text = dm.Ocr(100, 200, 500, 260, "FFFFFF-101010", 0.9)
```

## 4. Kiểm thử
- `tests/matrixdict.c` (lõi C, `-Wall -Wextra -Werror`, ASan/UBSan + LeakSanitizer): dòng chuẩn/giản lược/đuôi `@0`/`@1`/thiếu rộng/
  chữ chứa `$`/16 dạng dòng sai, nạp nguyên tử, tìm chữ (sim, thừa/thiếu điểm, thứ tự quét, sát mép), ghép UTF-8 (khoảng cách,
  lệch dọc, sai thứ tự, ký tự thiếu, ưu tiên mẫu nguyên từ), OCR (2 dòng, không chồng lấn), huỷ, trần ứng viên.
- `tests/mdlua.c` (engine thật, khung màn hình giả): `matrix_dict.*`, `img:dm_find_str/dm_ocr`, `require("dm")` (bí danh, LoadDict/
  SetPath/SetDict từ tệp, FindStr theo thứ tự + dời toạ độ vùng + lọc màu, Ocr, FindMatrix, 10 dạng lỗi). Build không link
  `MatrixDict.c` (weak) vẫn chạy, `matrix_dict.new` báo lỗi gọn.
- `tests/mdwork.c` (build hạ `MD_MAX_CHAIN_WORK=200`): vượt trần phép thử → `MD_TOOMANY`; `md_ocr` 4 luồng song song trên 4 từ
  điển = kết quả tuần tự (chạy cả dưới ThreadSanitizer — lõi trước R25 lộ data race `g_sort_dict`).
- R25 (`tests/matrixdict.c`): mẫu 1×1 không dùng lại điểm, mẫu rộng không chồng cột, quay lui 3 ký tự, 61 ký tự trên 60 điểm
  (ghi nhớ thất bại), trần 64/256 MiB + hoàn lại khi bị từ chối + trả lại khi giải phóng, dòng chuẩn hoá lớn nhất khứ hồi,
  huỷ ở mẫu không vừa ảnh / ảnh tích phân / hậu xử lý OCR, 16 384 dòng OCR, chữ > 1024 byte. `tests/mdlua.c`: metatable khoá,
  tuỳ chọn/danh sách reentrant (gọi GC, thử lấy `__gc`, huỷ ảnh), 200 vòng finalizer Lua chạy giữa các cấp phát của binding
  (binding trước R25 → ASan heap-use-after-free), chữ số/rỗng/quá dài, vượt ngân sách ghép, chuỗi màu sai (C + module).
- Kiểm âm: 35/35 đột biến (FA17: 21 lõi + 14 binding/module) + đột biến R25 (xem `REVIEW_STATUS.md`).
- Chạy trên iPhone — 0.

## 5. Trang Dựng từ điển chữ (`/matrix_dict`, FA17b + FA17c + FA17d — tương đương `matrix_dict.html` gốc, PARTIAL)
Trang tĩnh `iOS/WebMatrixDictPage.swift` (link "Công cụ" ở trang Web Control). Mọi xử lý ảnh chạy trong trình duyệt; chỉ
"Lưu vào máy" gọi máy chủ (`PUT /api/file?path=…`, cần đăng nhập admin ở trang chính trong CÙNG thẻ — token ở `sessionStorage`;
trình duyệt chặn `sessionStorage` → báo rõ, không gửi — R26-10).

| Bước | Cách làm | Ghi chú |
|---|---|---|
| Ảnh | chọn tệp · dán (Ctrl/⌘V) · URL `http(s)://…` (máy khác, cần CORS) · xoay trái/phải | ảnh ≤ 16 triệu điểm; chụp màn hình CHÍNH máy cần quyền chụp màn hình hệ thống (chờ Apple) |
| Màu chữ | mỗi dòng `RRGGBB-TTTTTT` (màu gốc − dung sai TỪNG kênh); chế độ **Lấy màu**: chạm điểm ảnh → thêm `màu-dung_sai_mặc_định`; dòng `#…` tạm tắt; Hoàn tác | điểm khớp khi \|kênh − gốc\| ≤ dung sai ở cả 3 kênh; điểm trong suốt không khớp (như gốc) |
| Vùng | kéo trên ảnh (chuột/chạm) hoặc nhập x, y, rộng, cao (số nguyên) | chế độ **Cuộn** để vuốt xem ảnh trên điện thoại; huỷ kéo (ngón thứ hai / `pointercancel` / đổi ảnh) → vùng về như trước khi kéo |
| Thu phóng (FA17d) | ô Thu phóng (vừa khung, 1–16×) · **bánh xe** trên ảnh ×1,1 / ×0,9 quanh con trỏ (như gốc; giữ Shift = cuộn thường) · **véo hai ngón** (mọi chế độ trừ Cuộn — ở Cuộn trình duyệt tự xử lý) | giới hạn 0,1–20× như gốc; mức tuỳ ý hiện ở ô Thu phóng dạng "%"; điểm ảnh dưới con trỏ / giữa hai ngón đứng yên |
| Vùng tìm (FA17c/d) | chế độ **Khoanh vùng tìm**: kéo khung xanh nét đứt (độc lập với vùng chọn) hoặc nhập x, y, rộng, cao + "Đặt vùng tìm"; "Vùng tìm = cả ảnh" / "Bỏ vùng tìm"; ảnh mới → bỏ | dùng cho `$metaRect.*` của mã mẫu (vùng ĐỂ TÌM trên màn hình, khác vùng cắt mẫu) — tương đương vùng thứ hai của bản gốc (gốc: giữ Shift/⌘ khi kéo; XtouchPR: chế độ riêng — dùng được trên điện thoại) |
| Kính lúp (FA17c) | ô "Kính lúp": 11×11 điểm quanh con trỏ, mỗi điểm 9×9, ô giữa viền đỏ; ngoài ảnh = xám | vẽ khi di chuột/chạm; tắt thì không vẽ |
| Cắt sát / Tách | nền **Tự nhận** (≥ 85 % điểm viền khớp màu → nền trắng, XtouchPR tự định) / đen (chữ = điểm khớp) / trắng (chữ = điểm không khớp); tách khi gặp ≥ N cột trống liên tiếp, mỗi ký tự cắt sát hàng | mẫu tách mang chữ `?`; hình đã có trong danh sách (cùng `cao.rộng:BITS`, bất kể chữ) không thêm nữa; mẫu > 512 bị bỏ; theo trần danh sách |
| Mẫu | lưới xem trước (chạm đảo điểm), chữ, trái, phải → dòng `BITS$chữ$trái.phải.điểm$cao.rộng` | BITS = điểm KHỚP màu (1), theo cột, như gốc; chữ ≤ 1024 byte UTF-8, không xuống dòng; trái/phải số nguyên ≤ 9 chữ số; vùng > 512 không vẽ xem trước (R26-05) |
| Danh sách | thêm / cập nhật mục đang chọn, xoá, xoá hết; lưu `localStorage` | **luật danh tính chung (R26-03/04)**: chỉ bản ghi GIỐNG HỆT (dòng chuẩn hoá trùng) mới là trùng → thêm/sửa bị từ chối, nhập thì bỏ; cùng hình khác chữ/trái/phải là HAI mục (như `md_dict_load` giữ cả hai) + cảnh báo "nhận dạng có thể trả một trong hai". Trần như lõi C: 65536 mẫu và 64 Mi điểm giải mã (Σ rộng×cao) — danh sách luôn nạp được bằng `matrix_dict` (R26-02). Khôi phục giữ mọi mục hợp lệ, chỉ bỏ mục hỏng/vượt trần + báo. Ghi `localStorage` thất bại → cảnh báo bền + dấu "cũ" (`moc_md_stale`), mở lại trang báo bản khôi phục có thể cũ (R26-09) |
| Ảnh bit PNG (FA17c) | tên tệp (bỏ đuôi `.png`; trống → `matrix_<thời gian>`); **Tải PNG**; **Lưu PNG vào máy** → `res/<tên>.png` (cùng luồng tạo-mới/412/hỏi ghi đè như Lưu danh sách); ô mẫu mã PNG với biến `$imgFileBaseName` (lưu `localStorage` `moc_md_png_tpl`) | ảnh = mẫu đang soạn, điểm chữ ĐEN, nền TRẮNG, đúng rộng×cao (≤ 512); tên không chứa `/` `\` `"` ký tự điều khiển hay nửa cặp thay thế lẻ, ≤ 100 ký tự (R28-05/06); ô tên trống → xem trước dùng chỗ giữ, tên `matrix_<thời gian>` chỉ sinh khi tải/lưu; đổi tên trong lúc mã hoá/tải lên → thông báo nêu tệp ĐÃ lưu (R28-08). Gốc lưu qua File System Access/thư mục máy tính; XtouchPR: tải về + lưu thẳng vào `res/` trên máy |
| Mã mẫu (FA17c) | 6 ô mẫu (tên ≤ 40 ký tự, mã ≤ 65536 ký tự, lưu `localStorage` `moc_md_tpl`; ô hỏng → mặc định + báo); Sinh mã / Sao chép / Về mặc định (hỏi) | **biến giữ ĐÚNG tên bản gốc** để mẫu tự chép từ bản gốc vẫn chạy: `$shiftRect.left/top/right/bottom` (vùng chọn), `$metaRect.*` (vùng tìm), `$colorRange`, `$matrixList` (các dòng nối `\n`), `$matrix` (dòng đang soạn), `$word` (chữ đã trim); vùng chưa đặt = 0,0,0,0; phải = x + rộng, dưới = y + cao (đối chiếu tĩnh `buildMdTemplateVars` gốc). Khác gốc có chủ đích: thay **MỘT lượt** (giá trị chứa `$word`… không bị thay tiếp; gốc thay tuần tự), `$colorRange` = các dải HỢP LỆ nối dấu phẩy (gốc: nguyên văn ô — xuống dòng làm vỡ chuỗi Lua). **Mở rộng XtouchPR (R28-02)**: `$lua:word`, `$lua:matrix`, `$lua:colorRange` = chuỗi Lua `"…"` đã thoát ký tự; `$lua:matrixList` = chuỗi dài `[=…=[` tự chọn số `=` (nội dung có `]]`/`]==]` vẫn đúng) — 6 mẫu mặc định TỰ VIẾT (Ocr / FindStr / FindMatrix / LoadDict / toạ độ vùng chọn / tự soạn) dùng dạng này nên luôn đúng cú pháp (kiểm bằng Lua 5.4 thật: `tests/mdtpl.c`). Đầu ra ≤ 128 Mi ký tự, tính TRƯỚC khi dựng, danh sách chỉ dựng khi mẫu dùng (R28-01); **Sao chép luôn sinh lại** từ trạng thái hiện tại (R28-03); biến có trong mẫu mà rỗng (dải màu, chữ, dòng mẫu, danh sách) → cảnh báo "thiếu … — mã sẽ lỗi khi chạy" (R28-04); một bộ kiểm cho nạp/sửa mẫu (tên không chỉ khoảng trắng; ô có mặt mà sai, gốc JSON sai kiểu → báo hỏng — R28-09); bản nháp mã quá dài không bị thay âm thầm (đổi tên chỉ sửa nhãn, đổi ô hỏi trước — R28-11); mẫu PNG không lưu được → báo (R28-10) |
| Nhập / Xuất | dán hoặc chọn tệp `.txt` (≤ 64 MiB, kiểm cỡ tệp TRƯỚC khi đọc); một dòng sai → KHÔNG nhập gì, báo số dòng; trần số dòng (65536, kể cả dòng trùng — như `md_dict_load`) và điểm giải mã kiểm TRƯỚC khi giải mã; tra trùng bằng `Map` (R26-06); chọn tệp khác / nhập ô dán / xoá hết → huỷ lần đọc tệp đang chờ (R26-08; danh sách RỖNG cũng huỷ — R27-02); văn bản dán tính trần bằng BYTE UTF-8 như tệp (R27-01); tải `matrix_dict_<thời gian>.txt`; sao chép; Lưu vào máy (mặc định `res/dict.txt` = `XXT_RES_PATH`) | bộ đọc dòng trùng luật + lý do lỗi với `md_dict_add_line` (đuôi `@` đo theo byte UTF-8 — R26-07). **Lưu (R26-01)**: `PUT` kèm `If-None-Match: *` → máy chủ chỉ tạo mới, đích có → 412 → hỏi "Ghi đè…?" → đồng ý mới `PUT` lại không kèm tiêu đề; thư mục/symlink → báo rõ; không còn liệt kê thư mục (trước: thư mục > 5000 mục hoặc lỗi liệt kê → ghi đè không hỏi) |

Thiếu so với gốc (đã đọc tĩnh `matrix_dict.js`): menu chuột phải DẠNG MENU (gốc: dòng danh sách → Xoá; dải màu → Sửa/Xoá; vùng
chọn → Sửa — XtouchPR có cùng chức năng bằng nút Xoá từng dòng, ô dải màu sửa trực tiếp, ô toạ độ cho CẢ hai vùng), kéo thả sắp
xếp dải màu, chọn thư mục máy tính để lưu PNG (File System Access — XtouchPR thay bằng tải về / lưu vào `res/` trên máy), hướng
chụp màn hình từ xa. ĐÃ BỔ SUNG: FA17c mã mẫu 6 ô với biến như gốc, vùng tìm (vùng thứ hai), ảnh bit PNG + `$imgFileBaseName`,
kính lúp; FA17d phóng bánh xe/véo, ô toạ độ vùng tìm; R29 thao tác con trỏ có chủ (kéo một con trỏ / véo đúng hai ngón,
dọn thao tác treo), nút −/+ thu phóng, mẫu mã lưu thưa + đổi mã mặc định bản cũ.

Kiểm thử: `tests/webpage/mdharness.js` (JS thật dưới gjs, DOM/canvas/fetch/localStorage giả) + `tests/mdcross.c` (fixture do JS
sinh → lõi C: dòng nhận/từ chối, chuẩn hoá, lý do lỗi, tìm lại mẫu dựng từ ảnh) + WebKitGTK thật (ngoài regression) — kiểm âm 47/47
(FA17b) + đột biến R26 / R27 (6/6) / FA17c (33/33) / FA17d (19/20, 1 tương đương) / R28 (29/29) / R29 (41/42, 1 tương đương); mã mẫu sinh ra
dịch bằng Lua 5.4 thật (`tests/mdtpl.c`: biểu thức `$lua:*` trả đúng byte, 6 mẫu mặc định với chữ chứa `]]`/`]==]`/`"`/`\` dịch được,
đối chứng cách cũ `[==[` cố định → lỗi). Mục danh sách KHÔNG giữ lưới (chỉ giải mã khi chọn mục để sửa); `normBits` tính
BITS chuẩn hoá thẳng từ hex/đuôi (kiểm = `bits(lưới)` trên 400 dòng ngẫu nhiên).
