# Kho tiến trình `proc_*`, `bit32`, `os.restart(đường dẫn)`

Nguồn đối chiếu: <https://xxtouch.app/docs/handbook/proc/> (đọc 2026-12-22). Mã: `iOS/AutoBridge.c`. Test: `tests/apicover.c`, `tests/procapi.c`, `tests/ctlflow.c`, `tests/xuiapi.c`.

Kho dùng chung cho mọi script và Web Control trong lúc ứng dụng còn chạy; không ghi đĩa. Giá trị luôn là chuỗi byte. Các hàm an toàn đa luồng.

| Hàm | Tham số | Trả về | Khi lỗi/thiếu |
|---|---|---|---|
| `proc_put(khoá, giá_trị)` | hai chuỗi | giá trị cũ, `""` nếu chưa có | quá giới hạn → ném lỗi |
| `proc_get(khoá)` | chuỗi | giá trị, `""` nếu chưa có | |
| `proc_take(khoá)` | chuỗi | giá trị rồi xoá khoá | `""`; không có trang tài liệu riêng — UNVERIFIED |
| `proc_queue_push(khoá, v)` = `proc_queue_push_back` | hai chuỗi | số phần tử sau khi thêm | `0` = không thêm được: chuỗi rỗng, giá trị quá 1 MiB, hoặc kho đã hết ngân sách. Khoá sai (rỗng, quá 256 byte, có NUL) → ném lỗi |
| `proc_queue_push…(khoá, v, trần)` | thêm số nguyên `trần` tuỳ chọn, từ 1 (trên 10 000 tính là 10 000) | như trên | hàng đợi đã đủ `trần` phần tử → bỏ phần tử ở đầu đối diện rồi thêm. Tham số này không có trong handbook, thấy trong mã web của bản gốc — UNVERIFIED |
| `proc_queue_push_front(khoá, v)` | hai chuỗi | như trên | |
| `proc_queue_pop(khoá)` = `proc_queue_pop_front` | chuỗi | phần tử đầu | `""` khi rỗng |
| `proc_queue_pop_back(khoá)` | chuỗi | phần tử cuối | `""` |
| `proc_queue_read(khoá)` | chuỗi | bảng mọi phần tử, giữ nguyên hàng đợi | `{}` |
| `proc_queue_clear(khoá)` | chuỗi | bảng mọi phần tử, rồi xoá hàng đợi | `{}`; script không đủ bộ nhớ để nhận bảng → ném lỗi và hàng đợi còn nguyên |
| `proc_queue_size(khoá)` | chuỗi | số phần tử | `0` |
| `proc_queue_count_value(khoá, v)` | hai chuỗi | số phần tử bằng `v` | `0` |
| `proc_queue_pop_value(khoá, v)` | hai chuỗi | số phần tử đã bỏ | `0` |
| `proc_dict_run(mã)` | mã Lua | chuỗi kết quả, `""` nếu mã trả `nil` | `nil, lỗi` |

Giới hạn: khoá 256 byte, giá trị 1 MiB, 4096 khoá, 10 000 phần tử mỗi hàng đợi (đầy thì bỏ phần tử ở đầu đối diện: thêm cuối thì mất phần tử đầu), tổng 64 MiB.

`proc_dict_run` chạy đoạn mã như một giao dịch: không script hay yêu cầu web nào chen vào giữa. Đoạn mã chỉ có thư viện thuần của Lua, `json`, `bit32`,
`os.time/clock`, `sys.mtime`, `utils.gen_uuid` và các hàm `proc_*`; tối đa 20 triệu lệnh máy ảo (tài liệu gốc nêu 1 triệu dòng); không gọi lồng nhau.

```lua
-- nhận việc từ máy tính gửi vào hàng đợi
while true do
  local viec = proc_queue_pop("viec")
  if viec == "" then break end
  sys.log("làm: " .. viec)
end
-- tăng một bộ đếm mà không lo script khác ghi chen
local n = proc_dict_run([[
  local v = (tonumber(proc_get("dem")) or 0) + 1
  proc_put("dem", tostring(v))
  return v
]])
```

