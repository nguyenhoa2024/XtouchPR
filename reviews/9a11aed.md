# Review — module http.download (127c05e → 9a11aed → d3e9594)

`http.download(url, path)` — GET rồi ghi thân ra tệp ATOMIC (write_file_atomic: temp+rename).

## Vòng 1 — 127c05e (feat): Codex 1×P2 + 1×P3
- [P2] luaL_checkstring cắt cụt path tại NUL ('a\0.bin' ghi nhầm 'a') → luaL_checklstring + argerror khi url/path có NUL.
- [P3] Test dùng tên /tmp cố định → đụng độ/false fail → tên duy nhất theo sys.time()+sys.rnd.
→ Vá 9a11aed.

## Vòng 2 — 9a11aed (fix): Codex 1×P3
- [P3] RNG engine seed theo giây → 2 process cùng giây sinh path trùng. → Chuyển test download sang moc_auto_run riêng với thư mục mkdtemp trong harness C (process-unique), dọn bằng rmdir.
→ Vá d3e9594.

## Vòng 3 — d3e9594: Codex **0 finding**
"correctly isolates concurrent download tests using mkdtemp, preserves assertions, cleans up temp files. Automation regression + strict compilation passed."

**Kết luận:** http.download hội tụ sau 2 vòng vá. Ghi tệp atomic + từ chối NUL test đầy đủ Linux; tải mạng thật **chờ thiết bị**.
