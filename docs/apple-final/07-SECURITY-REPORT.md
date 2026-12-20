# 07 — SECURITY REPORT

> Chạy lại vòng cuối. Không báo PASS nếu chưa thực thi. Chi tiết: `docs/apple-submission/16-SECURITY-AUDIT.md`, `docs/LICENSE-SECURITY.md`.

## Native (C/Swift/ObjC++)
| Lớp | Kết quả / bằng chứng |
|---|---|
| Memory leak / UAF / double-free / overflow / UB | **ASan+UBSan ALL-CLEAN** (dataapi, apicover, stability, integchain, zipaes) |
| Buffer overflow | `AutoBridge.c` bounds-checked; stack buffers; `snprintf`; không `strcpy/strcat` nguy hiểm |
| Integer overflow | kiểm trước nhân (`clipImageSize`, `reader_enum` cap, `width<=Int.max/4/height`) |
| Race / deadlock | engine stop-check; Swift host-layer vá race timeout; không `DispatchQueue.sync` lồng nguy hiểm |
| Crash / longjmp | stability test (2000 vòng + error-recovery) sạch; dialog buffer longjmp-safe |
| Resource exhaustion | trần RAM ảnh (IMG budget), ZIP entry cap, clipboard 256 MiB, JSON depth-limit + checkstack |

## License Server
| Lớp | Kết quả |
|---|---|
| SQL injection | **Tham số hóa 100%** (pg `..`); không nối chuỗi SQL từ input |
| XSS | UI dựng DOM qua text/escaping; lỗi JSON dùng JSONEncoder (control-char an toàn) |
| CSRF | token bắt buộc cho mutation (test: thiếu token→403) |
| AuthN / AuthZ / RBAC | session cookie ký; client không vào admin API (403); chỉ thấy dữ liệu của mình |
| Data isolation | kiểm per-customer (client API lọc theo user) |
| Secret exposure | bí mật chỉ từ env; private key AES-256-GCM at-rest; không log secret |
| HTTPS downgrade | client iOS ép `https` cho license request + từ chối redirect (trừ simulator loopback) |
| License response verification | Ed25519 + canonical JSON; cross-check expires số vs expiresAt đã ký |
| Rate limit | login 20/15m, license 60/60s, api 240/60s (test: 71/80→429) |
| Crash-safety | asyncRouter + error middleware (lỗi route→500); pool `'error'` handler (DB restart không sập) |
| Privacy | chỉ key + device UUID (digest SHA-256), IP băm; không dữ liệu Lua/OCR/cá nhân |

## Giới hạn trung thực
- Chưa chạy audit phát hiện lỗ hổng độc lập toàn diện (pen-test) — phần này cần môi trường + rà soát chuyên trách khi go-live.
- Chưa test trên iPhone thật (sandbox iOS runtime).