**Đổi so với bản XtouchPR trước:** `proc_queue_push` trả `0` thay vì ném lỗi khi không thêm được; `proc_queue_clear` trả bảng thay vì không trả gì.

## Qua mạng (Web Control)

`POST /proc_get`, `/proc_put`, `/proc_queue_push`, `/proc_queue_pop`, `/proc_queue_clear` nhận thân JSON `{"key": …, "value": …}`, trả `{code, message, data}`.
Các route của bản gốc cũng chạy được, dùng `"key_encoding"`/`"value_encoding": "base64"` khi cần gửi byte bất kỳ:

| Route (POST) | Thân | Trả về khi thành công |
|---|---|---|
| `/api/proc-value/get`, `/put` | `key`, `value` | `{code, message, key, value}`; `put` thêm `old_value` |
| `/api/proc-queue/push-back` (= `push`), `/push-front` | `key`, `value`, `max_size` | `{…, size}` |
| `/api/proc-queue/pop-back` (= `pop`), `/pop-front` | `key` | `{…, value}` |
| `/api/proc-queue/read`, `/clear` | `key` | `{…, values}` |
| `/api/proc-queue/count-value`, `/pop-value` | `key`, `value` | `{…, size}` |
| `/api/proc-dict/run` | mã Lua | `{code: 0, ok: true, result, result_encoding: "base64"}` hoặc `{code: 1, ok: false, error}` |

Sai tham số → `400 {code, message}`: thiếu `key`/`value`, base64 sai chữ hoặc sai đệm, `max_size` không phải số nguyên ≥ 1. `push` không thêm được vẫn trả 200 với `size: 0`.
Chỉ `get` và `read` dùng được với vai trò viewer.

Giá trị có byte không phải UTF-8 mà yêu cầu không ghi `value_encoding`: phản hồi chuyển mọi giá trị sang base64 và ghi `"value_encoding": "base64"` (bản gốc xử lý trường hợp
này thế nào: UNVERIFIED). `put`, `pop-*`, `clear` dựng xong phản hồi rồi mới đổi kho, trong cùng một lần giữ khoá: phản hồi quá lớn (JSON vượt ngân sách 160 MiB của một lời gọi)
→ `400` và không mất gì; khi đó lấy từng phần bằng `pop-front`. Mỗi lời gọi chạy tối đa 5 giây.

`POST /spawn` với tiêu đề `spawn_args` (JSON một dòng) đặt khoá `spawn_args` ngay trước khi script chạy (không đặt được → không chạy, mã 1): script đọc bằng `proc_get("spawn_args")` hoặc `utils.launch_args()`.

## `bit32`

Thư viện chuẩn của Lua 5.2 (bản gốc chạy Lua 5.3 vẫn có): `band`, `bor`, `bxor`, `btest`, `bnot`, `lshift`, `rshift`, `arshift`, `lrotate`, `rrotate`, `extract`, `replace`.
Kết quả là số nguyên không dấu 32 bit. Tham số không phải số hoặc trường ngoài 32 bit → ném lỗi.

```lua
local r, g, b = bit32.extract(mau, 16, 8), bit32.extract(mau, 8, 8), bit32.band(mau, 0xff)
```

## `os.restart([đường_dẫn])`

Không tham số: kết thúc và chạy lại chính script. Có đường dẫn tới tệp `.lua` hoặc gói `.xpp`: kết thúc rồi chạy mục đó. Không chạy được → `false, lỗi` và script chạy tiếp.
Dạng có tham số không có trang tài liệu; dựng theo cách máy chủ web của bản gốc gọi nó — UNVERIFIED.

```lua
local ok, err = os.restart(XXT_SCRIPTS_PATH .. "/GoiCuaToi.xpp")
if not ok then sys.alert(err) end
```
