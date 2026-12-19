# Review — screen.get_color/width/height (b973916 → 1a73006)

## Vòng 1 — b973916: 1×P3
- P3: get_color ép (int) trước kiểm biên -> toạ độ 64-bit lớn wrap thành pixel hợp lệ.
  → giữ lua_Integer tới khi qua kiểm biên rồi mới narrow.
→ 1a73006

## Vòng 2 — 1a73006: **0 finding** (hội tụ)
"Correctly validates coordinates as lua_Integer before narrowing; preserves behavior for valid inputs.
All automation regression tests passed."

**Test:** auto.c (frame stub 8×6), get_color(3,2)=0x0A141E, width=8, height=6, color.explode khớp.
Hiệu lực trên máy thật cần ⛔ quyền chụp màn hình.
