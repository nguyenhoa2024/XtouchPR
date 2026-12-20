# Review — Web Control (bbb28c5 → cdc1848)

App-level: máy chủ điều khiển web LAN (Network.framework), xác thực PBKDF2 + phân quyền admin/viewer.

## Vòng 1 — bbb28c5: 1×P1 + 2×P2
- P1: stop() không huỷ kết nối đã nhận -> receive/handleRun chạy tiếp sau khi rời foreground.
  → theo dõi + huỷ connections; epoch-guard handleRun/stop/status.
- P2a: callback listener cũ làm hỏng server restart nhanh. → epoch guard trong stateUpdateHandler.
- P2b: số phiên không cập nhật sau logout/hết hạn. → publishSessionCount + timer dọn 30s.
→ a425fa0

## Vòng 2 — a425fa0: 2×P2
- P2a: handleLogin đang xác thực thì stop() -> vẫn chèn phiên trên server đã dừng.
  → gen vào handleLogin, chèn dưới cùng lock có guard epoch.
- P2b: publishSessionCount áp số đã chụp, ghi đè reset=0 của stop(). → đọc lại count dưới lock + guard epoch.
→ cdc1848

## Vòng 3 — cdc1848: **0 finding** (hội tụ)
"Guards session creation against server generation changes and refreshes session count from current state.
No actionable regressions. Build/runtime not independently verified."

**GIỚI HẠN:** HTTP thường (chưa TLS — cần cert chủ dự án), chỉ LAN tin cậy; iOS treo socket ở nền.
Parse-only Linux — hành vi runtime (mạng, Keychain, NWListener) CHỜ kiểm thử thiết bị thật.
