import Foundation

// Trang "Dựng từ điển chữ" phục vụ tại /matrix_dict (tương đương trang matrix_dict.html của bản gốc — TỰ VIẾT, chỉ
// theo ĐỊNH DẠNG DÒNG đã suy từ client gốc: BITS theo cột, hex bit cao trước, "BITS$chữ$trái.phải.điểm$cao.rộng").
// Tĩnh, tự chứa, không tải tài nguyên ngoài. Xử lý ảnh chạy hoàn toàn trong trình duyệt; chỉ "Lưu vào máy" gọi
// PUT /api/file (admin, token của trang Web Control trong cùng thẻ). Lõi thuần ở window.MocMD (kiểm bằng
// tests/webpage/mdharness.js + tests/mdcross.c đối chiếu với iOS/MatrixDict.c).
enum WebMatrixDictPage {
    static let html = #"""
<!DOCTYPE html>
<html lang="vi">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>XtouchPR • Dựng từ điển chữ</title>
<style>
  body { font-family: -apple-system, system-ui, sans-serif; margin: 0 auto; padding: 16px; max-width: 980px; }
  h1 { font-size: 1.3rem; } h2 { font-size: 1.05rem; margin: 0 0 8px; }
  section { border: 1px solid rgba(128,128,128,.3); border-radius: 12px; padding: 12px 16px; margin: 12px 0; }
  input, textarea, button, select { font: inherit; }
  input[type=text], input[type=number], input[type=url], textarea, select { box-sizing: border-box; padding: 6px 8px;
    border-radius: 8px; border: 1px solid rgba(128,128,128,.4); background: transparent; color: inherit; }
  textarea { width: 100%; min-height: 96px; font-family: ui-monospace, monospace; font-size: max(16px, 1rem); }
  button { padding: 6px 12px; border-radius: 8px; border: 0; background: var(--tint); color: #fff; cursor: pointer; }
  button.secondary { background: rgba(128,128,128,.25); color: inherit; }
  button:disabled { opacity: .5; cursor: not-allowed; }
  .row { display: flex; gap: 8px; align-items: center; flex-wrap: wrap; margin: 6px 0; }
  .muted { opacity: .7; font-size: .9rem; }
  .err { color: #ff453a; } .ok { color: #30d158; } .warn { color: #ff9f0a; }
  .hidden { display: none; }
  .mono { font-family: ui-monospace, monospace; }
  #view { position: relative; overflow: auto; max-height: 60vh; border: 1px solid rgba(128,128,128,.4); border-radius: 8px; }
  #cv { display: block; image-rendering: pixelated; touch-action: none; cursor: crosshair; }
  #sel { position: absolute; box-sizing: border-box; border: 1px solid #ff453a; box-shadow: 0 0 0 1px rgba(255,255,255,.7); pointer-events: none; }
  #metaSel { position: absolute; box-sizing: border-box; border: 1px dashed var(--tint); box-shadow: 0 0 0 1px rgba(255,255,255,.7); pointer-events: none; }
  #loupe { display: block; image-rendering: pixelated; border: 1px solid rgba(128,128,128,.5); border-radius: 6px; margin: 6px 0; }
  textarea.code { min-height: 9em; }
  #bitCv { display: block; image-rendering: pixelated; max-width: 100%; cursor: pointer; margin: 6px 0; }
  table { border-collapse: collapse; width: 100%; }
  td, th { padding: 4px 6px; border-bottom: 1px solid rgba(128,128,128,.25); text-align: left; }
  tbody tr { cursor: pointer; } tr.on { background: rgba(0,150,150,.18); }
  #line { width: 100%; }
  /* Danh sách dải màu: mỗi dòng của ô văn bản là một hàng — kéo ⠿ để sắp xếp, chuột phải / chạm giữ để mở menu. */
  #rangeList { list-style: none; margin: 6px 0; padding: 0; border-radius: 9px; }
  #rangeList li { display: flex; align-items: center; gap: 8px; padding: 2px 6px; border-bottom: 1px solid rgba(128,128,128,.2); }
  #rangeList li.off { opacity: .5; } #rangeList li.bad .mono { color: #ff453a; }
  #rangeList .sw { width: 22px; height: 22px; border-radius: 6px; border: 1px solid rgba(128,128,128,.6); flex: none; }
  #rangeList .mono { flex: 1; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  #list td:first-child { width: 2.2em; }
/*THEME*/
</style>
<!--UI-->
</head>
<body>
<!--NAV-->
<h1>Dựng từ điển chữ (matrix_dict)</h1>
<p class="muted">Tạo dòng từ điển cho <span class="mono">require("dm")</span> /
<span class="mono">matrix_dict</span> từ ảnh: chọn màu chữ, khoanh vùng, đặt chữ, xuất tệp. Ảnh chỉ xử lý trong trình duyệt.</p>

<section id="srcBox">
  <h2>1. Ảnh</h2>
  <div class="row">
    <input type="file" id="file" accept="image/*" aria-label="Ảnh">
    <button class="secondary" id="rotL">Xoay trái</button>
    <button class="secondary" id="rotR">Xoay phải</button>
    <button class="secondary" id="flipH">Lật ngang</button>
    <button class="secondary" id="flipV">Lật dọc</button>
  </div>
  <div class="row">
    <input type="url" id="url" placeholder="http://IP:cổng/snapshot?ext=png" style="flex:1">
    <button class="secondary" id="urlBtn">Tải ảnh từ địa chỉ</button>
  </div>
  <p class="muted">Dán ảnh từ bộ nhớ tạm cũng được. Địa chỉ có sẵn là màn hình của máy này; ảnh từ máy khác: máy đó phải
  cho phép CORS.</p>
  <p id="imgMsg" class="muted">Chưa có ảnh.</p>
</section>

<section id="viewBox">
  <h2>2. Màu chữ và vùng chọn</h2>
  <div class="row">
    <label>Kéo trên ảnh để <select id="mode"><option value="sel" selected>Chọn vùng</option><option value="meta">Khoanh vùng tìm</option><option value="pick">Lấy màu</option><option value="pan">Cuộn</option></select></label>
    <label>Thu phóng <select id="zoom"><option value="fit" selected>Vừa khung</option><option value="1">1×</option><option value="2">2×</option><option value="4">4×</option><option value="8">8×</option><option value="16">16×</option><option value="c" id="zoomC" disabled>—</option></select></label>
    <button class="secondary" id="zoomOut" title="Thu nhỏ (×0,9)" aria-label="Thu nhỏ">−</button><button class="secondary" id="zoomIn" title="Phóng to (×1,1)" aria-label="Phóng to">+</button>
    <label><input type="checkbox" id="bin"> Xem nhị phân</label>
    <label><input type="checkbox" id="loupeOn"> Kính lúp</label>
  </div>
  <div id="view"><canvas id="cv" width="1" height="1"></canvas><div id="sel" class="hidden"></div><div id="metaSel" class="hidden"></div></div>
  <canvas id="loupe" width="99" height="99" class="hidden"></canvas>
  <p id="pix" class="muted mono">—</p>
  <div class="row">
    <span id="metaInfo" class="muted">Vùng tìm: chưa đặt (mã mẫu dùng 0, 0, 0, 0 = toàn màn hình)</span>
    <label>x <input type="number" id="mx" min="0" style="width:5em"></label>
    <label>y <input type="number" id="my" min="0" style="width:5em"></label>
    <label>rộng <input type="number" id="mw" min="1" style="width:5em"></label>
    <label>cao <input type="number" id="mh" min="1" style="width:5em"></label>
    <button class="secondary" id="metaApply">Đặt vùng tìm</button>
    <button class="secondary" id="metaAll">Vùng tìm = cả ảnh</button>
    <button class="secondary" id="metaClear">Bỏ vùng tìm</button>
    <button class="secondary" id="metaMenu" aria-haspopup="menu" aria-label="Thao tác vùng tìm">⋯</button>
  </div>
  <div class="row">
    <label>Dung sai mặc định <input type="text" id="tol" value="101010" maxlength="6" size="7" class="mono"></label>
    <button class="secondary" id="undo" disabled>Hoàn tác màu</button>
  </div>
  <textarea id="ranges" class="mono" placeholder="Mỗi dòng một dải màu RRGGBB-TTTTTT (màu gốc - dung sai từng kênh). Dòng bắt đầu bằng # là tạm tắt."></textarea>
  <ul id="rangeList" aria-label="Dải màu"></ul>
  <p id="rangeMsg" class="muted"></p>
  <div class="row">
    <label>x <input type="number" id="sx" min="0" style="width:6em"></label>
    <label>y <input type="number" id="sy" min="0" style="width:6em"></label>
    <label>rộng <input type="number" id="sw" min="1" style="width:6em"></label>
    <label>cao <input type="number" id="sh" min="1" style="width:6em"></label>
    <button class="secondary" id="selApply">Đặt vùng</button>
    <button class="secondary" id="selMenu" aria-haspopup="menu" aria-label="Thao tác vùng chọn">⋯</button>
  </div>
  <div class="row">
    <label>Nền <select id="bg"><option value="auto">Tự nhận</option><option value="black">Đen (chữ = điểm khớp màu)</option><option value="white">Trắng (chữ = điểm không khớp)</option></select></label>
    <button class="secondary" id="fit">Cắt sát vùng chọn</button>
    <label>Khe ≥ <input type="number" id="gap" min="1" value="1" style="width:4em"> cột trống</label>
    <button class="secondary" id="split">Tách ký tự vào danh sách</button>
  </div>
  <p id="selMsg" class="muted"></p>
</section>

<section id="glyphBox">
  <h2>3. Mẫu chữ</h2>
  <p class="muted">Chạm một ô để đảo điểm. <span id="dims"></span></p>
  <canvas id="bitCv" width="1" height="1"></canvas>
  <div class="row">
    <label>Chữ <input type="text" id="word" value="?" style="width:10em"></label>
    <label>trái <input type="number" id="left" value="0" style="width:5em"></label>
    <label>phải <input type="number" id="right" value="0" style="width:5em"></label>
    <button id="add">Thêm vào danh sách</button>
    <button class="secondary" id="newItem">Mẫu mới</button>
    <button class="secondary" id="copyLine">Sao chép dòng</button>
  </div>
  <input type="text" id="line" class="mono" aria-label="Dòng" readonly>
  <p id="glyphMsg" class="muted"></p>
  <div class="row">
    <label>Ảnh bit PNG <input type="text" id="pngName" class="mono" style="width:14em" placeholder="tên tệp (không .png)"></label>
    <button class="secondary" id="pngDl">Tải PNG</button>
    <button class="secondary" id="pngSave">Lưu PNG vào máy (res/)</button>
  </div>
  <textarea id="pngTpl" class="mono" aria-label="Mẫu" spellcheck="false"></textarea>
  <input type="text" id="pngCode" class="mono" aria-label="Kết quả" readonly>
  <p id="pngMsg" class="muted"></p>
</section>

<section id="listBox">
  <h2>4. Danh sách (<span id="count">0</span>)</h2>
  <p class="muted">Kéo ⠿ để sắp xếp. Chuột phải (hoặc chạm giữ) một mục để mở menu.</p>
  <table><thead><tr><th><span aria-hidden="true">⠿</span></th><th>#</th><th>Chữ</th><th>Cỡ</th><th></th></tr></thead><tbody id="list"></tbody></table>
  <div class="row">
    <button class="secondary" id="clear">Xoá hết</button>
    <button class="secondary" id="dl">Tải tệp .txt</button>
    <button class="secondary" id="copyAll">Sao chép tất cả</button>
  </div>
  <div class="row">
    <label>Lưu vào máy (trong thư mục XtouchPR) <input type="text" id="savePath" value="res/dict.txt" class="mono" style="width:16em"></label>
    <button id="save">Lưu</button>
  </div>
  <p id="listMsg" class="muted"></p>
  <p id="persistMsg" class="muted"></p>
  <h2>Nhập từ điển</h2>
  <textarea id="imp" class="mono" placeholder="Dán các dòng BITS$chữ$trái.phải.điểm$cao[.rộng] hoặc BITS$chữ$điểm$cao$rộng"></textarea>
  <div class="row"><button class="secondary" id="impBtn">Nhập</button><input type="file" id="impFile" aria-label="Tệp" accept=".txt,text/plain"></div>
  <p id="impMsg" class="muted"></p>
</section>

<section id="tplBox">
  <h2>5. Mã mẫu (sinh mã Lua)</h2>
  <p class="muted mono">$word $matrix $matrixList $colorRange · $shiftRect.left/top/right/bottom (vùng chọn) ·
  $metaRect.left/top/right/bottom (vùng tìm; chưa đặt = 0)</p>
  <div class="row">
    <select id="tplSel"></select>
    <label>Tên <input type="text" id="tplName" maxlength="40" style="width:12em"></label>
    <button class="secondary" id="tplReset">Về mẫu mặc định</button>
  </div>
  <textarea id="tplCode" class="mono code" aria-label="Mẫu" spellcheck="false"></textarea>
  <div class="row"><button id="tplGen">Sinh mã</button><button class="secondary" id="tplCopy">Sao chép mã</button></div>
  <textarea id="tplOut" class="mono code" aria-label="Kết quả" readonly></textarea>
  <p id="tplMsg" class="muted"></p>
</section>

<script>
(window.MocStart || function (f) { f(); })(function () {
  "use strict";
  // Trần khớp iOS/MatrixDict.h: cạnh mẫu 512, chữ 1024 byte, dòng 64 KiB + 2048 (đủ cho dòng chuẩn hoá lớn nhất:
  // 65536 hex + chữ 1024 byte + số), 65536 mẫu, 64 Mi điểm giải mã (tổng rộng×cao) mỗi từ điển (R26-02: danh sách
  // của trang luôn nạp được bằng matrix_dict). Ảnh tối đa 16 triệu điểm; nội dung nhập tối đa 64 MiB.
  var MAXS = 512, MAXW = 1024, MAXLINE = 67584, MAXG = 65536, MAXCELLS = 67108864, MAXIMPORT = 67108864,
      MAXPX = 16777216, HX = "0123456789ABCDEF";
  function $(id) { return document.getElementById(id); }
  function setMsg(id, text, cls) { var e = $(id); e.textContent = text; e.className = cls || "muted"; }
  // Số byte UTF-8 (như TextEncoder: cặp thay thế = 4, nửa cặp lẻ -> U+FFFD = 3) — đếm, KHÔNG cấp bộ đệm (R27-01:
  // dùng cho cả văn bản dán tới 64 Mi ký tự).
  function utf8len(s) {
    var n = 0, i, c, d, L = s.length;
    for (i = 0; i < L; i++) {
      c = s.charCodeAt(i);
      if (c < 0x80) { n += 1; }
      else if (c < 0x800) { n += 2; }
      else if (c >= 0xD800 && c <= 0xDBFF && i + 1 < L && (d = s.charCodeAt(i + 1)) >= 0xDC00 && d <= 0xDFFF) { n += 4; i++; }
      else { n += 3; }
    }
    return n;
  }

  // ================= Lõi thuần (không DOM) =================
  // Dải màu "RRGGBB-TTTTTT": điểm khớp khi |kênh - gốc| <= dung sai của kênh đó (cả 3 kênh); điểm trong suốt không khớp.
  function parseRange(t) {
    var m = /^([0-9A-Fa-f]{6})-([0-9A-Fa-f]{6})$/.exec(t);
    if (!m) { return null; }
    function rgb(h) { return [parseInt(h.substr(0, 2), 16), parseInt(h.substr(2, 2), 16), parseInt(h.substr(4, 2), 16)]; }
    return { base: rgb(m[1]), tol: rgb(m[2]), text: m[1].toUpperCase() + "-" + m[2].toUpperCase() };
  }
  function parseRanges(text) {
    var on = [], bad = [];
    String(text).split(/\r?\n|,/).forEach(function (raw) {
      var t = raw.trim();
      if (!t || t.charAt(0) === "#") { return; }
      var r = parseRange(t);
      if (r) { on.push(r); } else { bad.push(t); }
    });
    return { ranges: on, bad: bad };
  }
  function mask(px, w, h, ranges) {
    var m = new Uint8Array(w * h), n = w * h, k, o, c;
    if (!ranges.length) { return m; }
    for (var i = 0; i < n; i++) {
      o = i * 4;
      if (px[o + 3] === 0) { continue; }
      for (k = 0; k < ranges.length; k++) {
        c = ranges[k];
        if (Math.abs(px[o] - c.base[0]) <= c.tol[0] && Math.abs(px[o + 1] - c.base[1]) <= c.tol[1]
            && Math.abs(px[o + 2] - c.base[2]) <= c.tol[2]) { m[i] = 1; break; }
      }
    }
    return m;
  }
  // Mảng hàng (Uint8Array) của vùng s = {x, y, w, h} trong mặt nạ rộng mw.
  function cut(m, mw, s) {
    var g = [];
    for (var r = 0; r < s.h; r++) { g.push(m.slice((s.y + r) * mw + s.x, (s.y + r) * mw + s.x + s.w)); }
    return g;
  }
  function bounds(g, content) {
    var r0 = -1, r1 = -1, c0 = Infinity, c1 = -1;
    for (var r = 0; r < g.length; r++) {
      for (var c = 0; c < g[r].length; c++) {
        if (g[r][c] === content) { if (r0 < 0) { r0 = r; } r1 = r; if (c < c0) { c0 = c; } if (c > c1) { c1 = c; } }
      }
    }
    return r0 < 0 ? null : { r0: r0, r1: r1, c0: c0, c1: c1 };
  }
  function sub(g, r0, r1, c0, c1) { var o = []; for (var r = r0; r <= r1; r++) { o.push(g[r].slice(c0, c1 + 1)); } return o; }
  // Cắt sát: bỏ hàng/cột viền không có điểm "nội dung" (content = 1 nền đen, 0 nền trắng).
  function trim(g, content) {
    var b = bounds(g, content);
    return b ? { grid: sub(g, b.r0, b.r1, b.c0, b.c1), r0: b.r0, c0: b.c0 } : null;
  }
  function colEmpty(g, c, content) { for (var r = 0; r < g.length; r++) { if (g[r][c] === content) { return false; } } return true; }
  // Tách ký tự: ranh giới = ít nhất `gap` cột trống liên tiếp; mỗi đoạn được cắt sát (c0 = cột trong g).
  function split(g, gap, content) {
    var cols = g.length ? g[0].length : 0, out = [], c = 0, s, e, k, run, t;
    gap = Math.max(1, gap | 0);
    while (c < cols) {
      while (c < cols && colEmpty(g, c, content)) { c++; }
      if (c >= cols) { break; }
      s = c; e = c; run = 0;
      for (k = c; k < cols; k++) {
        if (colEmpty(g, k, content)) { run++; if (run >= gap) { break; } } else { run = 0; e = k; }
      }
      // đoạn [s, e] mở đầu và kết thúc bằng cột có nội dung -> cắt sát chỉ bớt HÀNG (c0 = s)
      t = trim(sub(g, 0, g.length - 1, s, e), content);
      if (t) { out.push({ grid: t.grid, r0: t.r0, c0: s }); }
      c = e + 1;
    }
    return out;
  }
  // Tự nhận nền (XtouchPR tự định): >= 85 % điểm viền vùng là điểm khớp màu -> nền trắng (chữ = điểm 0).
  function edgeWhite(g) {
    var h = g.length, w = h ? g[0].length : 0, hit = 0, n = 0, c, r;
    if (w < 3 || h < 3) { return false; }
    for (c = 0; c < w; c++) { hit += g[0][c] + g[h - 1][c]; n += 2; }
    for (r = 1; r < h - 1; r++) { hit += g[r][0] + g[r][w - 1]; n += 2; }
    return hit / n >= 0.85;
  }
  function content(g, mode) { return mode === "white" ? 0 : mode === "black" ? 1 : (edgeWhite(g) ? 0 : 1); }
  // BITS: duyệt THEO CỘT (cột 0 trên->dưới, rồi cột 1…), 4 bit/ký tự hex, bit cao trước, bù 0 tới bội 4.
  function bits(g) {
    var h = g.length, w = h ? g[0].length : 0, s = "", v = 0, n = 0;
    for (var c = 0; c < w; c++) {
      for (var r = 0; r < h; r++) { v = (v << 1) | (g[r][c] ? 1 : 0); if (++n === 4) { s += HX.charAt(v); v = 0; n = 0; } }
    }
    if (n) { s += HX.charAt(v << (4 - n)); }
    return s;
  }
  function ones(g) { var n = 0; for (var r = 0; r < g.length; r++) { for (var c = 0; c < g[r].length; c++) { n += g[r][c] ? 1 : 0; } } return n; }
  function intOK(v) { return /^-?\d{1,9}$/.test(String(v)); }
  function makeLine(g, word, left, right) {
    var h = g ? g.length : 0, w = h ? g[0].length : 0;
    if (!h || !w) { return { err: "Chưa có mẫu" }; }
    if (w > MAXS || h > MAXS) { return { err: "Mẫu " + w + "×" + h + " vượt 512 điểm mỗi chiều" }; }
    if (!word) { return { err: "Thiếu chữ" }; }
    if (/[\r\n]/.test(word)) { return { err: "Chữ không được chứa xuống dòng" }; }
    if (utf8len(word) > MAXW) { return { err: "Chữ quá dài (> 1024 byte)" }; }
    if (!intOK(left) || !intOK(right)) { return { err: "trái/phải phải là số nguyên (tối đa 9 chữ số)" }; }
    return { line: bits(g) + "$" + word + "$" + Number(left) + "." + Number(right) + "." + ones(g) + "$" + h + "." + w };
  }
  // Đọc 1 dòng — CÙNG luật với md_dict_add_line (iOS/MatrixDict.c): dạng chuẩn / giản lược, đuôi "@", trần, lỗi.
  // parseHead chỉ kiểm + đọc số (KHÔNG giải mã lưới — R26-02: nhập/khôi phục không cấp rộng×cao ô trước khi kiểm trần).
  function parseHead(ln) {
    var s = String(ln).replace(/^[ \t\r\n]+/, "").replace(/[ \t\r\n]+$/, "");
    if (!s) { return { err: "dòng rỗng" }; }
    if (utf8len(s) > MAXLINE) { return { err: "dòng quá dài" }; }
    var dol = [], i;
    for (i = 0; i < s.length; i++) { if (s.charCodeAt(i) === 36) { if (dol.length >= MAXW + 8) { return { err: "quá nhiều dấu $" }; } dol.push(i); } }
    var nd = dol.length;
    if (nd < 3) { return { err: "cần dạng BITS$chữ$trái.phải.điểm$cao[.rộng]" }; }
    var last = s.slice(dol[nd - 1] + 1), sec = s.slice(dol[nd - 2] + 1, dol[nd - 1]), thr = s.slice(dol[nd - 3] + 1, dol[nd - 2]);
    var D = /^\d{1,9}$/, DM = /^-?\d{1,9}$/;
    var simple = nd >= 4 && D.test(last) && D.test(sec) && D.test(thr);
    var left = 0, right = 0, pts, h, w = 0, wgiven = false, wend, p, q;
    if (simple) {
      w = Number(last); h = Number(sec); pts = Number(thr); wgiven = true; wend = dol[nd - 3];
    } else {
      p = sec.split(".");
      if (p.length !== 3 || !DM.test(p[0]) || !DM.test(p[1]) || !D.test(p[2])) { return { err: "phần trái.phải.điểm sai" }; }
      left = Number(p[0]); right = Number(p[1]); pts = Number(p[2]);
      q = last.split(".");
      if (q.length > 2 || !D.test(q[0]) || (q.length === 2 && !D.test(q[1]))) { return { err: "phần cao[.rộng] sai" }; }
      h = Number(q[0]);
      if (q.length === 2) { w = Number(q[1]); wgiven = true; }
      wend = dol[nd - 2];
    }
    if (h < 1 || h > MAXS) { return { err: "chiều cao ngoài 1..512" }; }
    var ws = dol[0] + 1;
    if (wend <= ws) { return { err: "thiếu chữ" }; }
    var word = s.slice(ws, wend);
    if (utf8len(word) > MAXW) { return { err: "chữ quá dài" }; }
    var b = s.slice(0, dol[0]), at = b.indexOf("@"), hex = at < 0 ? b : b.slice(0, at), tail = at < 0 ? "" : b.slice(at + 1);
    if (at >= 0 && (tail.length === 0 || utf8len(tail) > 3)) { return { err: "đuôi @ phải 1..3 bit" }; }   // byte như C (R26-07)
    if (!/^[0-9A-Fa-f]*$/.test(hex)) { return { err: "BITS không phải hex" }; }
    if (!/^[01]*$/.test(tail)) { return { err: "đuôi @ chỉ gồm 0/1" }; }
    if (hex.length > MAXS * MAXS / 4 + 1) { return { err: "BITS quá dài" }; }
    var nb = hex.length * 4 + tail.length;
    if (!wgiven) { w = Math.floor(nb / h); }
    if (w < 1 || w > MAXS) { return { err: "chiều rộng ngoài 1..512" }; }
    return { word: word, left: left, right: right, points: pts, h: h, w: w, hex: hex, tail: tail, nb: nb };
  }
  function bitAt(p, k) {
    return k < p.hex.length * 4 ? (parseInt(p.hex.charAt(k >> 2), 16) >> (3 - (k & 3))) & 1 : (p.tail.charAt(k - p.hex.length * 4) === "1" ? 1 : 0);
  }
  // parse = parseHead + lưới (mảng hàng Uint8Array) — chỉ dùng khi cần sửa/xem MỘT mẫu.
  function parse(ln) {
    var p = parseHead(ln);
    if (p.err) { return p; }
    var g = [], r, k;
    for (r = 0; r < p.h; r++) { g.push(new Uint8Array(p.w)); }
    for (k = 0; k < p.w * p.h && k < p.nb; k++) { if (bitAt(p, k)) { g[k % p.h][Math.floor(k / p.h)] = 1; } }
    p.grid = g;
    return p;
  }
  // BITS chuẩn hoá (đúng rộng×cao bit, bù 0) tính THẲNG từ hex/đuôi — không cần lưới; = bits(parse(..).grid).
  function normBits(p) {
    var n = p.w * p.h, full = Math.min(p.hex.length, n >> 2), s = p.hex.slice(0, full).toUpperCase(), v = 0, c = 0, k = full * 4, z;
    while (k < n) {
      if (c === 0 && k >= p.nb && n - k >= 4) { z = (n - k) >> 2; s += "0".repeat(z); k += z * 4; continue; }
      v = (v << 1) | (k < p.nb ? bitAt(p, k) : 0); k++;
      if (++c === 4) { s += HX.charAt(v); v = 0; c = 0; }
    }
    if (c) { s += HX.charAt(v << (4 - c)); }
    return s;
  }
  // Dòng chuẩn hoá (giống md_dict_line): BITS đúng rộng×cao, giữ số điểm GHI trong dòng.
  function normLine(p) { return normBits(p) + "$" + p.word + "$" + p.left + "." + p.right + "." + p.points + "$" + p.h + "." + p.w; }
  // Xoay 90°: cw = theo chiều kim đồng hồ.
  function rotatePx(im, cw) {
    var w = im.w, h = im.h, o = new Uint8ClampedArray(w * h * 4), x, y, s, d;
    for (y = 0; y < h; y++) {
      for (x = 0; x < w; x++) {
        s = (y * w + x) * 4;
        d = ((cw ? x : w - 1 - x) * h + (cw ? h - 1 - y : y)) * 4;
        o[d] = im.px[s]; o[d + 1] = im.px[s + 1]; o[d + 2] = im.px[s + 2]; o[d + 3] = im.px[s + 3];
      }
    }
    return { w: h, h: w, px: o };
  }
  // The mirrored picture: `across` = left and right change places, else top and bottom.
  function flipPx(im, across) {
    var w = im.w, h = im.h, from = new Uint32Array(im.px.buffer, im.px.byteOffset, w * h), o = new Uint8ClampedArray(w * h * 4), to = new Uint32Array(o.buffer), x, y;
    for (y = 0; y < h; y++) { for (x = 0; x < w; x++) { to[(across ? y : h - 1 - y) * w + (across ? w - 1 - x : x)] = from[y * w + x]; } }
    return { w: w, h: h, px: o };
  }
  // Mục danh sách: KHÔNG giữ lưới (R26-02 — lưới chỉ giải mã khi chọn mục để sửa). key = hình (cao.rộng:BITS);
  // rid = bản ghi chuẩn hoá đầy đủ. Luật danh tính chung cho thêm/sửa/nhập/khôi phục (R26-03/04): chỉ bản ghi GIỐNG
  // HỆT (cùng rid) mới coi là trùng; cùng hình khác chữ/khoảng cách là HAI mục riêng (matrix_dict cũng giữ cả hai).
  function itemOf(text, p) {
    var nb = normBits(p), dims = p.h + "." + p.w;
    return { line: text, word: p.word, w: p.w, h: p.h, left: p.left, right: p.right, cells: p.w * p.h,
             key: dims + ":" + nb, rid: nb + "$" + p.word + "$" + p.left + "." + p.right + "." + p.points + "$" + dims };
  }
  function gridOf(it) { return parse(it.line).grid; }
  // Chỉ mục rid/khoá -> vị trí đầu tiên (Map — R26-06: không dò tuyến tính trong vòng lặp) + tổng điểm giải mã.
  function indexMaps() {
    var rid = new Map(), key = new Map(), cells = 0;
    for (var i = 0; i < list.length; i++) {
      if (!rid.has(list[i].rid)) { rid.set(list[i].rid, i); }
      if (!key.has(list[i].key)) { key.set(list[i].key, i); }
      cells += list[i].cells;
    }
    return { rid: rid, key: key, cells: cells };
  }

  // ================= Mã mẫu (thuần) =================
  // Tên biến GIỐNG bản gốc (mẫu người dùng chép từ bản gốc vẫn dùng được); thay MỘT LƯỢT bằng biểu thức chính quy (khoá
  // dài trước: $matrixList trước $matrix) — giá trị chứa "$word"… KHÔNG bị thay tiếp (bản gốc thay tuần tự nên có thể).
  // Biến gốc chèn NGUYÊN VĂN như bản gốc. Mở rộng XtouchPR (R28-02): $lua:word / $lua:matrix / $lua:colorRange = chuỗi Lua
  // "…" đã thoát ký tự; $lua:matrixList = chuỗi dài [=…=[ với số "=" tự chọn để nội dung không đóng sớm — mẫu mặc định
  // dùng dạng này nên mã sinh ra luôn đúng cú pháp Lua với mọi chữ hợp lệ. Đầu ra ≤ TPL_OUT_MAX ký tự, tính TRƯỚC khi dựng
  // (R28-01: mẫu lặp $matrixList nghìn lần không làm treo trang).
  var TPL_KEYS = ["tpl1", "tpl2", "tpl3", "tpl4", "tpl5", "tpl6"], TPL_NAME_MAX = 40, TPL_CODE_MAX = 65536, TPL_OUT_MAX = 134217728;
  var TPL_DEFAULT = {
    tpl1: { name: "Nhận dạng chữ (Ocr)", code: '-- Nhận dạng chữ trong vùng tìm bằng từ điển đang dựng\nlocal dm = require("dm")\n'
      + 'dm.LoadDict(0, $lua:matrixList)\ndm.UseDict(0)\n'
      + 'local text, boxes = dm.Ocr($metaRect.left, $metaRect.top, $metaRect.right, $metaRect.bottom, $lua:colorRange, 0.9)\n'
      + 'nLog("Ocr", text)' },
    tpl2: { name: "Tìm chữ (FindStr)", code: '-- Tìm chữ đang soạn trong vùng tìm\nlocal dm = require("dm")\n'
      + 'dm.LoadDict(0, $lua:matrixList)\ndm.UseDict(0)\n'
      + 'local found, x, y, boxes = dm.FindStr($metaRect.left, $metaRect.top, $metaRect.right, $metaRect.bottom, $lua:word, $lua:colorRange, 0.9)\n'
      + 'if found then nLog("FindStr", x, y) end' },
    tpl3: { name: "Tìm ma trận (FindMatrix)", code: '-- Tìm đúng mẫu đang soạn (không cần nạp từ điển)\nlocal dm = require("dm")\n'
      + 'local found, x, y, word = dm.FindMatrix($metaRect.left, $metaRect.top, $metaRect.right, $metaRect.bottom, $lua:matrix, $lua:colorRange, 0.9)\n'
      + 'if found then nLog("FindMatrix", word, x, y) end' },
    tpl4: { name: "Nạp từ điển (LoadDict)", code: 'local dm = require("dm")\ndm.LoadDict(0, $lua:matrixList)\ndm.UseDict(0)' },
    tpl5: { name: "Toạ độ vùng chọn", code: 'local x1, y1, x2, y2 = $shiftRect.left, $shiftRect.top, $shiftRect.right, $shiftRect.bottom' },
    tpl6: { name: "Tự soạn", code: '-- Tự soạn: $word | $matrix | $colorRange | $metaRect.left, $metaRect.top, $metaRect.right, $metaRect.bottom\n'
      + 'local word, line = $lua:word, $lua:matrix' }
  };
  // R29-01: mã mặc định bản FA17c (chuỗi dài [==[…]==] cố định — vỡ cú pháp khi chữ chứa "]==]"). Ô lưu ĐÚNG mã này được
  // đổi sang mặc định hiện tại (giữ tên người dùng đặt); mã tự sửa không đụng. Từ R29 chỉ lưu phần KHÁC mặc định.
  var TPL_LEGACY = {
    tpl1: '-- Nhận dạng chữ trong vùng tìm bằng từ điển đang dựng\nlocal dm = require("dm")\n'
      + 'dm.LoadDict(0, [==[\n$matrixList\n]==])\ndm.UseDict(0)\n'
      + 'local text, boxes = dm.Ocr($metaRect.left, $metaRect.top, $metaRect.right, $metaRect.bottom, "$colorRange", 0.9)\n'
      + 'nLog("Ocr", text)',
    tpl2: '-- Tìm chữ đang soạn trong vùng tìm\nlocal dm = require("dm")\n'
      + 'dm.LoadDict(0, [==[\n$matrixList\n]==])\ndm.UseDict(0)\n'
      + 'local found, x, y, boxes = dm.FindStr($metaRect.left, $metaRect.top, $metaRect.right, $metaRect.bottom, [==[$word]==], "$colorRange", 0.9)\n'
      + 'if found then nLog("FindStr", x, y) end',
    tpl3: '-- Tìm đúng mẫu đang soạn (không cần nạp từ điển)\nlocal dm = require("dm")\n'
      + 'local found, x, y, word = dm.FindMatrix($metaRect.left, $metaRect.top, $metaRect.right, $metaRect.bottom, [==[$matrix]==], "$colorRange", 0.9)\n'
      + 'if found then nLog("FindMatrix", word, x, y) end',
    tpl4: 'local dm = require("dm")\ndm.LoadDict(0, [==[\n$matrixList\n]==])\ndm.UseDict(0)',
    tpl6: '-- Tự soạn: $word | $matrix | $colorRange | $metaRect.left, $metaRect.top, $metaRect.right, $metaRect.bottom'
  };
  var PNG_TPL_DEFAULT = 'local img = image.load_file(XXT_RES_PATH .. "/$imgFileBaseName.png")';
  function escRe(t) { return t.replace(/[.*+?^${}()|[\]\\]/g, "\\$&"); }
  // Chuỗi Lua "…": thoát \\ " và ký tự điều khiển (\ddd đủ 3 chữ số — không dính chữ số theo sau).
  function luaQ(t) {
    return '"' + String(t).replace(/[\\"\u0000-\u001f\u007f]/g, function (c) {
      if (c === "\\") { return "\\\\"; }
      if (c === '"') { return '\\"'; }
      if (c === "\n") { return "\\n"; }
      if (c === "\r") { return "\\r"; }
      if (c === "\t") { return "\\t"; }
      return "\\" + ("00" + c.charCodeAt(0)).slice(-3);
    }) + '"';
  }
  // Chuỗi dài Lua: mức "=" nhỏ nhất mà dấu đóng chỉ xuất hiện ở CUỐI; xuống dòng ngay sau dấu mở bị Lua bỏ -> giữ đúng nội dung.
  function luaLong(t) {
    t = String(t);
    if (t.indexOf("\r") >= 0) { return luaQ(t); }     // chuỗi dài Lua đổi \r\n / \r thành \n -> dùng "…" để giữ đúng
    for (var n = 0; ; n++) {
      var eq = new Array(n + 1).join("="), close = "]" + eq + "]", tail = t.slice(-close.length);
      // dấu đóng không nằm trong t, và không ghép với đuôi t thành dấu đóng sớm hơn (vd t kết thúc bằng "]")
      if (t.indexOf(close) < 0 && (tail + close).indexOf(close) === tail.length) { return "[" + eq + "[\n" + t + close; }
    }
  }
  // Giá trị biến: chuỗi, hoặc { get: hàm } (dựng LƯỜI — chỉ khi mẫu có dùng; một lần).
  function lazy(f) { var v = null; return { get: function () { if (v === null) { v = String(f()); } return v; } }; }
  function tval(v) { return typeof v === "string" ? v : v.get(); }
  // Thay một lượt. max: trần độ dài đầu ra — tính TRƯỚC khi dựng; vượt -> out = null. used: các khoá có trong mẫu.
  function expandTpl(code, vars, max) {
    code = String(code);
    var keys = Object.keys(vars).sort(function (a, b) { return b.length - a.length; }), used = {}, total = code.length, m;
    if (!keys.length) { return { out: code, used: used, len: total }; }
    var re = new RegExp(keys.map(escRe).join("|"), "g");
    while ((m = re.exec(code)) !== null) { used[m[0]] = true; total += tval(vars[m[0]]).length - m[0].length; }
    if (max !== undefined && total > max) { return { out: null, used: used, len: total }; }
    return { out: code.replace(re, function (k) { return tval(vars[k]); }), used: used, len: total };
  }
  function applyTpl(code, vars) { return expandTpl(code, vars).out; }
  // Vùng -> 4 số như bản gốc: trái, trên, phải = x + rộng, dưới = y + cao (chưa có vùng -> 0).
  function rectVars(prefix, r) {
    var o = {}, ok = r && r.w > 0 && r.h > 0;
    o[prefix + ".left"] = String(ok ? r.x : 0); o[prefix + ".top"] = String(ok ? r.y : 0);
    o[prefix + ".right"] = String(ok ? r.x + r.w : 0); o[prefix + ".bottom"] = String(ok ? r.y + r.h : 0);
    return o;
  }
  // Một bộ kiểm cho cả nạp lẫn sửa (R28-09): tên 1..40 ký tự (không chỉ khoảng trắng), mã ≤ 65536 ký tự.
  function tplNameOK(n) { return typeof n === "string" && n.trim() !== "" && n.length <= TPL_NAME_MAX; }
  function tplCodeOK(c) { return typeof c === "string" && c.length <= TPL_CODE_MAX; }
  // raw null (chưa lưu) -> mặc định; gốc không phải đối tượng JSON -> hỏng (1); ô CÓ MẶT mà sai (kể cả null/0/"") -> hỏng.
  // Ô là đối tượng { name?, code? } — thiếu trường nào dùng mặc định trường đó (R29-01: lưu thưa); mig = số ô mã cũ đã đổi.
  function loadTpls(raw) {
    var out = {}, cfg = null, bad = 0, mig = 0;
    if (raw !== null && raw !== undefined) {
      try { cfg = JSON.parse(raw); } catch (e) { cfg = null; bad = 1; }
      if (!bad && (cfg === null || typeof cfg !== "object" || Array.isArray(cfg))) { cfg = null; bad = 1; }
    }
    TPL_KEYS.forEach(function (k) {
      var has = !!cfg && Object.prototype.hasOwnProperty.call(cfg, k), c = has ? cfg[k] : null, d = TPL_DEFAULT[k];
      var okc = has && c !== null && typeof c === "object" && !Array.isArray(c)
        && (c.name === undefined || tplNameOK(c.name)) && (c.code === undefined || tplCodeOK(c.code));
      if (has && !okc) { bad++; }
      var name = okc && c.name !== undefined ? c.name : d.name, code = okc && c.code !== undefined ? c.code : d.code;
      if (code === TPL_LEGACY[k]) { code = d.code; mig++; }
      out[k] = { name: name, code: code };
    });
    return { tpls: out, bad: bad, mig: mig };
  }
  // Chỉ lưu trường KHÁC mặc định — đổi mã mặc định ở bản sau áp cho cả ô người dùng chỉ đổi tên.
  function tplStore(t) {
    var o = {};
    TPL_KEYS.forEach(function (k) {
      var d = TPL_DEFAULT[k], e = {}, any = false;
      if (t[k].name !== d.name) { e.name = t[k].name; any = true; }
      if (t[k].code !== d.code) { e.code = t[k].code; any = true; }
      if (any) { o[k] = e; }
    });
    return JSON.stringify(o);
  }

  // ================= Trạng thái + giao diện =================
  var img = null, msk = null, sel = null, grid = null, fromSel = false, list = [], cur = -1, hist = [], applied = null;
  var zoomC = 1, touches = {}, pinch = null, pinchZoom = false;     // touches: CHỈ các ngón đang tham gia kéo/véo (R29-02)
  var scale = 1, drag = null, loadSeq = 0, saving = false, rangeTimer = 0, meta = null, pngBusy = false;
  var LS = (function () {
    try { var t = window.localStorage; t.setItem("moc_md_probe", "1"); t.removeItem("moc_md_probe"); return t; } catch (e) { return null; }
  })();
  function lsGet(k) { try { return LS ? LS.getItem(k) : null; } catch (e) { return null; } }
  function lsSet(k, v) { try { if (LS) { LS.setItem(k, v); return true; } } catch (e) { /* đầy/khoá */ } return false; }
  function lsDel(k) { try { if (LS) { LS.removeItem(k); } } catch (e) { /* khoá */ } }
  // sessionStorage có thể ném khi bị chặn (R26-10): undefined = không đọc được.
  function ssGet(k) { try { return window.sessionStorage.getItem(k); } catch (e) { return undefined; } }
  // Lưu danh sách vào bộ nhớ trình duyệt; thất bại -> cảnh báo GIỮ NGUYÊN tới lần lưu được sau + đánh dấu "cũ" để lần
  // mở sau biết bản khôi phục không phải bản mới nhất (R26-09). Không ghi nổi dấu -> bỏ bản cũ rồi ghi dấu.
  function persistList() {
    if (lsSet("moc_md_list", JSON.stringify(list.map(function (it) { return it.line; })))) {
      lsDel("moc_md_stale"); setMsg("persistMsg", ""); return true;
    }
    if (LS && !lsSet("moc_md_stale", "1")) { lsDel("moc_md_list"); lsSet("moc_md_stale", "1"); }
    setMsg("persistMsg", LS ? "Chưa lưu được danh sách vào bộ nhớ trình duyệt (đầy hoặc bị chặn) — tải lại trang sẽ mất thay đổi gần nhất; hãy Tải tệp .txt hoặc Lưu vào máy"
                            : "Trình duyệt không cho lưu cục bộ — danh sách sẽ mất khi tải lại trang; hãy Tải tệp .txt hoặc Lưu vào máy", "err");
    return false;
  }

  function ctx2d(cv) { return cv.getContext ? cv.getContext("2d") : null; }
  function drawView() {
    var cv = $("cv"), x = ctx2d(cv);
    if (!img || !x) { return; }
    var d;
    if ($("bin").checked) {
      d = x.createImageData(img.w, img.h);
      for (var i = 0, n = img.w * img.h; i < n; i++) { var v = msk[i] ? 255 : 0; d.data[i * 4] = v; d.data[i * 4 + 1] = v; d.data[i * 4 + 2] = v; d.data[i * 4 + 3] = 255; }
    } else {
      d = new ImageData(img.px, img.w, img.h);
    }
    x.putImageData(d, 0, 0);
  }
  function applyZoom() {
    if (!img) { return; }
    var z = $("zoom").value, cv = $("cv");
    scale = z === "fit" ? fitScale() : z === "c" ? zoomC : Number(z);
    cv.style.width = (img.w * scale) + "px";
    cv.style.height = (img.h * scale) + "px";
    placeBox($("sel"), sel); placeBox($("metaSel"), meta);     // R29-08: chỉ đặt lại khung — không ghi đè ô số đang sửa
    if (pinch && !pinchZoom) { pinch.s0 = scale; pinch.d0 = Math.max(1, tdist()); }   // R30-03: tỉ lệ đổi ngoài véo -> mốc mới
  }
  function fitScale() { return Math.min(16, Math.max(0.05, ($("view").clientWidth || img.w) / img.w)); }
  // Phóng quanh điểm màn hình (cx, cy): điểm ảnh dưới con trỏ / giữa hai ngón đứng yên (chỉnh cuộn của khung xem).
  // Như gốc: mỗi nấc bánh xe ×1,1 / ×0,9, giới hạn 0,1..20; mức tuỳ ý hiện ở ô Thu phóng (mục "—" = %).
  // R29-06: sàn = min(0,1; vừa khung; hiện tại) — ảnh rất rộng (vừa khung < 0,1) vẫn thu về vừa khung, thu nhỏ không làm to ra.
  // R29-05: đọc vị trí cuộn TRƯỚC khi đổi cỡ (ảnh nhỏ lại thì trình duyệt kẹp vị trí cuộn — tính từ số đã kẹp là trừ hai lần).
  function zoomAt(ns, cx, cy) {
    if (!img || !(ns > 0)) { return; }
    ns = Math.min(20, Math.max(Math.min(0.1, fitScale(), scale), ns));
    var v = $("view"), r = $("cv").getBoundingClientRect(), old = scale, sl = v.scrollLeft || 0, st = v.scrollTop || 0;
    var ix = (cx - r.left) / old, iy = (cy - r.top) / old;
    zoomC = ns;
    $("zoomC").textContent = Math.round(ns * 100) + " %"; $("zoomC").disabled = false;
    $("zoom").value = "c";
    applyZoom();
    v.scrollLeft = sl + ix * (scale - old);
    v.scrollTop = st + iy * (scale - old);
  }
  // Nút −/+ (bàn phím dùng được): phóng quanh giữa khung xem.
  function zoomStep(f) {
    if (!img) { setMsg("imgMsg", "Chưa có ảnh", "err"); return; }
    var v = $("view"), r = v.getBoundingClientRect();
    zoomAt(scale * f, r.left + (v.clientWidth || 0) / 2, r.top + (v.clientHeight || 0) / 2);
  }
  // Khung chọn / khung vùng tìm theo tỉ lệ hiện tại (không đụng ô số).
  function placeBox(b, r) {
    if (!img || !r) { b.classList.add("hidden"); return; }
    b.classList.remove("hidden");
    b.style.left = (r.x * scale) + "px"; b.style.top = (r.y * scale) + "px";
    b.style.width = Math.max(1, r.w * scale) + "px"; b.style.height = Math.max(1, r.h * scale) + "px";
  }
  // Ô số theo vùng đã đặt; chưa có vùng -> ô trống (không để lại toạ độ cũ — R29-08).
  function fillRect(ids, r) {
    var v = r ? [r.x, r.y, r.w, r.h] : ["", "", "", ""];
    ids.forEach(function (id, i) { $(id).value = v[i]; });
  }
  function showMeta() {
    placeBox($("metaSel"), meta);
    fillRect(["mx", "my", "mw", "mh"], meta);
    $("metaInfo").textContent = meta ? "Vùng tìm: " + meta.x + ", " + meta.y + " → " + (meta.x + meta.w) + ", " + (meta.y + meta.h)
                                     : "Vùng tìm: chưa đặt (mã mẫu dùng 0, 0, 0, 0 = toàn màn hình)";
  }
  function setMeta(r) {
    if (!img) { setMsg("selMsg", "Chưa có ảnh", "err"); return false; }
    if (r && (![r.x, r.y, r.w, r.h].every(Number.isInteger) || !(r.w >= 1 && r.h >= 1 && r.x >= 0 && r.y >= 0 && r.x + r.w <= img.w && r.y + r.h <= img.h))) {
      setMsg("selMsg", "Vùng tìm nằm ngoài ảnh " + img.w + "×" + img.h + " (số nguyên)", "err"); return false;
    }
    meta = r; showMeta(); return true;
  }
  // Kính lúp: 11×11 điểm quanh con trỏ, mỗi điểm 9×9, ô giữa viền đỏ; ngoài ảnh = xám.
  function drawLoupe(p) {
    var cv = $("loupe"), x = ctx2d(cv);
    if (!$("loupeOn").checked || !img || !x) { return; }
    var dx, dy, sx, sy, o;
    for (dy = -5; dy <= 5; dy++) {
      for (dx = -5; dx <= 5; dx++) {
        sx = p.x + dx; sy = p.y + dy;
        if (sx < 0 || sy < 0 || sx >= img.w || sy >= img.h) { x.fillStyle = "#808080"; }
        else { o = (sy * img.w + sx) * 4; x.fillStyle = "rgb(" + img.px[o] + "," + img.px[o + 1] + "," + img.px[o + 2] + ")"; }
        x.fillRect((dx + 5) * 9, (dy + 5) * 9, 9, 9);
      }
    }
    x.strokeStyle = "#ff453a"; x.lineWidth = 1; x.strokeRect(45.5, 45.5, 8, 8);
  }
  function showSel() {
    placeBox($("sel"), sel);
    fillRect(["sx", "sy", "sw", "sh"], sel);
  }
  function recompute() {
    var text = $("ranges").value;
    if (applied !== null && applied !== text) { hist.push(applied); if (hist.length > 50) { hist.shift(); } }
    applied = text;
    $("undo").disabled = hist.length === 0;
    lsSet("moc_md_ranges", text);
    renderRanges();
    var pr = parseRanges(text);
    if (pr.bad.length) {
      setMsg("rangeMsg", "Sai định dạng (bỏ qua): " + pr.bad.slice(0, 3).join(", ") + (pr.bad.length > 3 ? "…" : ""), "err");
    } else {
      setMsg("rangeMsg", pr.ranges.length ? pr.ranges.length + " dải màu đang dùng" : "Chưa có dải màu — chọn chế độ Lấy màu rồi chạm vào chữ");
    }
    if (!img) { return; }
    msk = mask(img.px, img.w, img.h, pr.ranges);
    drawView();
    if (drag && drag.m === "sel") { drag.reproc = true; }      // R30-02: đang kéo -> sel là vùng TẠM; xử lý khi thả / huỷ
    else if (sel && fromSel) { process(); }
  }
  function setImage(w, h, px) {
    img = { w: w, h: h, px: px }; sel = null; grid = null; fromSel = false; cur = -1; meta = null;
    drag = null; pinch = null; touches = {};   // R28-07 / R29-02: lần kéo/véo của ảnh cũ không áp lên ảnh mới
    var cv = $("cv"); cv.width = w; cv.height = h;
    setMsg("imgMsg", "Ảnh " + w + "×" + h, "ok");
    recompute(); applyZoom(); showSel(); showMeta(); renderList(); renderGlyph();
  }
  function loadImage(im, my) {
    if (my !== loadSeq) { return; }
    var w = im.naturalWidth || im.width, h = im.naturalHeight || im.height;
    if (!w || !h) { setMsg("imgMsg", "Ảnh rỗng", "err"); return; }
    if (w * h > MAXPX) { setMsg("imgMsg", "Ảnh quá lớn (" + w + "×" + h + ") — tối đa 16 triệu điểm", "err"); return; }
    var c = document.createElement("canvas"); c.width = w; c.height = h;
    var x = c.getContext("2d"), data;
    x.imageSmoothingEnabled = false;
    x.drawImage(im, 0, 0);
    try { data = x.getImageData(0, 0, w, h).data; } catch (e) {
      setMsg("imgMsg", "Không đọc được điểm ảnh (máy nguồn không cho phép CORS)", "err"); return;
    }
    setImage(w, h, data);
  }
  function loadURL(u, revoke) {
    var my = ++loadSeq, im = new Image();
    setMsg("imgMsg", "Đang tải ảnh…");
    if (!revoke) { im.crossOrigin = "anonymous"; }
    im.onload = function () { if (revoke) { URL.revokeObjectURL(u); } loadImage(im, my); };
    im.onerror = function () { if (revoke) { URL.revokeObjectURL(u); } if (my === loadSeq) { setMsg("imgMsg", "Không tải được ảnh (sai địa chỉ, không phải ảnh, hoặc máy nguồn không cho phép CORS)", "err"); } };
    im.src = u;
  }
  // The screen of this device: with the session, a picture tag cannot send it.
  function loadOwn(u) {
    var my = ++loadSeq, t = ""; try { t = sessionStorage.getItem("moc_token") || ""; } catch (e) {}
    setMsg("imgMsg", "Đang tải ảnh…");
    fetch(u + (u.indexOf("?") < 0 ? "?" : "&") + "t=" + Date.now(), { headers: t ? { "Authorization": "Bearer " + t } : {} }).then(function (r) { if (!r.ok) { throw new Error("HTTP " + r.status); } return r.blob(); })
      .then(function (b) { if (my === loadSeq) { loadBlob(b); } }, function () { if (my === loadSeq) { setMsg("imgMsg", "Không tải được ảnh (sai địa chỉ, không phải ảnh, hoặc máy nguồn không cho phép CORS)", "err"); } });
  }
  function loadBlob(b) { loadURL(URL.createObjectURL(b), true); }
  function imgPt(ev) {
    var r = $("cv").getBoundingClientRect();
    var x = Math.floor((ev.clientX - r.left) * img.w / (r.width || 1)), y = Math.floor((ev.clientY - r.top) * img.h / (r.height || 1));
    return { x: Math.min(img.w - 1, Math.max(0, x)), y: Math.min(img.h - 1, Math.max(0, y)) };
  }
  function rectOf(a, b) { return { x: Math.min(a.x, b.x), y: Math.min(a.y, b.y), w: Math.abs(a.x - b.x) + 1, h: Math.abs(a.y - b.y) + 1 }; }
  function hexAt(p) {
    var o = (p.y * img.w + p.x) * 4, s = "";
    for (var k = 0; k < 3; k++) { s += HX.charAt(img.px[o + k] >> 4) + HX.charAt(img.px[o + k] & 15); }
    return s;
  }
  function showPix(p) { $("pix").textContent = p.x + ", " + p.y + " = " + hexAt(p) + (msk && msk[p.y * img.w + p.x] ? " (khớp màu)" : ""); }
  function addColor(p) {
    var tol = $("tol").value.trim().toUpperCase();
    if (!/^[0-9A-F]{6}$/.test(tol)) { setMsg("rangeMsg", "Dung sai mặc định phải là 6 chữ số hex (vd. 101010)", "err"); return; }
    var entry = hexAt(p) + "-" + tol, ta = $("ranges");
    if (parseRanges(ta.value).ranges.some(function (r) { return r.text === entry; })) { setMsg("rangeMsg", "Đã có " + entry); return; }
    ta.value = ta.value.replace(/\s+$/, "") + (ta.value.trim() ? "\n" : "") + entry;
    recompute();
  }
  function process() {
    if (!img || !sel || !msk) { return; }
    grid = cut(msk, img.w, sel); fromSel = true; cur = -1;
    renderGlyph(); renderList();
  }
  function setSel(s, from) {
    if (!img) { setMsg("selMsg", "Chưa có ảnh", "err"); return false; }
    if (![s.x, s.y, s.w, s.h].every(Number.isInteger) || !(s.w >= 1 && s.h >= 1 && s.x >= 0 && s.y >= 0 && s.x + s.w <= img.w && s.y + s.h <= img.h)) {
      setMsg("selMsg", "Vùng nằm ngoài ảnh " + img.w + "×" + img.h, "err"); return false;
    }
    sel = s; showSel(); setMsg("selMsg", from || ("Vùng " + s.x + "," + s.y + " " + s.w + "×" + s.h)); process();
    return true;
  }
  function selGrid() {
    if (!img || !sel) { setMsg("selMsg", "Chưa chọn vùng", "err"); return null; }
    return cut(msk, img.w, sel);
  }
  function fit() {
    var g = selGrid();
    if (!g) { return; }
    var ct = content(g, $("bg").value), t = trim(g, ct);
    if (!t) { setMsg("selMsg", "Vùng chọn không có điểm chữ", "err"); return; }
    setSel({ x: sel.x + t.c0, y: sel.y + t.r0, w: t.grid[0].length, h: t.grid.length },
           "Đã cắt sát (" + (ct ? "nền đen" : "nền trắng") + ")");
  }
  function doSplit() {
    var g = selGrid();
    if (!g) { return; }
    var ct = content(g, $("bg").value), parts = split(g, Number($("gap").value) || 1, ct), added = 0, dup = 0, big = 0, full = 0;
    var mp = indexMaps();
    // Tách là thao tác sửa CHỦ Ý: hình đã có trong danh sách (bất kể chữ) không thêm mẫu "?" nữa.
    parts.forEach(function (pt) {
      var r = makeLine(pt.grid, "?", 0, 0);
      if (r.err) { big++; return; }
      var it = itemOf(r.line, parseHead(r.line));
      if (mp.key.has(it.key)) { dup++; return; }
      if (list.length >= MAXG || mp.cells + it.cells > MAXCELLS) { full++; return; }
      list.push(it); mp.key.set(it.key, list.length - 1); mp.cells += it.cells; added++;
    });
    renderList();
    setMsg("selMsg", parts.length ? "Đã thêm " + added + " mẫu chữ \"?\"" + (dup ? ", bỏ " + dup + " mẫu đã có" : "")
           + (big ? ", bỏ " + big + " mẫu vượt 512" : "") + (full ? ", bỏ " + full + " vì đầy danh sách" : "")
           + " — chọn từng mục để đặt chữ" : "Không tìm thấy ký tự nào", parts.length ? "ok" : "err");
  }

  function renderGlyph() {
    var cv = $("bitCv"), x = ctx2d(cv);
    var r = grid ? makeLine(grid, $("word").value, String($("left").value).trim(), String($("right").value).trim()) : { err: "Chưa có mẫu" };
    $("line").value = r.line || "";
    setMsg("glyphMsg", r.err || (cur >= 0 ? "Đang sửa mục " + (cur + 1) : ""), r.err && grid ? "err" : "muted");
    $("add").textContent = cur >= 0 ? "Cập nhật mục " + (cur + 1) : "Thêm vào danh sách";
    var h = grid ? grid.length : 0, w = h ? grid[0].length : 0, huge = w > MAXS || h > MAXS;
    // R26-05: mẫu > 512 không vẽ xem trước (canvas có thể tới 8193² điểm) — vùng lớn vẫn dùng được cho Cắt sát/Tách.
    $("dims").textContent = h && w ? w + "×" + h + " · " + ones(grid) + " điểm" + (huge ? " — quá 512, không vẽ xem trước (dùng Cắt sát / Tách ký tự)" : "") : "";
    if (!x) { return; }
    if (!h || !w || huge) { cv.width = 1; cv.height = 1; return; }
    var cell = Math.max(2, Math.min(16, Math.floor(512 / Math.max(w, h))));
    cv.width = w * cell + 1; cv.height = h * cell + 1;
    x.fillStyle = "#1c1c1e"; x.fillRect(0, 0, cv.width, cv.height);
    for (var rr = 0; rr < h; rr++) {
      for (var cc = 0; cc < w; cc++) {
        x.fillStyle = grid[rr][cc] ? "#ffffff" : "#3a3a3c";
        x.fillRect(cc * cell + 1, rr * cell + 1, cell - 1, cell - 1);
      }
    }
  }
  function toggleCell(ev) {
    if (!grid || !grid.length || grid.length > MAXS || grid[0].length > MAXS) { return; }
    var cv = $("bitCv"), r = cv.getBoundingClientRect(), h = grid.length, w = grid[0].length;
    var cx = Math.floor((ev.clientX - r.left) * w / (r.width || 1)), cy = Math.floor((ev.clientY - r.top) * h / (r.height || 1));
    if (cx < 0 || cy < 0 || cx >= w || cy >= h) { return; }
    grid[cy][cx] ^= 1; fromSel = false;
    renderGlyph();
  }
  function addItem() {
    var r = makeLine(grid, $("word").value, String($("left").value).trim(), String($("right").value).trim());
    if (r.err) { setMsg("glyphMsg", r.err, "err"); return; }
    // Luật chung (R26-04): mục GIỐNG HỆT mục khác -> từ chối (không tạo bản trùng); cùng hình khác chữ -> vẫn thêm/sửa
    // nhưng cảnh báo (matrix_dict giữ cả hai, nhận dạng có thể trả một trong hai). Sửa mục đang chọn KHÔNG gộp mục khác.
    var it = itemOf(r.line, parseHead(r.line)), i, j, same = -1, twin = -1, used = 0, msg;
    for (j = 0; j < list.length; j++) {
      if (j === cur) { continue; }
      if (same < 0 && list[j].rid === it.rid) { same = j; }
      if (twin < 0 && list[j].key === it.key) { twin = j; }
      used += list[j].cells;
    }
    if (same >= 0) { setMsg("glyphMsg", "Giống hệt mục " + (same + 1) + " — " + (cur >= 0 ? "không cập nhật" : "không thêm"), "err"); return; }
    if (cur < 0 && list.length >= MAXG) { setMsg("glyphMsg", "Danh sách đã đủ 65536 mẫu", "err"); return; }
    if (used + it.cells > MAXCELLS) { setMsg("glyphMsg", "Danh sách vượt trần 64 MiB điểm giải mã (như matrix_dict)", "err"); return; }
    if (cur >= 0) { i = cur; list[i] = it; msg = "Đã cập nhật mục " + (i + 1); }
    else { list.push(it); i = list.length - 1; msg = "Đã thêm mục " + (i + 1); }
    if (twin >= 0) { msg += " — cùng hình với mục " + (twin + 1) + " (\"" + list[twin].word + "\"): từ điển giữ cả hai, nhận dạng có thể trả một trong hai"; }
    cur = i; fromSel = false;
    renderList(); renderGlyph(); setMsg("glyphMsg", msg, twin >= 0 ? "warn" : "ok");
  }
  function pickItem(i) {
    var it = list[i];
    cur = i; grid = gridOf(it); fromSel = false;
    $("word").value = it.word; $("left").value = it.left; $("right").value = it.right;
    renderList(); renderGlyph();
  }
  function removeAt(i) {
    list.splice(i, 1);
    if (cur === i) { cur = -1; } else if (cur > i) { cur--; }
    renderList(); renderGlyph();
  }
  function renderList() {
    var tb = $("list");
    while (tb.firstChild) { tb.removeChild(tb.firstChild); }
    list.forEach(function (it, i) {
      var tr = document.createElement("tr"), cells = [String(i + 1), it.word, it.w + "×" + it.h], td, del;
      if (i === cur) { tr.className = "on"; }
      td = document.createElement("td"); td.appendChild(gripEl("Sắp xếp mục " + (i + 1))); tr.appendChild(td);
      cells.forEach(function (t, k) { td = document.createElement("td"); td.textContent = t; if (k === 1) { td.className = "mono"; } tr.appendChild(td); });
      td = document.createElement("td");
      del = document.createElement("button"); del.className = "secondary"; del.textContent = "⋯"; del.setAttribute("aria-haspopup", "menu");
      del.setAttribute("aria-label", "Thao tác mục " + (i + 1));
      del.addEventListener("click", function (ev) { ev.stopPropagation(); openMenu(del, listMenu(i)); });
      td.appendChild(del); tr.appendChild(td);
      tr.addEventListener("click", function () { pickItem(i); });
      tb.appendChild(tr);
    });
    $("count").textContent = String(list.length);
    persistList();
  }
  // ---- menu ngữ cảnh + sắp xếp (window.MocUI — iOS/WebTheme.swift) ----
  var UI = window.MocUI || null;
  function gripEl(label) { return UI ? UI.grip(label) : document.createElement("span"); }
  function openMenu(btn, items) { if (UI) { var r = btn.getBoundingClientRect(); UI.show(r.left, r.bottom + 4, items, btn, window.matchMedia && window.matchMedia("(pointer: coarse)").matches); } }
  // Đổi chỗ mục trong danh sách: mục đang sửa vẫn là mục đó.
  function moveInList(from, to) {
    if (from === to || from < 0 || to < 0 || from >= list.length || to >= list.length) { return; }
    var c = cur >= 0 ? list[cur] : null;
    list.splice(to, 0, list.splice(from, 1)[0]);
    cur = c ? list.indexOf(c) : -1;
    renderList();
    setMsg("listMsg", "Đã chuyển mục " + (from + 1) + " → " + (to + 1));
  }
  function listMenu(i) {
    var n = list.length, it = list[i];
    return [{ label: "Sửa mục " + (i + 1), run: function () { pickItem(i); } },
            { label: "Sao chép dòng", run: function () { copyText(it.line, "listMsg"); } },
            { label: "Tải PNG", run: function () { pickItem(i); pngDownload(); } }, null,
            { label: "Lên đầu", disabled: i === 0, run: function () { moveInList(i, 0); return 0; } },
            { label: "Lên", disabled: i === 0, run: function () { moveInList(i, i - 1); return i - 1; } },
            { label: "Xuống", disabled: i === n - 1, run: function () { moveInList(i, i + 1); return i + 1; } },
            { label: "Xuống cuối", disabled: i === n - 1, run: function () { moveInList(i, n - 1); return n - 1; } }, null,
            { label: "Xoá", danger: true, run: function () { removeAt(i); setMsg("listMsg", "Đã xoá mục " + (i + 1)); } }];
  }
  // Dải màu: ô văn bản là nguồn DUY NHẤT; danh sách dưới ô chỉ là cách nhìn/sửa từng dòng không trống.
  function rangeLines(text) { return String(text).split(/\r?\n/).map(function (s) { return s.trim(); }).filter(function (s) { return s; }); }
  function setRangeLines(lines, msg) {
    clearTimeout(rangeTimer);
    $("ranges").value = lines.join("\n");
    recompute();                                        // ghi lịch sử hoàn tác + tính lại
    if (msg && !parseRanges($("ranges").value).bad.length) { setMsg("rangeMsg", msg, "ok"); }
  }
  function moveRange(from, to) {
    var l = rangeLines($("ranges").value);
    if (from === to || from < 0 || to < 0 || from >= l.length || to >= l.length) { return; }
    l.splice(to, 0, l.splice(from, 1)[0]);
    setRangeLines(l, "Đã chuyển dải " + (from + 1) + " → " + (to + 1));
  }
  function rangeMenu(i) {
    var l = rangeLines($("ranges").value), t = l[i], off = t.charAt(0) === "#", n = l.length;
    function put(v) { l[i] = v; }
    return [{ label: "Đang dùng", checked: !off, run: function () { put(off ? t.replace(/^#\s*/, "") : "#" + t); setRangeLines(l.filter(function (s) { return s; }), off ? "Đã bật dải " + (i + 1) : "Đã tạm tắt dải " + (i + 1)); } },
            { label: "Sửa…", run: function () {
              var v = window.prompt("Dải màu RRGGBB-TTTTTT", t);
              if (v === null) { return; }
              v = v.trim();
              if (!v || parseRanges(v.replace(/^#\s*/, "")).bad.length) { setMsg("rangeMsg", "Sai định dạng RRGGBB-TTTTTT — chưa đổi", "err"); return; }
              put(v); setRangeLines(l, "Đã sửa dải " + (i + 1));
            } },
            { label: "Nhân đôi", run: function () { l.splice(i + 1, 0, t); setRangeLines(l, "Đã nhân đôi dải " + (i + 1)); } },
            { label: "Sao chép", run: function () { copyText(t.replace(/^#\s*/, ""), "rangeMsg"); } }, null,
            { label: "Lên đầu", disabled: i === 0, run: function () { moveRange(i, 0); return 0; } },
            { label: "Lên", disabled: i === 0, run: function () { moveRange(i, i - 1); return i - 1; } },
            { label: "Xuống", disabled: i === n - 1, run: function () { moveRange(i, i + 1); return i + 1; } },
            { label: "Xuống cuối", disabled: i === n - 1, run: function () { moveRange(i, n - 1); return n - 1; } }, null,
            { label: "Xoá", danger: true, run: function () { l.splice(i, 1); setRangeLines(l, "Đã xoá dải " + (i + 1)); } }];
  }
  function renderRanges() {
    var ul = $("rangeList"), l = rangeLines($("ranges").value);
    while (ul.firstChild) { ul.removeChild(ul.firstChild); }
    if (l.length > 500) { return; }                      // danh sách rất dài: chỉ sửa bằng ô văn bản
    l.forEach(function (t, i) {
      var li = document.createElement("li"), off = t.charAt(0) === "#", p = parseRanges(off ? t.slice(1) : t), sw = document.createElement("span"), tx = document.createElement("span"), more = document.createElement("button");
      li.className = (off ? "off" : "") + (p.bad.length ? " bad" : "");
      sw.className = "sw"; if (p.ranges.length) { sw.style.background = "#" + p.ranges[0].text.slice(0, 6); }
      tx.className = "mono"; tx.textContent = t;
      more.className = "secondary"; more.textContent = "⋯"; more.setAttribute("aria-haspopup", "menu"); more.setAttribute("aria-label", "Thao tác dải " + (i + 1));
      more.addEventListener("click", function () { openMenu(more, rangeMenu(i)); });
      li.appendChild(gripEl("Sắp xếp dải " + (i + 1))); li.appendChild(sw); li.appendChild(tx); li.appendChild(more);
      ul.appendChild(li);
    });
  }
  function coord(r) { return r.x + ", " + r.y + ", " + (r.x + r.w) + ", " + (r.y + r.h); }     // trái, trên, phải, dưới như $shiftRect/$metaRect
  // Menu của vùng chọn / vùng tìm; `at` = điểm ảnh dưới con trỏ (menu mở trên ảnh).
  function selItems(at) {
    var a = [], none = !sel, noImg = !img;
    if (at) { a.push({ label: "Lấy màu tại " + at.x + ", " + at.y, run: function () { addColor(at); } }, null); }
    a.push({ label: "Sao chép toạ độ vùng chọn", disabled: none, run: function () { copyText(coord(sel), "selMsg"); } },
           { label: "Chọn cả ảnh", disabled: noImg, run: function () { setSel({ x: 0, y: 0, w: img.w, h: img.h }); } },
           { label: "Cắt sát", disabled: none, run: fit }, { label: "Tách ký tự vào danh sách", disabled: none, run: doSplit },
           { label: "Dùng làm vùng tìm", disabled: none, run: function () { setMeta({ x: sel.x, y: sel.y, w: sel.w, h: sel.h }); } }, null,
           { label: "Bỏ vùng chọn", danger: true, disabled: none, run: function () { sel = null; showSel(); setMsg("selMsg", "Đã bỏ vùng chọn"); } });
    return a;
  }
  function metaItems() {
    var none = !meta;
    return [{ label: "Sao chép toạ độ vùng tìm", disabled: none, run: function () { copyText(coord(meta), "selMsg"); } },
            { label: "Vùng tìm = cả ảnh", disabled: !img, run: function () { setMeta({ x: 0, y: 0, w: img.w, h: img.h }); } },
            { label: "Vùng tìm = vùng chọn", disabled: !sel, run: function () { setMeta({ x: sel.x, y: sel.y, w: sel.w, h: sel.h }); } }, null,
            { label: "Bỏ vùng tìm", danger: true, disabled: none, run: function () { meta = null; showMeta(); } }];
  }
  function rowIndex(box, n) { while (n && n.parentNode !== box) { n = n.parentNode; } return n ? Array.prototype.indexOf.call(box.children, n) : -1; }
  function attachUI() {
    if (!UI) { return; }
    UI.menu($("rangeList"), function (e) { var i = rowIndex($("rangeList"), e.target); return i < 0 ? null : { items: rangeMenu(i), from: $("rangeList").children[i].lastChild }; });
    UI.menu($("list"), function (e) { var i = rowIndex($("list"), e.target); return i < 0 ? null : { items: listMenu(i), from: $("list").children[i].lastChild.firstChild }; });
    // Trên ảnh: chuột phải hoặc chạm giữ (đứng yên) -> bỏ lần kéo vừa bắt đầu rồi mở menu.
    UI.menu($("cv"), function (e) { return img ? { items: selItems(imgPt(e)), from: $("selMenu") } : null; }, endGesture);
    UI.sortable($("rangeList"), { move: moveRange });
    UI.sortable($("list"), { move: moveInList });
    $("selMenu").addEventListener("click", function () { openMenu($("selMenu"), selItems(null)); });
    $("metaMenu").addEventListener("click", function () { openMenu($("metaMenu"), metaItems()); });
  }
  function allText() { return list.map(function (it) { return it.line; }).join("\n") + (list.length ? "\n" : ""); }
  // Nhập (R26-02/03/06): kiểm TẤT CẢ dòng trước (như md_dict_load: một dòng sai -> không nhập gì) với CÙNG trần của
  // matrix_dict — tối đa 65536 dòng mẫu và 64 Mi điểm giải mã, kiểm TRƯỚC khi tính gì lớn (không giải mã lưới).
  // Mọi bản ghi khác nhau đều được giữ (cùng hình khác chữ cũng giữ — như bản gốc nạp); chỉ bỏ dòng GIỐNG HỆT mục đã có
  // hoặc dòng trước đó trong cùng lần nhập. Tra trùng bằng Map; tính số mục thêm THẬT rồi mới ghi vào danh sách.
  function importText(text, msgId) {
    text = String(text);
    // R27-01: trần tính bằng BYTE UTF-8 (như kích thước tệp / matrix_dict), không phải số đơn vị UTF-16 của chuỗi JS
    if (text.length > MAXIMPORT || (text.length > MAXIMPORT / 3 && utf8len(text) > MAXIMPORT)) {
      setMsg(msgId, "Nội dung quá lớn (> 64 MiB) — chưa nhập gì", "err"); return false;
    }
    var lines = text.split("\n"), heads = [], i, p, n = 0, cells = 0;
    for (i = 0; i < lines.length; i++) {
      if (!/[^ \t\r]/.test(lines[i])) { continue; }
      if (++n > MAXG) { setMsg(msgId, "Quá 65536 dòng mẫu (trần matrix_dict) — chưa nhập gì", "err"); return false; }
      p = parseHead(lines[i]);
      if (p.err) { setMsg(msgId, "Dòng " + (i + 1) + ": " + p.err + " — chưa nhập gì", "err"); return false; }
      cells += p.w * p.h;
      if (cells > MAXCELLS) { setMsg(msgId, "Dòng " + (i + 1) + ": từ điển vượt trần 64 MiB điểm giải mã (như matrix_dict) — chưa nhập gì", "err"); return false; }
      heads.push(i, p);
    }
    if (!heads.length) { setMsg(msgId, "Không có dòng nào", "err"); return false; }
    var mp = indexMaps(), stage = [], addCells = 0, same = 0, twins = 0, it;
    for (i = 0; i < heads.length; i += 2) {
      it = itemOf(lines[heads[i]].replace(/^[ \t\r\n]+|[ \t\r\n]+$/g, ""), heads[i + 1]);
      if (mp.rid.has(it.rid)) { same++; continue; }
      if (mp.key.has(it.key)) { twins++; } else { mp.key.set(it.key, -1); }
      mp.rid.set(it.rid, -1);
      stage.push(it); addCells += it.cells;
    }
    if (list.length + stage.length > MAXG) { setMsg(msgId, "Vượt 65536 mẫu — chưa nhập gì", "err"); return false; }
    if (mp.cells + addCells > MAXCELLS) { setMsg(msgId, "Danh sách vượt trần 64 MiB điểm giải mã (như matrix_dict) — chưa nhập gì", "err"); return false; }
    for (i = 0; i < stage.length; i++) { list.push(stage[i]); }
    cur = -1; renderList(); renderGlyph();
    setMsg(msgId, "Đã nhập: thêm " + stage.length + (same ? ", bỏ " + same + " dòng giống hệt" : "")
           + (twins ? ", " + twins + " mẫu cùng hình với mẫu khác chữ (giữ cả hai)" : ""), twins ? "warn" : "ok");
    return true;
  }
  function copyText(t, msgId, note) {
    var okMsg = note ? "Đã sao chép — " + note : "Đã sao chép", okCls = note ? "warn" : "ok";
    function legacy() {
      var ta = document.createElement("textarea"); ta.value = t; document.body.appendChild(ta); ta.select();
      var ok = false;
      try { ok = document.execCommand("copy"); } catch (e) { ok = false; }
      document.body.removeChild(ta);
      setMsg(msgId, ok ? okMsg : "Trình duyệt không cho sao chép — chọn và sao chép thủ công", ok ? okCls : "err");
    }
    if (!t) { setMsg(msgId, "Không có gì để sao chép", "err"); return; }
    if (navigator.clipboard && window.isSecureContext) {
      navigator.clipboard.writeText(t).then(function () { setMsg(msgId, okMsg, okCls); }, legacy);
    } else { legacy(); }
  }
  function download() {
    if (!list.length) { setMsg("listMsg", "Danh sách rỗng", "err"); return; }
    var d = new Date();
    function two(n) { return (n < 10 ? "0" : "") + n; }
    var a = document.createElement("a"), u = URL.createObjectURL(new Blob([allText()], { type: "text/plain;charset=utf-8" }));
    a.href = u;
    a.download = "matrix_dict_" + d.getFullYear() + "-" + two(d.getMonth() + 1) + "-" + two(d.getDate()) + "_" + two(d.getHours())
      + "-" + two(d.getMinutes()) + "-" + two(d.getSeconds()) + ".txt";
    document.body.appendChild(a); a.click(); document.body.removeChild(a);
    setTimeout(function () { URL.revokeObjectURL(u); }, 1000);
  }
  // Lưu vào máy: PUT /api/file?path=<đường dẫn tương đối thư mục XtouchPR> (admin). R26-01: lần ghi đầu gửi
  // "If-None-Match: *" — MÁY CHỦ chỉ tạo mới, đích đã có -> 412 (kiểm ngay lúc ghi, không dựa vào liệt kê thư mục) ->
  // hỏi rồi mới gửi lại không kèm tiêu đề (ghi đè). Thư mục cha chưa có -> máy chủ tạo.
  // Kiểm phiên đăng nhập admin (cùng thẻ). Trả token hoặc null (đã báo lỗi vào msgId).
  function adminToken(msgId) {
    var tok = ssGet("moc_token"), role = ssGet("moc_role");
    if (tok === undefined || role === undefined) {
      setMsg(msgId, "Trình duyệt chặn bộ nhớ phiên (sessionStorage) — không đọc được đăng nhập; tắt chặn lưu trữ cho trang rồi đăng nhập lại", "err"); return null;
    }
    if (!tok) { setMsg(msgId, "Chưa đăng nhập — đăng nhập ở trang Web Control (cùng thẻ trình duyệt) rồi quay lại", "err"); return null; }
    if (role !== "admin") { setMsg(msgId, "Cần quyền admin để lưu", "err"); return null; }
    return tok;
  }
  function saveDevice() {
    if (saving) { return; }
    var path = $("savePath").value.trim();
    if (!list.length) { setMsg("listMsg", "Danh sách rỗng", "err"); return; }
    var tok = adminToken("listMsg");
    if (!tok) { return; }
    var name = path.slice(path.lastIndexOf("/") + 1);
    if (!name || /[\u0000]/.test(path) || path.charAt(0) === "/" || !encOK(path)) { setMsg("listMsg", "Đường dẫn lưu không hợp lệ", "err"); return; }
    var n = list.length;
    saving = true; $("save").disabled = true; setMsg("listMsg", "Đang lưu…");
    putToDevice(tok, path, allText(), "text/plain; charset=utf-8", function (text, cls) {
      saving = false; $("save").disabled = false; setMsg("listMsg", text === null ? "Đã lưu " + n + " mẫu vào " + path : text, cls);
    });
  }
  // PUT tạo-mới -> 412 -> hỏi -> PUT ghi đè (R26-01). done(text|null khi thành công, lớp).
  function putToDevice(tok, path, body, ctype, done) {
    function put(overwrite) {
      var hd = { "Authorization": "Bearer " + tok, "Content-Type": ctype };
      if (!overwrite) { hd["If-None-Match"] = "*"; }
      return fetch("/api/file?path=" + encodeURIComponent(path), { method: "PUT", headers: hd, body: body });
    }
    function handle(r, overwrite) {
      if (r.status === 401) { done("Phiên đăng nhập hết hạn — đăng nhập lại ở trang Web Control", "err"); return; }
      if (r.status === 403) { done("Cần quyền admin để lưu", "err"); return; }
      if (r.status === 204 || r.ok) { done(null, "ok"); return; }
      if (r.status === 412 && !overwrite) {
        if (!window.confirm("Ghi đè " + path + " trên máy?")) { done("Đã huỷ"); return; }
        return put(true).then(function (r2) { return handle(r2, true); });
      }
      return r.json().then(function (j) {
        var m = (j && j.message) || "";
        if (/path is directory/.test(m)) { done(path + " là thư mục", "err"); return; }
        if (/path is symlink/.test(m)) { done(path + " là liên kết (symlink) — không ghi xuyên liên kết", "err"); return; }
        done("Lưu lỗi: " + (m || r.status), "err");
      }, function () { done("Lưu lỗi (" + r.status + ")", "err"); });
    }
    var first;
    try { first = put(false); } catch (e) { done("Đường dẫn chứa ký tự không hợp lệ", "err"); return; }   // R28-06: luôn gọi done
    first.then(function (r) { return handle(r, false); }).catch(function () { done("Lỗi mạng", "err"); });
  }
  function encOK(t) { try { encodeURIComponent(t); return true; } catch (e) { return false; } }

  // ---- ảnh bit PNG của mẫu đang soạn: điểm chữ (1) đen, nền trắng, đúng rộng×cao ----
  // Tên trống -> sinh MỘT lần và điền vào ô (mã PNG hiển thị luôn khớp tên tệp tải/lưu).
  // Ô tên để trống thì xem trước dùng chỗ giữ; chỉ khi tải/lưu mới sinh tên (không điền lại ô khi người dùng đang xoá).
  function pngBaseRaw() { return $("pngName").value.trim().replace(/\.png$/i, ""); }
  function pngBase() {
    var t = pngBaseRaw();
    if (!t) { t = "matrix_" + Date.now(); $("pngName").value = t; updPngCode(); }
    return t;
  }
  // R28-05/06: không / \ " ký tự điều khiển, nửa cặp thay thế lẻ (encodeURIComponent ném); ≤ 100 ký tự.
  var PNG_NAME_ERR = "Tên tệp không hợp lệ (không chứa / \\ \" hoặc ký tự điều khiển, ≤ 100 ký tự)";
  function pngNameOK(t) { return t.length <= 100 && !/[\/\\"\u0000-\u001f\u007f]/.test(t) && t !== "." && t !== ".." && encOK(t); }
  function glyphPng(cb) {
    var h = grid ? grid.length : 0, w = h ? grid[0].length : 0;
    if (!h || !w) { cb(null, "Chưa có mẫu"); return; }
    if (w > MAXS || h > MAXS) { cb(null, "Mẫu " + w + "×" + h + " vượt 512 điểm mỗi chiều"); return; }
    var c = document.createElement("canvas"); c.width = w; c.height = h;
    var x = c.getContext && c.getContext("2d");
    if (!x || !c.toBlob) { cb(null, "Trình duyệt không tạo được PNG"); return; }
    var d = x.createImageData(w, h), r, k, v;
    for (r = 0; r < h; r++) { for (k = 0; k < w; k++) { v = grid[r][k] ? 0 : 255; var o = (r * w + k) * 4; d.data[o] = v; d.data[o + 1] = v; d.data[o + 2] = v; d.data[o + 3] = 255; } }
    x.putImageData(d, 0, 0);
    c.toBlob(function (b) { cb(b, b ? null : "Không tạo được PNG"); }, "image/png");
  }
  function updPngCode() { $("pngCode").value = applyTpl($("pngTpl").value, { "$imgFileBaseName": pngBaseRaw() || "matrix_<thời_gian>" }); }
  // R28-08: tên trong ô đổi trong lúc mã hoá/tải lên -> thông báo nêu rõ tệp ĐÃ lưu; mã PNG bên dưới luôn theo ô tên.
  function pngNote(base) { return pngBaseRaw() === base ? "" : " (ô tên đã đổi — mã PNG bên dưới theo tên mới)"; }
  function pngDownload() {
    var base = pngBase();
    if (!pngNameOK(base)) { setMsg("pngMsg", PNG_NAME_ERR, "err"); return; }
    glyphPng(function (b, err) {
      if (!b) { setMsg("pngMsg", err, "err"); return; }
      var a = document.createElement("a"), u = URL.createObjectURL(b);
      a.href = u; a.download = base + ".png";
      document.body.appendChild(a); a.click(); document.body.removeChild(a);
      setTimeout(function () { URL.revokeObjectURL(u); }, 1000);
      setMsg("pngMsg", "Đã tải " + base + ".png" + pngNote(base), "ok");
    });
  }
  function pngSave() {
    if (pngBusy) { return; }
    var base = pngBase();
    if (!pngNameOK(base)) { setMsg("pngMsg", PNG_NAME_ERR, "err"); return; }
    var tok = adminToken("pngMsg");
    if (!tok) { return; }
    pngBusy = true; $("pngSave").disabled = true; setMsg("pngMsg", "Đang lưu…");
    function fin(text, cls) { pngBusy = false; $("pngSave").disabled = false; setMsg("pngMsg", text, cls); }
    glyphPng(function (b, err) {
      if (!b) { fin(err, "err"); return; }
      var path = "res/" + base + ".png";
      putToDevice(tok, path, b, "image/png", function (text, cls) {
        fin(text === null ? "Đã lưu " + path + pngNote(base) : text, cls);
      });
    });
  }
  // ---- mã mẫu ----
  var tpls = null, tplCur = "tpl1";
  function tplVars() {
    var v = {}, k, a = rectVars("$shiftRect", sel), b = rectVars("$metaRect", meta);
    for (k in a) { v[k] = a[k]; }
    for (k in b) { v[k] = b[k]; }
    v["$colorRange"] = parseRanges($("ranges").value).ranges.map(function (r) { return r.text; }).join(",");
    var ml = lazy(function () { return list.map(function (it) { return it.line; }).join("\n"); });
    v["$matrixList"] = ml;
    v["$matrix"] = $("line").value.trim();
    v["$word"] = $("word").value.trim();
    v["$lua:word"] = luaQ(v["$word"]); v["$lua:matrix"] = luaQ(v["$matrix"]); v["$lua:colorRange"] = luaQ(v["$colorRange"]);
    v["$lua:matrixList"] = lazy(function () { return luaLong(ml.get()); });
    return v;
  }
  // R28-04: biến có trong mẫu mà giá trị rỗng -> mã chạy sẽ lỗi; báo rõ (vẫn sinh để người dùng thấy).
  var TPL_NEED = [["$colorRange", "$lua:colorRange", "dải màu hợp lệ"], ["$word", "$lua:word", "chữ"],
                  ["$matrix", "$lua:matrix", "dòng mẫu đang soạn"], ["$matrixList", "$lua:matrixList", "danh sách mẫu"]];
  function tplMissing(used) {
    return TPL_NEED.filter(function (n) {
      return (used[n[0]] || used[n[1]]) && (n[0] === "$matrixList" ? !list.length : !(n[0] === "$colorRange"
        ? parseRanges($("ranges").value).ranges.length : $(n[0] === "$word" ? "word" : "line").value.trim()));
    }).map(function (n) { return n[2]; });
  }
  function saveTpls() {
    if (!lsSet("moc_md_tpl", tplStore(tpls))) { setMsg("tplMsg", "Không lưu được mẫu vào bộ nhớ trình duyệt (đầy hoặc bị chặn)", "err"); return false; }
    return true;
  }
  function showTpl() {
    var sl = $("tplSel");
    while (sl.firstChild) { sl.removeChild(sl.firstChild); }
    TPL_KEYS.forEach(function (k, i) { var o = document.createElement("option"); o.value = k; o.textContent = (i + 1) + ". " + tpls[k].name; sl.appendChild(o); });
    sl.value = tplCur;
    $("tplName").value = tpls[tplCur].name; $("tplCode").value = tpls[tplCur].code;
  }
  // Trả { ok, note }: ok = đã sinh; note = cảnh báo thiếu đầu vào ("" nếu đủ).
  function genTpl() {
    var r = expandTpl($("tplCode").value, tplVars(), TPL_OUT_MAX);
    if (r.out === null) {
      $("tplOut").value = "";
      setMsg("tplMsg", "Mã sinh ra vượt 128 Mi ký tự — chưa sinh (mẫu lặp biến danh sách quá nhiều lần?)", "err");
      return { ok: false, note: "" };
    }
    $("tplOut").value = r.out;
    var miss = tplMissing(r.used), note = miss.length ? "thiếu " + miss.join(", ") + " — mã sẽ lỗi khi chạy" : "";
    setMsg("tplMsg", "Đã sinh mã từ mẫu " + tpls[tplCur].name + (note ? " — " + note : ""), note ? "warn" : "ok");
    return { ok: true, note: note };
  }

  // ---- sự kiện ----
  $("file").addEventListener("change", function () { var f = $("file").files && $("file").files[0]; if (f) { loadBlob(f); } });
  $("urlBtn").addEventListener("click", function () {
    var u = $("url").value.trim();
    if (!/^https?:\/\//i.test(u)) { setMsg("imgMsg", "Địa chỉ phải bắt đầu bằng http:// hoặc https://", "err"); return; }
    if (OWN && u.indexOf(OWN + "/") === 0) { loadOwn(u); } else { loadURL(u, false); }
  });
  var OWN = typeof location === "object" && location && location.origin || "";
  if (OWN && !$("url").value) { $("url").value = OWN + "/snapshot?ext=png"; }
  document.addEventListener("paste", function (ev) {
    var a = document.activeElement;
    if (a && (a.tagName === "INPUT" || a.tagName === "TEXTAREA")) { return; }
    var items = (ev.clipboardData && ev.clipboardData.items) || [];
    for (var i = 0; i < items.length; i++) {
      if (String(items[i].type).indexOf("image") === 0) {
        var b = items[i].getAsFile();
        if (!b) { continue; }
        ev.preventDefault();
        if (img && !window.confirm("Thay ảnh hiện tại bằng ảnh vừa dán?")) { return; }
        loadBlob(b); return;
      }
    }
  });
  function rotate(cw) {
    if (!img) { setMsg("imgMsg", "Chưa có ảnh", "err"); return; }
    var r = rotatePx(img, cw);
    setImage(r.w, r.h, r.px);
  }
  function flip(across) {
    if (!img) { setMsg("imgMsg", "Chưa có ảnh", "err"); return; }
    var r = flipPx(img, across);
    setImage(r.w, r.h, r.px);
  }
  $("flipH").addEventListener("click", function () { flip(true); });
  $("flipV").addEventListener("click", function () { flip(false); });
  $("rotL").addEventListener("click", function () { rotate(false); });
  $("rotR").addEventListener("click", function () { rotate(true); });
  $("zoom").addEventListener("change", applyZoom);
  $("bin").addEventListener("change", drawView);
  $("mode").addEventListener("change", function () { $("cv").style.touchAction = $("mode").value === "pan" ? "auto" : "none"; });
  $("ranges").addEventListener("input", function () { clearTimeout(rangeTimer); rangeTimer = setTimeout(recompute, 250); });
  $("undo").addEventListener("click", function () {
    if (!hist.length) { return; }
    clearTimeout(rangeTimer);
    $("ranges").value = hist.pop(); applied = null; recompute();
  });
  var cv0 = $("cv");
  // R29-02/03/04: mỗi thao tác có CHỦ — kéo: drag.id (một con trỏ, kèm loại drag.t); véo: đúng hai ngón pinch.a + pinch.b.
  // touches chỉ giữ vị trí ngón đang tham gia. Ngón thứ ba / con trỏ khác loại giữa lúc thao tác: bỏ qua. Di chuyển / nhấc /
  // huỷ nghe ở window (vẫn nhận khi không bắt được con trỏ hoặc nhấc ngoài ảnh). Thao tác mất tín hiệu kết thúc được dọn
  // khi con trỏ CHÍNH cùng loại chạm lại, khi cửa sổ mất tiêu điểm / bị ẩn, hoặc khi đổi ảnh.
  function tpos(ev) { return { x: ev.clientX, y: ev.clientY }; }
  function tdist() { var a = touches[pinch.a], b = touches[pinch.b]; return Math.hypot(a.x - b.x, a.y - b.y); }
  function tmid() { var a = touches[pinch.a], b = touches[pinch.b]; return { x: (a.x + b.x) / 2, y: (a.y + b.y) / 2 }; }
  function inPinch(id) { return !!pinch && (id === pinch.a || id === pinch.b); }
  // Huỷ lần kéo đang dở: vùng chọn / vùng tìm (cả ô số) về như trước khi kéo (không xử lý vùng dở).
  function abortDrag() {
    var d = drag;
    drag = null;
    if (d && d.m === "sel") { sel = d.sel0; showSel(); if (d.reproc && sel && fromSel) { process(); } }
    if (d && d.m === "meta") { meta = d.meta0; showMeta(); }
  }
  function endGesture() { abortDrag(); pinch = null; touches = {}; }
  function capture(id) { try { cv0.setPointerCapture(id); } catch (e) { /* không hỗ trợ / không bắt được: window vẫn nhận */ } }
  // Thao tác cùng loại còn treo (mất tín hiệu nhấc): con trỏ CHÍNH mới nhấn ở BẤT KỲ đâu trên trang -> dọn (pha bắt của
  // window chạy TRƯỚC canvas — R30-01: nhấn vào ô khác rồi nhả không còn "thả" hộ lần kéo cũ).
  window.addEventListener("pointerdown", function (ev) {
    var t = ev.pointerType || "mouse", gt = pinch ? "touch" : drag ? drag.t : null;
    if (gt === t && (t !== "touch" || ev.isPrimary === true)) { endGesture(); }
  }, true);
  cv0.addEventListener("pointerdown", function (ev) {
    if (!img) { return; }
    var t = ev.pointerType || "mouse", gt = pinch ? "touch" : drag ? drag.t : null;
    if (gt) {
      if (gt === "touch" && t === "touch" && !pinch && $("mode").value !== "pan") {   // ngón thứ hai: véo, bỏ lần kéo
        if (ev.preventDefault) { ev.preventDefault(); }
        var a = drag.id;
        abortDrag();
        touches[ev.pointerId] = tpos(ev);
        pinch = { a: a, b: ev.pointerId, d0: 1, s0: scale };
        pinch.d0 = Math.max(1, tdist());
        capture(ev.pointerId);
      }
      return;
    }
    var p = imgPt(ev);
    showPix(p); drawLoupe(p);         // chạm (không có pointermove) cũng hiện màu điểm + kính lúp
    if ($("mode").value === "pan") { return; }
    if (t !== "touch" && ev.button > 0) { return; }     // R31-01: chỉ nút CHÍNH (chuột trái / đầu bút) bắt đầu kéo; nút phải / nút thân bút: bỏ qua
    if (ev.preventDefault) { ev.preventDefault(); }
    capture(ev.pointerId);
    touches = {};
    if (t === "touch") { touches[ev.pointerId] = tpos(ev); }
    drag = { m: $("mode").value, p: p, sel0: sel, meta0: meta, id: ev.pointerId, t: t };
  });
  // Rê chuột / chạm khi KHÔNG có thao tác: hiện màu điểm + kính lúp.
  cv0.addEventListener("pointermove", function (ev) {
    if (!img || drag || pinch) { return; }
    var p = imgPt(ev);
    showPix(p); drawLoupe(p);
  });
  window.addEventListener("pointermove", function (ev) {
    if (pinch) {
      if (!inPinch(ev.pointerId)) { return; }
      touches[ev.pointerId] = tpos(ev);
      var m = tmid();
      pinchZoom = true;
      try { zoomAt(pinch.s0 * tdist() / pinch.d0, m.x, m.y); } finally { pinchZoom = false; }
      return;
    }
    if (!drag || ev.pointerId !== drag.id) { return; }
    if (drag.t !== "touch" && ev.buttons === 0) { abortDrag(); touches = {}; return; }   // R30-01: đã nhả nút mà mất pointerup
    if (drag.t === "touch") { touches[ev.pointerId] = tpos(ev); }
    var p = imgPt(ev);
    showPix(p);
    drawLoupe(p);
    if (drag.m === "sel") { sel = rectOf(drag.p, p); showSel(); }
    if (drag.m === "meta") { meta = rectOf(drag.p, p); showMeta(); }
  });
  window.addEventListener("pointerup", function (ev) {
    if (pinch) { if (inPinch(ev.pointerId)) { pinch = null; touches = {}; } return; }   // nhấc một ngón véo: hết véo
    if (!drag || ev.pointerId !== drag.id) { return; }
    var d = drag, p = imgPt(ev);
    drag = null; touches = {};
    showPix(p);
    if (d.m === "pick") { addColor(p); showPix(p); return; }
    if (d.m === "meta") { setMeta(rectOf(d.p, p)); return; }
    setSel(rectOf(d.p, p));
  });
  window.addEventListener("pointercancel", function (ev) {
    if (pinch) { if (inPinch(ev.pointerId)) { pinch = null; touches = {}; } return; }
    if (drag && ev.pointerId === drag.id) { abortDrag(); touches = {}; }
  });
  window.addEventListener("blur", endGesture);
  document.addEventListener("visibilitychange", function () { if (document.hidden) { endGesture(); } });
  // Bánh xe trên ảnh: phóng quanh con trỏ (như gốc); giữ Shift = cuộn bình thường của trình duyệt.
  $("view").addEventListener("wheel", function (ev) {
    if (!img || ev.shiftKey || !ev.deltaY) { return; }
    if (ev.preventDefault) { ev.preventDefault(); }
    zoomAt(scale * (ev.deltaY < 0 ? 1.1 : 0.9), ev.clientX, ev.clientY);
  }, { passive: false });
  // R29-07: ô trống (hoặc số dở — trình duyệt trả "") -> báo lỗi, giữ vùng cũ; Number("") = 0 không được dùng.
  function applyRect(ids, set) {
    if (!img) { setMsg("selMsg", "Chưa có ảnh", "err"); return; }
    var v = ids.map(function (id) { var t = String($(id).value).trim(); return t === "" ? NaN : Number(t); });
    if (v.some(function (n) { return n !== n; })) { setMsg("selMsg", "Nhập đủ 4 số nguyên: X, Y, Rộng, Cao", "err"); return; }
    set({ x: v[0], y: v[1], w: v[2], h: v[3] });
  }
  $("metaApply").addEventListener("click", function () { applyRect(["mx", "my", "mw", "mh"], setMeta); });
  $("selApply").addEventListener("click", function () { applyRect(["sx", "sy", "sw", "sh"], function (r) { setSel(r); }); });
  $("zoomOut").addEventListener("click", function () { zoomStep(0.9); });
  $("zoomIn").addEventListener("click", function () { zoomStep(1.1); });
  $("fit").addEventListener("click", fit);
  $("split").addEventListener("click", doSplit);
  $("bitCv").addEventListener("click", toggleCell);
  ["word", "left", "right"].forEach(function (id) { $(id).addEventListener("input", renderGlyph); });
  $("add").addEventListener("click", addItem);
  $("newItem").addEventListener("click", function () { cur = -1; renderList(); renderGlyph(); });
  $("copyLine").addEventListener("click", function () { copyText($("line").value, "glyphMsg"); });
  $("copyAll").addEventListener("click", function () { copyText(allText(), "listMsg"); });
  $("clear").addEventListener("click", function () {
    // R27-02: danh sách rỗng mà đang đọc tệp -> vẫn huỷ lần đọc (không để kết quả về sau đổ vào danh sách)
    if (!list.length) { if (cancelImport()) { setMsg("impMsg", "Đã huỷ nhập tệp đang đọc"); $("impFile").value = ""; } return; }
    if (!window.confirm("Xoá toàn bộ " + list.length + " mẫu trong danh sách?")) { return; }
    if (cancelImport()) { setMsg("impMsg", "Đã huỷ nhập tệp đang đọc"); $("impFile").value = ""; }
    list = []; cur = -1; renderList(); renderGlyph(); setMsg("listMsg", "Đã xoá danh sách");
  });
  $("dl").addEventListener("click", download);
  $("save").addEventListener("click", saveDevice);
  // R26-08: mỗi lần nhập có "thế hệ" — chọn tệp khác / nhập từ ô dán / xoá danh sách huỷ lần đọc tệp đang chờ; kết quả
  // đọc cũ về muộn bị bỏ (không đụng danh sách, không xoá ô chọn tệp của lần mới).
  var impSeq = 0, impRd = null;
  function cancelImport() {
    impSeq++;
    if (!impRd) { return false; }
    try { impRd.abort(); } catch (e) { /* đã xong */ }
    impRd = null; return true;
  }
  $("impBtn").addEventListener("click", function () {
    cancelImport();
    if (importText($("imp").value, "impMsg")) { $("imp").value = ""; }
  });
  $("impFile").addEventListener("change", function () {
    var inp = $("impFile"), f = inp.files && inp.files[0];
    cancelImport();
    if (!f) { return; }
    if (f.size > MAXIMPORT) { setMsg("impMsg", "Tệp quá lớn (> 64 MiB) — chưa nhập gì", "err"); inp.value = ""; return; }
    var my = impSeq, rd = new FileReader();
    impRd = rd;
    setMsg("impMsg", "Đang đọc tệp…");
    rd.onload = function () { if (my !== impSeq) { return; } impRd = null; importText(String(rd.result), "impMsg"); inp.value = ""; };
    rd.onerror = function () { if (my !== impSeq) { return; } impRd = null; setMsg("impMsg", "Không đọc được tệp", "err"); inp.value = ""; };
    rd.readAsText(f);
  });
  window.addEventListener("resize", function () { if ($("zoom").value === "fit") { applyZoom(); } });
  $("metaAll").addEventListener("click", function () { if (img) { setMeta({ x: 0, y: 0, w: img.w, h: img.h }); } else { setMsg("selMsg", "Chưa có ảnh", "err"); } });
  $("metaClear").addEventListener("click", function () { meta = null; showMeta(); });
  $("loupeOn").addEventListener("change", function () { if ($("loupeOn").checked) { $("loupe").classList.remove("hidden"); } else { $("loupe").classList.add("hidden"); } });
  $("pngDl").addEventListener("click", pngDownload);
  $("pngSave").addEventListener("click", pngSave);
  $("pngName").addEventListener("input", updPngCode);
  $("pngTpl").addEventListener("input", function () {
    if ($("pngTpl").value.length > TPL_CODE_MAX) { setMsg("pngMsg", "Mẫu quá dài", "err"); return; }
    updPngCode();
    if (!lsSet("moc_md_png_tpl", $("pngTpl").value)) { setMsg("pngMsg", "Không lưu được mẫu PNG vào bộ nhớ trình duyệt (đầy hoặc bị chặn)", "err"); }   // R28-10
  });
  // R28-11: bản nháp mã quá dài (chưa lưu) không bị thay âm thầm — đổi tên chỉ sửa nhãn; đổi ô / về mặc định hỏi trước.
  var tplDraftBad = false;
  $("tplSel").addEventListener("change", function () {
    var k = $("tplSel").value;
    if (TPL_KEYS.indexOf(k) < 0) { $("tplSel").value = tplCur; return; }
    if (tplDraftBad && !window.confirm("Bỏ bản nháp mã quá dài (chưa lưu) của mẫu \"" + tpls[tplCur].name + "\"?")) { $("tplSel").value = tplCur; return; }
    tplDraftBad = false; tplCur = k; showTpl(); genTpl();
  });
  $("tplName").addEventListener("input", function () {
    var t = $("tplName").value, o = $("tplSel").children[TPL_KEYS.indexOf(tplCur)];
    if (!tplNameOK(t)) { setMsg("tplMsg", "Tên mẫu 1..40 ký tự", "err"); return; }
    tpls[tplCur].name = t; saveTpls();
    if (o) { o.textContent = (TPL_KEYS.indexOf(tplCur) + 1) + ". " + t; }
  });
  $("tplCode").addEventListener("input", function () {
    if (!tplCodeOK($("tplCode").value)) { tplDraftBad = true; setMsg("tplMsg", "Mẫu quá dài (> 65536 ký tự) — chưa lưu", "err"); return; }
    tplDraftBad = false; tpls[tplCur].code = $("tplCode").value; saveTpls();
  });
  $("tplReset").addEventListener("click", function () {
    if (!window.confirm("Đưa mẫu \"" + tpls[tplCur].name + "\" về mặc định?")) { return; }
    tplDraftBad = false;
    tpls[tplCur] = { name: TPL_DEFAULT[tplCur].name, code: TPL_DEFAULT[tplCur].code };
    var saved = saveTpls(); showTpl(); genTpl();
    if (!saved) { setMsg("tplMsg", "Đã đưa về mặc định nhưng KHÔNG lưu được vào bộ nhớ trình duyệt (đầy hoặc bị chặn) — tải lại trang sẽ về mẫu cũ", "err"); }   // R29-10
  });
  $("tplGen").addEventListener("click", genTpl);
  // R28-03: sao chép LUÔN sinh lại từ trạng thái hiện tại (không chép mã cũ)
  $("tplCopy").addEventListener("click", function () { var g = genTpl(); if (g.ok) { copyText($("tplOut").value, "tplMsg", g.note); } });

  // ---- khởi động: khôi phục dải màu/dung sai/danh sách (dòng hỏng trong bộ nhớ trình duyệt bị bỏ + báo) ----
  var lt = loadTpls(lsGet("moc_md_tpl"));
  tpls = lt.tpls; showTpl();
  if (lt.mig && !lt.bad) { saveTpls(); }       // R29-01: ghi lại dạng mới (thưa) — ô mã cũ không còn trong bộ nhớ
  if (lt.bad) { setMsg("tplMsg", "Bỏ " + lt.bad + " mẫu hỏng trong bộ nhớ trình duyệt (dùng mẫu mặc định)", "err"); }
  var savedPngTpl = lsGet("moc_md_png_tpl");
  $("pngTpl").value = typeof savedPngTpl === "string" && savedPngTpl.length <= TPL_CODE_MAX ? savedPngTpl : PNG_TPL_DEFAULT;
  updPngCode();
  var savedTol = lsGet("moc_md_tol");
  if (savedTol && /^[0-9A-Fa-f]{6}$/.test(savedTol)) { $("tol").value = savedTol; }
  $("tol").addEventListener("change", function () { lsSet("moc_md_tol", $("tol").value.trim()); });
  $("ranges").value = lsGet("moc_md_ranges") || "";
  attachUI();
  recompute();
  // R26-04: mục hợp lệ đều được khôi phục (kể cả cùng hình) — chỉ bỏ mục HỎNG và phần vượt trần matrix_dict.
  var stored = null, dropped = 0, over = 0, rc = 0, stale = lsGet("moc_md_stale") === "1";
  try { stored = JSON.parse(lsGet("moc_md_list") || "[]"); } catch (e) { stored = null; }
  if (Array.isArray(stored)) {
    stored.forEach(function (t) {
      var p = typeof t === "string" ? parseHead(t) : { err: "x" };
      if (p.err) { dropped++; return; }
      if (list.length >= MAXG || rc + p.w * p.h > MAXCELLS) { over++; return; }
      rc += p.w * p.h; list.push(itemOf(t, p));
    });
  } else if (stored === null) { dropped = 1; }
  renderList(); renderGlyph();
  if (dropped || over) {
    setMsg("listMsg", (dropped ? "Bỏ " + dropped + " mục hỏng" : "") + (dropped && over ? ", " : "")
           + (over ? "Bỏ " + over + " mục vượt trần matrix_dict" : "") + " trong bộ nhớ trình duyệt", "err");
  }
  if (stale) { setMsg("persistMsg", "Lần lưu trước vào bộ nhớ trình duyệt đã thất bại — danh sách khôi phục có thể CŨ hơn lần sửa cuối", "err"); }

  window.MocMD = { parseRange: parseRange, parseRanges: parseRanges, mask: mask, cut: cut, trim: trim, split: split,
                   edgeWhite: edgeWhite, content: content, bits: bits, ones: ones, makeLine: makeLine, parse: parse,
                   normLine: normLine, normBits: normBits, utf8len: utf8len, parseHead: parseHead, gridOf: gridOf, rotatePx: rotatePx, flipPx: flipPx, setImage: setImage,
                   putToDevice: putToDevice, moveInList: moveInList, moveRange: moveRange, rangeMenu: rangeMenu, listMenu: listMenu, selItems: selItems, metaItems: metaItems, applyTpl: applyTpl, expandTpl: expandTpl, luaQ: luaQ, luaLong: luaLong, lazy: lazy, rectVars: rectVars, loadTpls: loadTpls, tplStore: tplStore,
                   tplVars: function () { return tplVars(); },
                   state: function () { return { img: img, sel: sel, grid: grid, list: list, cur: cur, msk: msk, meta: meta, tplCur: tplCur, tpls: tpls, scale: scale, pinch: pinch, drag: drag, touches: touches }; } };
});
</script>
</body>
</html>
"""#
}
