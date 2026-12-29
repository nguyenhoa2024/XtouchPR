import Foundation

// Trang điều khiển phục vụ tại "/". Tĩnh, tự chứa, KHÔNG tải tài nguyên ngoài (an toàn + chạy offline LAN).
// JS gọi /api/* với token Bearer lưu trong sessionStorage. Dùng raw string để không bị Swift xử lý escape.
enum WebControlPage {
    static let html = #"""
<!DOCTYPE html>
<html lang="vi">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>XtouchPR • Web Control</title>
<style>
  body { font-family: -apple-system, system-ui, sans-serif; margin: 0; padding: 16px; max-width: 760px; margin: 0 auto; }
  h1 { font-size: 1.3rem; }
  section { border: 1px solid rgba(128,128,128,.3); border-radius: 12px; padding: 12px 16px; margin: 12px 0; }
  input, textarea, button { font: inherit; }
  input, textarea { width: 100%; box-sizing: border-box; padding: 8px; border-radius: 8px;
    border: 1px solid rgba(128,128,128,.4); background: transparent; color: inherit; }
  textarea { min-height: 160px; font-family: ui-monospace, monospace; }
  button { padding: 8px 16px; border-radius: 8px; border: 0; background: var(--tint); color: #fff; cursor: pointer; }
  button.secondary { background: rgba(128,128,128,.25); color: inherit; }
  button:disabled { opacity: .5; cursor: not-allowed; }
  .row { display: flex; gap: 8px; align-items: center; flex-wrap: wrap; }
  .muted { opacity: .7; font-size: .9rem; }
  .err { color: #ff453a; }
  .ok { color: #30d158; }
  .hidden { display: none; }
  dl { display: grid; grid-template-columns: auto 1fr; gap: 4px 12px; margin: 0; }
  dt { opacity: .7; } dd { margin: 0; text-align: right; font-variant-numeric: tabular-nums; }
  select { font: inherit; padding: 8px; border-radius: 8px; min-width: 12rem; flex: 1;
    border: 1px solid rgba(128,128,128,.4); background: transparent; color: inherit; }
  pre { max-height: 360px; overflow: auto; white-space: pre-wrap; word-break: break-word; margin: 8px 0 0;
    font-family: ui-monospace, monospace; font-size: .85rem; }
  /* Khung soạn kiểu script_edit gốc (CodeMirror: lineNumbers, lineWrapping:false, matchBrackets, styleActiveLine,
     highlightSelectionMatches, tabSize 4) — TỰ VIẾT: <textarea> THẬT ở trên cùng (gõ/chọn/hoàn tác/cuộn của trình duyệt,
     chữ trong suốt khi tô màu) phủ lên: vạch dòng hiện tại, cột số dòng, lớp <pre> tô màu — cùng phông/cỡ/dòng/lề trên,
     không ngắt dòng, cuộn theo textarea. Không chữ đậm/nghiêng (đổi bề rộng ký tự). Cỡ chữ ≥ 16px: Safari iOS không phóng to khi gõ. */
  .code { position: relative; margin-top: 8px; border: 1px solid rgba(128,128,128,.4); border-radius: 8px; overflow: hidden; }
  .code > pre, .code > textarea, .code > .gut, .code > .probe { margin: 0; box-sizing: border-box; border: 0; border-radius: 0;
    padding: 8px 8px 8px 6px; font-family: ui-monospace, monospace; font-size: max(16px, 1rem); font-weight: normal; font-style: normal;
    line-height: 1.45; letter-spacing: normal; tab-size: 4; -moz-tab-size: 4; white-space: pre; overflow-wrap: normal;
    word-break: normal; }
  /* Cột số dòng là cột RIÊNG bên trái (textarea + lớp phủ bắt đầu sau cột): chữ cuộn ngang bị cắt ở mép, không chồng số. */
  .code > textarea { display: block; position: relative; margin-left: 1.62em; width: calc(100% - 1.62em); height: 60vh;
    min-height: 240px; max-height: none; background: transparent; overflow: auto; resize: vertical; }
  .code > pre { position: absolute; top: 0; left: 1.62em; right: 0; bottom: 0; max-height: none; overflow: hidden;
    padding-right: 48px; padding-bottom: 48px; pointer-events: none; color: inherit; }
  .code > .gut { position: absolute; top: 0; left: 0; bottom: 0; width: 1.62em; overflow: hidden; text-align: right;
    padding-left: 0; padding-right: .3em; padding-bottom: 48px; opacity: .45; pointer-events: none;
    font-variant-numeric: tabular-nums; }
  .code > .gut > div { position: relative; }
  .code > .al { position: absolute; left: 1.62em; right: 0; top: 8px; height: 1.45em; pointer-events: none;
    background: rgba(128,128,128,.13); }
  .code > .probe { position: absolute; top: 0; left: 0; padding: 0; visibility: hidden; pointer-events: none; }
  .code.hl > textarea { color: transparent; -webkit-text-fill-color: transparent; caret-color: var(--tint); }
  .code:not(.hl) > pre { visibility: hidden; }
  .hw { background: rgba(255,214,10,.38); border-radius: 2px; }
  .hk { color: #c25ee8; } .hs { color: #e8890c; } .hc { color: #8e8e93; } .hn { color: #1e9bd7; }
  .hm { background: rgba(0,150,150,.35); border-radius: 2px; } .hb { background: rgba(255,69,58,.45); border-radius: 2px; }
/*THEME*/
</style>
<!--UI-->
</head>
<body class="cols">
<!--NAV-->
<h1>XtouchPR • Web Control</h1>
<p class="muted">Kết nối trong mạng nội bộ. Truyền tải HTTP thường — chỉ dùng trên mạng tin cậy.</p>

<section id="loginBox">
  <h2>Đăng nhập</h2>
  <div class="row">
    <input aria-label="Mật khẩu" id="pw" type="password" placeholder="Mật khẩu" autocomplete="current-password">
  </div>
  <div class="row" style="margin-top:8px">
    <button id="loginBtn">Đăng nhập</button>
    <span role="status" id="loginMsg" class="muted"></span>
  </div>
  <p id="logoutNote" class="err hidden" role="alert">Đã đăng xuất ở trang này, nhưng máy chưa xác nhận. <button type="button" id="logoutRetry" class="secondary">Thử lại</button></p>
</section>

<section id="panel" class="hidden half">
  <div class="row" style="justify-content: space-between">
    <h2 style="margin:0">Trạng thái</h2>
    <div class="row">
      <span id="roleTag" class="muted"></span>
      <button class="secondary" id="logoutBtn">Đăng xuất</button>
    </div>
  </div>
  <dl id="statusList"></dl>
  <div class="row" style="margin-top:8px">
    <button class="secondary" id="refreshBtn">Làm mới</button>
    <button class="secondary" id="stopBtn">Dừng engine</button>
    <button class="secondary" id="pauseBtn">Tạm dừng</button>
    <span role="status" id="statusMsg" class="muted"></span>
  </div>
</section>

<section id="runBox" class="hidden half">
  <h2>Chạy script Lua</h2>
  <textarea aria-label="Script Lua" id="script" placeholder="sys.log('xin chào từ web')"></textarea>
  <div class="row" style="margin-top:8px">
    <button id="runBtn">Chạy</button>
    <span role="status" id="runMsg" class="muted"></span>
  </div>
</section>

<section id="scriptBox" class="hidden">
  <h2>Chọn script</h2>
  <p class="muted">Script trong <code>lua/scripts</code> và thư mục con (như trang script_choose / script_edit gốc). Quản trị viên có thể kéo thả tệp .lua vào khung này để tải lên thư mục đang mở.</p>
  <div class="row">
    <span class="muted">Thư mục: <code id="scriptDir">lua/scripts</code></span>
    <button class="secondary" id="scriptUp">Lên</button>
    <button class="secondary" id="scriptMkdir">Thư mục mới…</button>
  </div>
  <div class="row" style="margin-top:8px">
    <select aria-label="Script trong lua/scripts" id="scriptSel"></select>
    <button class="secondary" id="scriptReload">Tải danh sách</button>
  </div>
  <div class="row" style="margin-top:8px">
    <button id="scriptPick">Chọn</button>
    <button id="scriptRun">Chạy script đã chọn</button>
    <span role="status" id="scriptMsg" class="muted"></span>
  </div>
  <div class="row" style="margin-top:8px">
    <button class="secondary" id="scriptOpen">Mở</button>
    <button class="secondary" id="scriptNew">Mới…</button>
    <button class="secondary" id="scriptRename">Đổi tên…</button>
    <button class="secondary" id="scriptDelete">Xoá</button>
    <button class="secondary" id="scriptUpload">Tải lên…</button>
    <input type="file" id="upFile" class="hidden" accept=".lua,.xxt,.xpp" multiple aria-label="Tệp script để tải lên">
  </div>
  <p class="muted">Đang chọn: <span id="scriptCur">—</span></p>
  <div id="editBox" class="hidden">
    <div class="row" style="justify-content: space-between">
      <strong id="editName"></strong>
      <div class="row">
        <button class="secondary" id="editCheck">Kiểm cú pháp</button>
        <button class="secondary" id="editRun">Chạy</button>
        <button id="editSave">Lưu</button>
        <button class="secondary" id="editClose">Đóng</button>
      </div>
    </div>
    <div class="code hl" id="editWrap">
      <div class="al" aria-hidden="true" id="editAl"></div>
      <div class="gut" aria-hidden="true" id="editGutBox"><div id="editGut">1</div></div>
      <div class="probe" aria-hidden="true" id="editProbe"></div>
      <pre aria-hidden="true" id="editHi"></pre>
      <textarea aria-label="Nội dung script" id="editText" spellcheck="false" autocapitalize="off" autocomplete="off" autocorrect="off" wrap="off"></textarea>
    </div>
    <label class="row muted"><input type="checkbox" id="editHiOn" checked style="width:auto"> Tô màu cú pháp, khớp ngoặc, từ trùng</label>
    <span role="status" id="editMsg" class="muted"></span>
  </div>
</section>

<section id="confBox" class="hidden half">
  <h2>Tuỳ chọn</h2>
  <p class="muted">Như trang user_conf gốc. Mục bị mờ cần jailbreak (tiêm plugin) hoặc dịch vụ nền — không áp dụng trên iOS thường; chỉ quản trị viên được đổi.</p>
  <div id="confList">
    <label class="row"><input type="checkbox" id="conf_no_idle" style="width:auto" disabled> Giữ màn hình sáng (chỉ khi XtouchPR mở ở foreground)</label>
    <label class="row"><input type="checkbox" id="conf_script_on_daemon" style="width:auto" disabled> Tự chạy lại script cuối khi dịch vụ gặp sự cố</label>
    <label class="row"><input type="checkbox" id="conf_script_end_hint" style="width:auto" disabled> Thông báo khi script kết thúc</label>
    <label class="row"><input type="checkbox" id="conf_use_classic_control_alert" style="width:auto" disabled> Hộp thoại điều khiển kiểu cổ điển</label>
    <label class="row"><input type="checkbox" id="conf_no_nosim_alert" style="width:auto" disabled> Chặn hộp thoại “Không có SIM”</label>
    <label class="row"><input type="checkbox" id="conf_no_nosim_statusbar" style="width:auto" disabled> Ẩn chữ “Không có SIM” trên thanh trạng thái</label>
    <label class="row"><input type="checkbox" id="conf_no_low_power_alert" style="width:auto" disabled> Chặn âm báo và hộp thoại pin yếu</label>
    <label class="row"><input type="checkbox" id="conf_no_need_pushid_alert" style="width:auto" disabled> Chặn hộp thoại kết nối iTunes qua thông báo đẩy</label>
    <label class="row"><input type="checkbox" id="conf_show_user_touch_pose" style="width:auto" disabled> Hiện điểm chạm của script (trong cửa sổ XtouchPR)</label>
    <label class="row"><input type="checkbox" id="conf_touchelf_httpd" style="width:auto" disabled> Cổng cho công cụ phát triển Touch Sprite</label>
    <label class="row"><input type="checkbox" id="conf_allow_cors" style="width:auto" disabled> Cho phép truy cập khác nguồn (CORS) tới giao diện điều khiển</label>
    <label class="row"><input type="checkbox" id="conf_launch_daemons" style="width:auto" disabled> Chạy script nền trong thư mục daemons khi dịch vụ khởi động</label>
  </div>
  <button class="secondary hidden" id="confRetry">Tải lại tuỳ chọn</button>
  <span role="status" id="confMsg" class="muted"></span>
</section>

<section id="logBox" class="hidden half">
  <h2>Nhật ký engine</h2>
  <div class="row">
    <button class="secondary" id="logReload">Làm mới</button>
    <button class="secondary" id="logClear">Xoá nhật ký</button>
    <label class="row muted"><input type="checkbox" id="logAuto" style="width:auto"> Trực tiếp</label>
    <span role="status" id="logMsg" class="muted"></span>
  </div>
  <pre id="logText" aria-label="Nhật ký engine" tabindex="0"></pre>
</section>

<section id="aboutBox">
  <h2>Giới thiệu</h2>
  <p>XtouchPR — giao diện Web Control<span id="aboutVer"></span></p>
  <p class="muted">Thư viện mã nguồn mở nhúng trong ứng dụng:</p>
  <ul id="aboutLibs">
    <li>Lua 5.4.7 — MIT</li>
    <li>LPeg 1.1.0 — MIT</li>
    <li>LPegLabel 1.6.1 — MIT</li>
    <li>minizip-ng 4.0.7 — Zlib</li>
    <li>quirc 1.2 — ISC</li>
    <li>Brotli 1.2.1 — MIT</li>
    <li>libwebp 1.3.2 — BSD-3-Clause</li>
    <li>PaddleOCR PP-OCRv5 — Apache-2.0</li>
    <li>ncnn 20260526 — BSD-3-Clause</li>
    <li>opencv-video 3.4.20 — BSD-3-Clause</li>
    <li>opencv-xfeatures2d 3.4.20 — BSD-3-Clause</li>
    <li>LuaSocket 3.1.0 — MIT</li>
    <li>lsqlite3 0.9.6 — MIT</li>
    <li>lua-iconv 7.1.0 — MIT</li>
    <li>libffi 3.5.2 — MIT</li>
    <li>cffi-lua 0.2.4 — MIT</li>
    <li>alien 0.7.1 — MIT</li>
    <li>lua-spawn b2f1629 — MIT</li>
    <li>luaposix 36.3 — MIT</li>
    <li>lunix 20230807 — MIT</li>
    <li>LuaFileSystem 1.8.0 — MIT</li>
    <li>lua-cjson 2.1.0.11 — MIT</li>
    <li>bit32 5.3.6 — MIT</li>
    <li>LuaPanda 3.3.1 — BSD-3-Clause</li>
    <li>copas 4.12.0 — MIT</li>
    <li>binaryheap 0.4 — MIT</li>
    <li>timerwheel 1.0.2 — MIT</li>
    <li>serpent 0.303 — MIT</li>
    <li>inspect.lua 3.1.3 — MIT</li>
    <li>SLAXML 0.8 — MIT</li>
    <li>lua-path 0.3.1 — MIT</li>
    <li>luamqtt 3.4.3 — MIT</li>
    <li>MobDebug 0.805 — MIT</li>
    <li>web-streams-polyfill 4.5.1 — MIT</li>
    <li>date 2.2.1 — MIT</li>
    <li>lua-websockets 2.2 — MIT</li>
    <li>lyaml 6.2.9 — MIT</li>
    <li>libyaml 0.2.7 — MIT</li>
    <li>lua-zlib 1.4 — MIT</li>
    <li>LuaSec 1.3.2 — MIT</li>
    <li>mbedTLS 3.6.8 — Apache-2.0</li>
    <li>libzip 1.12.1 — BSD-3-Clause</li>
    <li>lua-zip 0.2.0 — MIT</li>
    <li>lua-archive 0 — MIT</li>
    <li>jQuery 2.2.3 — MIT</li>
    <li>jquery-json 2.5.1 — MIT</li>
    <li>Tesseract 3.02.02 — Apache-2.0</li>
    <li>Leptonica 1.85.0 — BSD-2-Clause</li>
    <li>curl 8.24.0 — curl</li>
    <li>Lua-cURLv3 0.3.13 — MIT</li>
    <li>lua-openssl 0.11.1 — MIT</li>
    <li>OpenSSL 1.1.1w — OpenSSL</li>
    <li>libssh2 1.11.2_DEV — BSD-3-Clause</li>
    <li>OpenCV 4.10.0 — Apache-2.0</li>
    <li>onnxruntime 1.24.4 — MIT</li>
    <li>PaddleLite 2.14-rc — Apache-2.0</li>
  </ul>
  <p class="muted">Toàn văn giấy phép: trong ứng dụng, Cài đặt → Giấy phép thư viện.</p>
</section>

<script>
(function () {
  "use strict";
  // R27-05: sessionStorage có thể bị chặn (chính việc truy cập ném SecurityError, hoặc getItem/setItem/removeItem ném).
  // Mọi đọc/ghi/xoá qua ss() — bị chặn thì phiên chỉ sống trong trang này (không chia sẻ sang /matrix_dict).
  function ss(f) { try { var s = window.sessionStorage; return s ? f(s) : null; } catch (e) { return null; } }
  var token = ss(function (s) { return s.getItem("moc_token"); }) || "";
  var role = ss(function (s) { return s.getItem("moc_role"); }) || "";
  // Thế hệ phiên: tăng mỗi lần đăng nhập/đăng xuất. Kết quả của yêu cầu thuộc thế hệ cũ bị BỎ — kiểm ở MỌI điểm ghi
  // lên trang (kể cả sau khi đọc xong thân phản hồi), 401 muộn của phiên cũ không đăng xuất phiên mới.
  var gen = 0;
  var STALE = { stale: true };
  var paused = false;
  var loginBusy = false, loginSeq = 0;
  // Nhật ký: logSrc = thế hệ NGUỒN (tăng khi bật/tắt trực tiếp, đổi phiên) — ảnh chụp cũ không đè luồng mới.
  // logTimer = hỏi lại 2 s; stream = luồng đang mở ({ctl, reader}); streamRetry = hẹn nối lại.
  // logReq = ảnh chụp đang chờ ({src, c}); clearSeq tăng khi xoá nhật ký thành công — ảnh chụp chụp TRƯỚC lúc xoá bị bỏ.
  var logSrc = 0, logReq = null, clearSeq = 0, logTimer = null, stream = null, streamRetry = null;
  var logLines = [], LOG_MAX = 1000;   // trần tính theo DÒNG HIỂN THỊ (cả ảnh chụp lẫn luồng)
  var logNote = "";                    // lý do đang hỏi lại thay vì luồng (giữ hiển thị sau mỗi lần tải)
  var $ = function (id) { return document.getElementById(id); };

  function authHeaders(extra) {
    var h = extra || {};
    if (token) h["Authorization"] = "Bearer " + token;
    return h;
  }
  function setMsg(id, text, cls) { $(id).textContent = text; $(id).className = cls || "muted"; }

  // Gọi API trong phiên HIỆN TẠI: phản hồi về khi phiên đã đổi -> STALE; 401 -> hết phiên (một lần) rồi STALE.
  // json()/text() cũng kiểm lại thế hệ khi thân đọc xong.
  function api(url, opt) {
    var g = gen, o = opt || {};
    o.headers = authHeaders(o.headers);
    function same(v) { if (g !== gen) { throw STALE; } return v; }
    function sameErr(e) { if (g !== gen) { throw STALE; } throw e; }
    return fetch(url, o).then(function (r) {
      if (g !== gen) { throw STALE; }
      if (r.status === 401) { expired(); throw STALE; }
      return { status: r.status, ok: r.ok, body: r.body, header: function (n) { return r.headers && r.headers.get ? r.headers.get(n) : null; },
               json: function () { return r.json().then(same, sameErr); },
               text: function () { return r.text().then(same, sameErr); } };
    }, sameErr);
  }
  // Kết quả thao tác: 2xx -> ok; lỗi -> message của {code,message} (route REST gốc) hoặc {error} (/api/run…).
  function outcome(r) {
    if (r.status === 204) { return Promise.resolve({ ok: r.ok, msg: "" }); }
    return r.json().then(function (j) { return { ok: r.ok, msg: (j && (j.message || j.error)) || "" }; },
                         function (e) { if (e === STALE) { throw e; } return { ok: r.ok, msg: "" }; });
  }
  // report/netError chụp thế hệ LÚC TẠO (khi yêu cầu bắt đầu) và chỉ ghi nếu phiên chưa đổi.
  function report(id, okText, failCls, after) {
    var g = gen;
    return function (res) {
      if (g !== gen) { return; }
      if (res.ok) { setMsg(id, okText, okText ? "ok" : "muted"); if (after) { after(); } }
      else { setMsg(id, res.msg || ("Thất bại"), failCls || "err"); }
    };
  }
  function netError(id, cls) {
    var g = gen;
    return function (e) { if (e !== STALE && g === gen) { setMsg(id, "Lỗi mạng", cls || "err"); } };
  }

  function showLoggedIn() {
    gen++; logSrc++; resetButtons();
    $("loginBox").classList.add("hidden");
    $("panel").classList.remove("hidden");
    $("scriptBox").classList.remove("hidden"); $("logBox").classList.remove("hidden");
    $("roleTag").textContent = "Vai trò: " + role;
    var admin = role === "admin";
    ["stopBtn", "pauseBtn", "scriptPick", "scriptRun", "logClear", "scriptNew", "scriptRename", "scriptDelete",
     "scriptUpload", "scriptMkdir", "editSave", "editRun"].forEach(function (id) { $(id).classList.toggle("hidden", !admin); });
    $("runBox").classList.toggle("hidden", !admin);
    $("confBox").classList.remove("hidden"); confReset();
    refresh(); loadScripts(false); loadLog(); loadConf(); loadAbout();
    restoreKept();
  }
  function showLoggedOut(msg) {
    gen++; resetButtons(); $("logoutNote").classList.add("hidden");
    token = ""; role = "";
    ss(function (s) { s.removeItem("moc_token"); s.removeItem("moc_role"); });
    stopLive(); logLines = []; closeEditor(true); setDir("");
    $("logAuto").checked = false; $("logText").textContent = ""; $("scriptSel").textContent = "";
    $("scriptCur").textContent = "—"; $("statusList").innerHTML = "";
    ["statusMsg", "scriptMsg", "logMsg", "runMsg", "confMsg"].forEach(function (id) { setMsg(id, ""); });
    $("aboutVer").textContent = "";
    confReset();
    $("confBox").classList.add("hidden");
    $("panel").classList.add("hidden"); $("runBox").classList.add("hidden");
    $("scriptBox").classList.add("hidden"); $("logBox").classList.add("hidden");
    $("loginBox").classList.remove("hidden");
    setMsg("loginMsg", msg || "", msg ? "err" : "muted");
  }
  // Hết phiên giữa lúc đang sửa: giữ nội dung trong trang, đăng nhập lại (quản trị) thì mở lại đúng chỗ.
  var kept = null;
  function expired() {
    if (dirty()) { kept = { name: editing.name, base: editing.base, text: $("editText").value }; }
    openLogin("Phiên đã hết hạn, hãy đăng nhập lại." + (kept ? " Nội dung chưa lưu của " + kept.name + " vẫn được giữ trong trang này." : ""));
  }
  function restoreKept() {
    var k = kept, seq;
    if (!k || role !== "admin") { return; }
    kept = null; seq = ++editSeq;
    $("editBox").classList.remove("hidden"); $("editName").textContent = k.name;
    $("editText").value = k.text; $("editText").readOnly = false;
    // Chưa so xong với tệp trên máy thì chưa cho lưu: máy khác có thể đã sửa nó trong lúc phiên hết hạn.
    var mine = editing = { name: k.name, base: k.base, checking: true }; queueHi();
    setMsg("editMsg", "Đã khôi phục nội dung chưa lưu — đang so với tệp trên máy…");
    function settle(flag, text, cls) {
      if (seq !== editSeq || editing !== mine) { return; }
      mine.checking = false; if (flag) { mine[flag] = true; }
      setMsg("editMsg", "Đã khôi phục nội dung chưa lưu" + text, cls);
    }
    api(scriptUrl(k.name)).then(function (r) {
      if (r.status === 404) { settle("gone", " — tệp trên máy đã bị xoá, Lưu sẽ tạo lại", "err"); return null; }
      if (!r.ok) { throw new Error("HTTP " + r.status); }
      return r.text().then(function (t) {
        if (t.replace(/\r\n?/g, "\n") === k.base) { settle("", "", "ok"); } else { settle("external", " — tệp trên máy đã bị thay trong lúc đó", "err"); }
      });
    }).catch(function (e) { if (e !== STALE) { settle("external", " — không so được với tệp trên máy, Lưu sẽ hỏi trước khi ghi đè", "err"); } });
  }

  // ---- Tuỳ chọn (user_conf gốc): POST /get_user_conf; đổi một ô -> POST /set_user_conf với ĐỦ 12 khoá như client gốc,
  // rồi đọc lại giá trị THẬT (khoá không làm được trở về tắt).
  //  - confSeq: thứ tự lần ĐỌC — chỉ lần đọc mới nhất được ghi; mỗi lần đổi ô cũng làm lần đọc đang chờ thành cũ.
  //  - confReady (R23-01): đã đọc được cấu hình THẬT trong phiên này. Trước đó mọi ô mờ và KHÔNG lưu (lưu lúc chưa đọc sẽ
  //    gửi 12 giá trị mặc định, ghi đè tuỳ chọn đang có). Đọc lỗi -> giữ mờ, hiện nút Tải lại.
  //  - confBusy/confDirty (R23-02): tối đa MỘT lần lưu đang bay; đổi thêm khi đang lưu -> gom lại, gửi ảnh chụp MỚI NHẤT
  //    sau khi lần trước xong (máy nhận các lần ghi đúng thứ tự), chỉ đọc lại sau lần lưu CUỐI.
  var CONF = ["no_idle", "script_on_daemon", "script_end_hint", "use_classic_control_alert", "no_nosim_alert",
              "no_nosim_statusbar", "no_low_power_alert", "no_need_pushid_alert", "show_user_touch_pose",
              "touchelf_httpd", "allow_cors", "launch_daemons"];
  var confSeq = 0, confReady = false, confBusy = false, confDirty = false;
  // R24-01: chỉ nhận cấu hình ĐẦY ĐỦ — đối tượng (không phải mảng), đủ 12 khoá bool, `unsupported` là mảng khoá đã biết.
  // Thiếu/sai -> coi như đọc lỗi (giữ mờ, không lưu) — tránh lưu 12 giá trị trong đó khoá thiếu bị hiểu là tắt.
  function confValid(d) {
    if (!d || typeof d !== "object" || Array.isArray(d) || !Array.isArray(d.unsupported)) { return false; }
    for (var i = 0; i < CONF.length; i++) { if (typeof d[CONF[i]] !== "boolean") { return false; } }
    for (var k = 0; k < d.unsupported.length; k++) { if (CONF.indexOf(d.unsupported[k]) < 0) { return false; } }
    return true;
  }
  function confReset() {
    confSeq++; confReady = false; confBusy = false; confDirty = false;
    CONF.forEach(function (k) { $("conf_" + k).checked = false; $("conf_" + k).disabled = true; });
    $("confRetry").classList.add("hidden");
  }
  function loadConf(keepMsg) {
    var seq = ++confSeq;
    // R23-03: lỗi đọc lại sau khi lưu KHÔNG xoá kết quả lưu (vd. khoá bị từ chối) — nối thêm cảnh báo.
    function fail(text) {
      if (seq !== confSeq) { return; }
      var prev = keepMsg ? $("confMsg").textContent : "";
      setMsg("confMsg", prev ? prev + " · Đọc lại lỗi: " + text : text, "err");
      $("confRetry").classList.remove("hidden");
    }
    api("/get_user_conf", { method: "POST", body: "" })
      .then(function (r) { return r.json(); })
      .then(function (j) {
        if (seq !== confSeq) { return; }
        if (!j || j.code !== 0) { fail((j && j.message) || "Không đọc được tuỳ chọn"); return; }
        if (!confValid(j.data)) { fail("Phản hồi tuỳ chọn không hợp lệ"); return; }
        var un = j.data.unsupported;
        CONF.forEach(function (k) {
          $("conf_" + k).checked = j.data[k] === true;
          $("conf_" + k).disabled = role !== "admin" || un.indexOf(k) >= 0;
        });
        confReady = true;
        $("confRetry").classList.add("hidden");
        if (!keepMsg) { setMsg("confMsg", ""); }
      })
      .catch(function (e) { if (e !== STALE) { fail("Lỗi mạng"); } });
  }
  function saveConf() {
    if (role !== "admin" || !confReady) { return; }
    confSeq++;                                   // lần đọc đang chờ (nếu có) thành cũ: không đè ô vừa đổi
    if (confBusy) { confDirty = true; return; }
    confBusy = true; confDirty = false;
    var g = gen, want = {};
    CONF.forEach(function (k) { want[k] = $("conf_" + k).checked === true; });
    setMsg("confMsg", "Đang lưu…"); $("confRetry").classList.add("hidden");
    function done(ok, text) {
      if (g !== gen) { return; }
      confBusy = false;
      if (confDirty) { saveConf(); return; }     // gửi ảnh chụp mới nhất; kết quả của lần cũ không hiện
      setMsg("confMsg", text, ok ? "ok" : "err");
      loadConf(true);
    }
    api("/set_user_conf", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(want) })
      .then(function (r) { return r.json(); })
      .then(function (j) {
        if (j && j.code === 0 && j.data === 0) { done(true, "Đã lưu"); }
        else { done(false, (j && j.message) || "Thất bại"); }
      })
      .catch(function (e) { if (e !== STALE) { done(false, "Lỗi mạng"); } });
  }

  // ---- Giới thiệu (about gốc): phiên bản ứng dụng từ POST /deviceinfo (viewer) sau khi đăng nhập. Phản hồi của phiên
  // cũ bị bỏ (api -> STALE); lỗi/khuôn lạ -> không hiện phiên bản (không đoán).
  function loadAbout() {
    api("/deviceinfo", { method: "POST", body: "" })
      .then(function (r) { return r.json(); })
      .then(function (j) {
        var v = j && j.code === 0 && j.data && typeof j.data.app_version === "string" ? j.data.app_version : "";
        $("aboutVer").textContent = v ? " — phiên bản " + v : "";
      })
      .catch(function (e) { if (e !== STALE) { $("aboutVer").textContent = ""; } });
  }

  // Một lần đăng nhập tại một thời điểm (nút và phím Enter); kết quả của lần thử cũ/thế hệ cũ bị bỏ.
  function login() {
    var pw = $("pw").value;
    if (!pw || loginBusy) { return; }
    loginBusy = true;
    var attempt = ++loginSeq, g = gen;
    function current() { return attempt === loginSeq && g === gen; }
    $("loginBtn").disabled = true; setMsg("loginMsg", "Đang kiểm tra…");
    // Máy không trả lời (mạng treo): sau 15 giây mở lại nút; kết quả về muộn của lần này bị bỏ (loginSeq đổi).
    var timer = setTimeout(function () {
      if (!current()) { return; }
      loginSeq++; loginBusy = false; $("loginBtn").disabled = false;
      setMsg("loginMsg", "Máy không phản hồi sau 15 giây — kiểm tra kết nối rồi thử lại", "err");
    }, 15000);
    fetch("/api/login", { method: "POST", headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ password: pw }) })
      .then(function (r) { return r.json().then(function (j) { return { ok: r.ok, j: j }; }); })
      .then(function (res) {
        clearTimeout(timer);
        if (!current()) { return; }
        loginBusy = false; $("loginBtn").disabled = false;
        if (res.ok && res.j && res.j.token) {
          token = res.j.token; role = res.j.role || "";
          // sessionStorage bị chặn: vẫn đăng nhập trong trang này (token trong bộ nhớ), chỉ không chia sẻ sang /matrix_dict;
          // ghi được token mà lỗi ở role -> xoá cả hai (không để nửa phiên)
          if (ss(function (s) { s.setItem("moc_token", token); s.setItem("moc_role", role); return true; }) !== true) {
            ss(function (s) { s.removeItem("moc_token"); s.removeItem("moc_role"); });
          }
          $("pw").value = ""; setMsg("loginMsg", "");
          showLoggedIn();
        } else {
          setMsg("loginMsg", (res.j && res.j.error) || "Đăng nhập thất bại", "err");
        }
      })
      .catch(function () {
        clearTimeout(timer);
        if (!current()) { return; }
        loginBusy = false; $("loginBtn").disabled = false; setMsg("loginMsg", "Lỗi mạng", "err");
      });
  }

  // Giá trị từ máy (tên tác vụ/script) chèn vào HTML PHẢI thoát ký tự — tên tệp có thể chứa thẻ HTML.
  function esc(v) {
    return String(v).replace(/[&<>"']/g, function (c) {
      return { "&": "&amp;", "<": "&lt;", ">": "&gt;", "\"": "&quot;", "'": "&#39;" }[c];
    });
  }
  function fmt(v) { return (v === null || v === undefined || v === "") ? "—" : esc(v); }

  // quiet: làm mới sau thao tác — giữ nguyên thông báo của thao tác đó. Lỗi tải -> GIỮ danh sách trước, báo lỗi
  // (không báo "thư mục trống"). /api/script/selected 404 = chưa chọn script (route gốc), không phải lỗi.
  // ---- Thư mục script (như script_choose gốc): cwd = thư mục con đang mở, tương đối lua/scripts ("" = gốc) ----
  // entries: tên -> { dir, bad } của danh sách ĐANG HIỆN (Object.create(null): tên "__proto__" vẫn là khoá thường — R18-07);
  // listedDir = thư mục của danh sách đang hiện (null: chưa tải xong) — thao tác theo mục chọn chỉ khi listedDir === cwd.
  var cwd = "", entries = Object.create(null), listedDir = null;
  function scriptsPath(dir) { return "lua/scripts" + (dir ? "/" + dir : ""); }
  function inDir(dir, name) { return dir ? dir + "/" + name : name; }
  function parentDir(p) { var i = p.lastIndexOf("/"); return i < 0 ? "" : p.slice(0, i); }
  // Đổi thư mục: xoá NGAY danh sách/mục chọn của thư mục cũ — không thao tác nhầm theo mục cũ khi danh sách mới
  // còn đang tải hoặc tải lỗi (R18-01).
  function setDir(d) {
    cwd = d; $("scriptDir").textContent = scriptsPath(d); $("scriptUp").disabled = !d;
    listedDir = null; entries = Object.create(null); scriptNames = [];
    var sel = $("scriptSel"); sel.textContent = ""; sel.value = "";
  }
  // Khoá so sánh đường dẫn: chuẩn hoá Unicode NFC (APFS coi hai tên tương đương chuẩn là MỘT tệp) — R18-06.
  function pkey(p) { p = String(p); try { return p.normalize("NFC"); } catch (e) { return p; } }
  // Tên có khoảng trắng đầu/cuối: API gốc cắt khoảng trắng đường dẫn (path:trim()) -> không trỏ đúng mục -> không thao tác.
  var EDGE_WS = /^[\s\u0085]|[\s\u0085]$/;
  // Mục của một thư mục script (GET /api/file?path= — thư mục trả mảng {name, type}): thư mục con + tệp .lua/.xxt/.xpp,
  // bỏ tên bắt đầu bằng "." (như GET /api/script).
  var listCut = "";                            // thư mục có nhiều mục hơn số máy trả: số mục đang hiện
  function listDir(dir) {
    var cut = "";
    return api("/api/file?path=" + encodeURIComponent(scriptsPath(dir)) + "&scripts").then(function (r) {
      if (!r.ok) { throw new Error("HTTP " + r.status); }
      cut = r.header("X-List-Truncated") || "";
      return r.json();
    }).then(function (arr) {
      if (!Array.isArray(arr)) { throw new Error("dữ liệu không hợp lệ"); }
      listCut = cut;
      var dirs = [], files = [];
      arr.forEach(function (it) {
        if (!it || typeof it.name !== "string" || !it.name || it.name.charAt(0) === "." || /[\/\\]/.test(it.name)) { return; }
        var bad = EDGE_WS.test(it.name);
        if (it.type === "dir") { dirs.push({ name: it.name, dir: true, pack: /.\.xpp$/i.test(it.name), bad: bad }); }     // pack: gói XPP — mở như thư mục, chọn/chạy như script
        else if (SCRIPT_EXT.test(it.name)) { files.push({ name: it.name, dir: false, bad: bad }); }
      });
      return dirs.concat(files);     // giữ thứ tự máy chủ (đã sắp theo tên), thư mục trước
    });
  }
  // Danh sách lấy lại TRƯỚC khi tạo (không ghi đè mục có sẵn); lỗi tải -> {ok:false} để báo, không phải "lỗi mạng".
  function freshNames(dir) {
    return listDir(dir).then(function (items) { return items.map(function (it) { return it.name; }); });
  }
  function listFailed(e) {
    if (e === STALE) { throw e; }
    return { ok: false, msg: "Không tải được danh sách (" + (e && e.message ? e.message : "lỗi mạng") + ")" };
  }
  var listSeq = 0;                             // chỉ yêu cầu danh sách MỚI NHẤT được ghi lên trang (R17-13)
  function loadScripts(quiet, prefer) {
    var g = gen, dir = cwd, me = ++listSeq;
    if (quiet !== true) { setMsg("scriptMsg", "Đang tải…"); }
    var list = listDir(dir);
    var cur = api("/api/script/selected").then(function (r) {
      if (r.ok) { return r.text(); }
      if (r.status === 404) { return ""; }
      throw new Error("HTTP " + r.status);
    });
    Promise.all([list, cur]).then(function (res) {
      if (g !== gen || dir !== cwd || me !== listSeq) { return; }   // thư mục khác / có yêu cầu mới hơn: không đè
      var items = res[0], selected = res[1] || "";
      var names = items.map(function (it) { return it.name; });
      var here = selected && parentDir(selected) === dir ? selected.slice(dir ? dir.length + 1 : 0) : "";
      var want = prefer && names.indexOf(prefer) >= 0 ? prefer : here;
      scriptNames = names; entries = Object.create(null); listedDir = dir;
      var sel = $("scriptSel");
      sel.textContent = "";
      items.forEach(function (it) {
        entries[it.name] = it;
        var o = document.createElement("option");
        o.value = it.name; o.textContent = (it.pack ? "📦 " + it.name : it.dir ? "📁 " + it.name + "/" : it.name) + (it.bad ? "  ⚠ khoảng trắng đầu/cuối" : "");
        if (it.name === want) { o.selected = true; sel.value = it.name; }
        sel.appendChild(o);
      });
      $("scriptCur").textContent = selected || "—";
      if (!items.length) { setMsg("scriptMsg", dir ? "Thư mục trống" : "Thư mục lua/scripts trống"); }
      else if (listCut) { setMsg("scriptMsg", "Thư mục có hơn " + listCut + " mục — chỉ hiện " + listCut + " mục đầu theo tên", "err muted"); }
      else if (quiet !== true) { setMsg("scriptMsg", ""); }
    }).catch(function (e) {
      if (e === STALE || g !== gen || dir !== cwd || me !== listSeq) { return; }
      setMsg("scriptMsg", "Không tải được danh sách (" + (e && e.message ? e.message : "lỗi mạng") + ")", "err");
    });
  }
  // Mục đang chọn trong danh sách: { name, dir, path (tương đối lua/scripts) } hoặc null.
  function picked() {
    var n = $("scriptSel").value;
    if (!n) { return null; }
    if (listedDir !== cwd) { setMsg("scriptMsg", "Danh sách thư mục chưa tải xong — thử lại sau", "err"); return null; }
    var it = entries[n];
    if (!it) { return null; }
    if (it.bad) { setMsg("scriptMsg", "Tên \u201c" + n + "\u201d có khoảng trắng ở đầu/cuối — API web không trỏ đúng mục này", "err"); return null; }
    return { name: n, dir: it.dir, pack: it.pack, path: inDir(cwd, n) };
  }
  function openSelected() {
    var p = picked();
    if (!p) { return; }
    if (p.dir) { setDir(p.path); loadScripts(false); return; }
    openScript(p.path);
  }
  function goUp() {
    if (!cwd) { return; }
    var from = cwd.slice(cwd.lastIndexOf("/") + 1);
    setDir(parentDir(cwd));
    loadScripts(false, from);
  }
  function pickScript() {
    var p = picked();
    if (!p) { return; }
    if (p.dir && !p.pack) { setMsg("scriptMsg", "Hãy chọn một tệp script (không phải thư mục)", "err"); return; }
    api("/api/script/selected", { method: "PUT", headers: { "Content-Type": "text/plain; charset=utf-8" }, body: p.path })
      .then(outcome)
      .then(report("scriptMsg", "Đã chọn", "err", function () { loadScripts(true); }))
      .catch(netError("scriptMsg"));
  }
  // Nút thao tác chỉ được mở lại bởi yêu cầu của PHIÊN HIỆN TẠI (đổi phiên đã đặt lại nút — resetButtons).
  function release(id, g) { if (g === gen) { $(id).disabled = false; } }
  function resetButtons() {
    ["runBtn", "scriptRun", "editSave", "editCheck", "editRun"].forEach(function (id) { $(id).disabled = false; });
    fileOps = []; pausing = false; engineOn = false; pauseState();
  }
  // Thao tác ghi đang chạy { path, dir } (lưu, chạy-có-lưu, tạo, đổi tên, xoá, tải lên): thao tác mới chạm CÙNG tệp hoặc
  // thư mục cha/con bị từ chối tới khi xong — các yêu cầu độc lập không về sai thứ tự (PUT muộn tạo lại tệp vừa xoá…) — R17-03.
  var fileOps = [];
  function overlaps(a, b) {
    return a.path === b.path || (a.dir && b.path.indexOf(a.path + "/") === 0) || (b.dir && a.path.indexOf(b.path + "/") === 0);
  }
  // also = đường dẫn thứ hai giữ CÙNG lúc (đích của đổi tên — R18-03); so theo khoá NFC (R18-06).
  function beginOp(path, dir, also) {
    var parts = [{ path: pkey(path), dir: !!dir }];
    if (typeof also === "string") { parts.push({ path: pkey(also), dir: !!dir }); }
    for (var i = 0; i < fileOps.length; i++) {
      for (var a = 0; a < fileOps[i].parts.length; a++) {
        for (var b = 0; b < parts.length; b++) { if (overlaps(fileOps[i].parts[a], parts[b])) { return null; } }
      }
    }
    var op = { parts: parts };
    fileOps.push(op);
    return op;
  }
  function endOp(op) { var i = fileOps.indexOf(op); if (i >= 0) { fileOps.splice(i, 1); } }
  function busyMsg(id, path) { setMsg(id, "Đang có thao tác khác trên " + path + " — thử lại sau", "err"); }
  // Lưu và Chạy (có lưu) của khung soạn khoá CHUNG hai nút: không có hai lần ghi từ khung soạn chồng nhau.
  function editLock(on) { $("editSave").disabled = on; $("editRun").disabled = on; }
  function editUnlock(g) { if (g === gen) { editLock(false); } }
  var ABANDON = { abandon: true };
  function runSelected() {
    var g = gen;
    $("scriptRun").disabled = true;
    var done = report("scriptMsg", "Đã bắt đầu", "err", function () { setTimeout(refresh, 800); });
    api("/api/script/run", { method: "POST" })
      .then(outcome)
      .then(function (res) { release("scriptRun", g); done(res); },
            function (e) { release("scriptRun", g); throw e; })
      .catch(netError("scriptMsg"));
  }

  // ---- Quản lý script (như script_choose/script_edit gốc): mở/sửa/lưu, tạo, đổi tên, xoá, tải lên ----
  // Tệp trong lua/scripts qua /api/script/<tên> (GET viewer; PUT/DELETE admin) và /api/file/move (KHÔNG ghi đè đích).
  var SCRIPT_MAX = 262144;                     // trần thân yêu cầu của máy chủ (256 KiB)
  var SCRIPT_EXT = /\.(lua|xxt|xpp)$/i;        // đuôi hiện trong danh sách (GET /api/script)
  var scriptNames = [];                        // danh sách lần tải gần nhất (kiểm trùng tên trước khi ghi)
  var editing = null, editSeq = 0;             // script đang mở { name, base }; editSeq bỏ kết quả mở cũ
  var SERVER_MSG = { "destination exists": "Đã có tệp trùng tên", "Target exists": "Đã có tệp trùng tên", "source not found": "Không còn tệp nguồn" };
  function scriptUrl(n) { return "/api/script/" + encodeURIComponent(n); }
  function utf8Bytes(s) {
    try { return encodeURIComponent(s).replace(/%[0-9A-F]{2}/gi, "x").length; } catch (e) { return s.length * 3; }
  }
  // Tên tệp hợp lệ trong lua/scripts: không rỗng, không "/" "\" ký tự điều khiển, không bắt đầu bằng ".", ≤ 255 byte.
  // addExt: thiếu đuôi .lua/.xxt/.xpp -> thêm ".lua" (tạo/đổi tên); tải lên: đuôi khác -> từ chối.
  // Tên thư mục: cùng luật, không đòi đuôi.
  function checkBase(raw) {
    var n = String(raw === null || raw === undefined ? "" : raw).trim();
    if (!n) { return { err: "Tên trống" }; }
    // EDGE_WS: ký tự máy chủ cắt ở hai đầu (Foundation .whitespacesAndNewlines, gồm U+0085) mà trim() của JS không cắt;
    // điều khiển C0/C1 + DEL bị từ chối — tên gửi đi = tên máy chủ dùng (R19-03).
    if (EDGE_WS.test(n)) { return { err: "Tên không được có khoảng trắng/xuống dòng ở đầu hoặc cuối" }; }
    if (/[\/\\\u0000-\u001f\u007f-\u009f]/.test(n) || n.charAt(0) === ".") {
      return { err: "Tên không hợp lệ (không chứa / hoặc \\, không bắt đầu bằng dấu chấm)" };
    }
    if (utf8Bytes(n) > 255) { return { err: "Tên quá dài" }; }
    return { name: n };
  }
  function checkName(raw, addExt) {
    var b = checkBase(raw);
    if (b.err) { return b; }
    var n = b.name;
    if (!SCRIPT_EXT.test(n)) {
      if (!addExt) { return { err: "Chỉ nhận tệp .lua / .xxt / .xpp" }; }
      n += ".lua";
    }
    if (utf8Bytes(n) > 255) { return { err: "Tên quá dài" }; }
    return { name: n };
  }
  function friendly(res) {
    if (!res.ok && Object.prototype.hasOwnProperty.call(SERVER_MSG, res.msg)) { res.msg = SERVER_MSG[res.msg]; }
    return res;
  }
  function dirty() { return !!editing && role === "admin" && $("editText").value !== editing.base; }
  // Thao tác ghi THÀNH CÔNG gần đây của trang: "put" (tải lên đè), "del" (xoá), "move" (đổi tên/di chuyển). Khung soạn
  // đang mở đối chiếu NGAY khi thao tác xong (bất kể editSeq); lần mở còn chờ GET đối chiếu khi GET về — không nạp/giữ
  // nội dung cũ của tệp vừa bị thay/xoá/đổi tên, không lưu ra đường dẫn cũ (R18-04/05). So theo khoá NFC (R18-06).
  var mutLog = [], mutSeq = 0, MUT_KEEP = 64;
  function hits(m, p) { var k = pkey(p); return k === m.path || (m.dir && k.indexOf(m.path + "/") === 0); }
  function movedPath(m, p) {
    if (pkey(p) === m.path) { return m.to; }
    return m.to + (p.indexOf(m.raw + "/") === 0 ? p.slice(m.raw.length) : "/" + pkey(p).slice(m.path.length + 1));
  }
  function noteMut(kind, path, dir, to) {
    var m = { seq: ++mutSeq, kind: kind, raw: path, path: pkey(path), dir: !!dir, to: to };
    mutLog.push(m);
    if (mutLog.length > MUT_KEEP) { mutLog.shift(); }
    if (!editing || !hits(m, editing.name)) { return; }
    if (kind === "del") {               // khung SẠCH -> đóng; đang sửa dở -> GIỮ nội dung, Lưu sẽ hỏi trước khi tạo lại (R19-02)
      if (!dirty()) { closeEditor(true); return; }
      editing.gone = true;
      setMsg("editMsg", "Tệp đã bị xoá trên máy — nội dung chưa lưu vẫn giữ trong khung; Lưu sẽ tạo lại tệp, Đóng để bỏ", "err");
      return;
    }
    if (kind === "move") { editing.name = movedPath(m, editing.name); $("editName").textContent = editing.name; return; }
    editing.gone = false;
    if (!dirty()) { openScript(editing.name); return; }
    editing.external = true;
    setMsg("editMsg", "Tệp vừa bị thay bằng bản tải lên — nội dung trong khung là bản cũ của bạn", "err");
  }
  // Lần mở bắt đầu khi mutSeq = from: null = tệp không bị đụng; { gone } = đã bị xoá; { path } = đọc lại (có thể đã đổi tên).
  function since(from, p) {
    if (from < mutSeq && mutLog[0].seq > from + 1) { return { path: p }; }     // nhật ký đã cắt bớt: coi như bị đụng
    var cur = p, touched = false;
    for (var i = 0; i < mutLog.length; i++) {
      var m = mutLog[i];
      if (m.seq <= from || !hits(m, cur)) { continue; }
      touched = true;
      if (m.kind === "del") { return { gone: true }; }
      if (m.kind === "move") { cur = movedPath(m, cur); }
    }
    return touched ? { path: cur } : null;
  }
  function settleOpen(n, moved) {
    if (moved.gone) { closeEditor(true); setMsg("scriptMsg", "Script " + n + " vừa bị xoá — không mở", "err"); return; }
    openScript(moved.path);
  }
  function closeEditor(force) {
    if (force !== true && dirty() && !window.confirm("Đóng và bỏ thay đổi chưa lưu của " + editing.name + "?")) { return false; }
    editSeq++; editing = null; elecUndo = null;        // R22-01/02: bản ghi trả thụt không sống qua phiên soạn
    $("editBox").classList.add("hidden"); $("editText").value = ""; $("editName").textContent = ""; setMsg("editMsg", "");
    queueHi();
    return true;
  }
  // name = đường dẫn tệp tương đối lua/scripts (vd. "sub/a.lua").
  function openScript(name) {
    var n = typeof name === "string" ? name : "";
    if (!n) { return; }
    if (/\.(xxt|xpp)$/i.test(n)) { setMsg("scriptMsg", "Tệp .xxt/.xpp không mở được dạng văn bản", "err"); return; }
    if (!closeEditor()) { return; }
    var g = gen, seq = editSeq, from = mutSeq;
    $("editBox").classList.remove("hidden"); $("editName").textContent = n;
    $("editText").readOnly = true; setMsg("editMsg", "Đang mở…");
    api(scriptUrl(n)).then(function (r) {
      if (r.ok) { return r.text(); }
      return outcome(r).then(function (res) { throw new Error(res.msg || ("HTTP " + r.status)); });
    }).then(function (t) {
      if (g !== gen || seq !== editSeq) { return; }
      var moved = since(from, n);
      if (moved) { settleOpen(n, moved); return; }      // bị thay/xoá/đổi tên khi đang đọc: nội dung vừa đọc có thể là bản cũ
      $("editText").value = t; $("editText").readOnly = role !== "admin";
      // bản gốc = giá trị textarea ĐÃ chuẩn hoá xuống dòng (CRLF/CR -> LF): mở xong không bị coi là đã sửa (R19-07)
      editing = { name: n, base: $("editText").value };
      queueHi();
      setMsg("editMsg", role === "admin" ? "" : "Chỉ xem (vai trò viewer)");
    }).catch(function (e) {
      if (e === STALE || g !== gen || seq !== editSeq) { return; }
      var moved = since(from, n);
      if (moved) { settleOpen(n, moved); return; }
      setMsg("editMsg", "Không mở được: " + (e && e.message ? e.message : "lỗi mạng"), "err");
    });
  }
  // Tệp trên máy bị thay sau khi mở (tải lên đè khi đang có thay đổi chưa lưu): hỏi trước khi ghi đè (R17-05).
  function confirmExternal() {
    if (editing.checking) { setMsg("editMsg", "Đang so với tệp trên máy — thử lại sau giây lát", "err"); return false; }
    if (editing.gone) {
      return window.confirm("Tệp " + editing.name + " đã bị xoá. Lưu sẽ TẠO LẠI tệp với nội dung đang soạn — tiếp tục?");
    }
    return !editing.external
      || window.confirm("Tệp " + editing.name + " đã bị thay trên máy sau khi mở. Ghi đè bằng nội dung đang soạn?");
  }
  function saveScript() {
    if (!editing || role !== "admin") { return; }
    var text = $("editText").value, name = editing.name, seq = editSeq, g = gen;
    if (utf8Bytes(text) > SCRIPT_MAX) { setMsg("editMsg", "Script quá lớn (tối đa 256 KiB)", "err"); return; }
    if (!confirmExternal()) { return; }
    var op = beginOp(name, false);
    if (!op) { busyMsg("editMsg", name); return; }
    var mine = function () { return g === gen && seq === editSeq && !!editing; };
    editLock(true); setMsg("editMsg", "Đang lưu…");
    api(scriptUrl(name), { method: "PUT", headers: { "Content-Type": "text/plain; charset=utf-8" }, body: text })
      .then(outcome)
      .then(function (res) {
        endOp(op); editUnlock(g);
        if (!mine()) { return; }
        if (res.ok) { editing.base = text; editing.external = editing.gone = false; setMsg("editMsg", "Đã lưu", "ok"); }
        else { setMsg("editMsg", res.msg || "Thất bại", "err"); }
      }, function (e) { endOp(op); editUnlock(g); throw e; })
      .catch(function (e) { if (e !== STALE && mine()) { setMsg("editMsg", "Lỗi mạng", "err"); } });   // R17-12
  }
  // Route tương thích 1ferver (/check_syntax, /spawn — như script_edit gốc): HTTP 200 + {code, message[, detail]};
  // CHỈ code 0 là thành công (code ≠ 0 với HTTP 200 vẫn là lỗi).
  function compat(r) {
    return r.json().then(function (j) {
      var o = j && typeof j === "object" ? j : {};
      return { ok: r.ok && o.code === 0, code: o.code, msg: typeof o.message === "string" ? o.message : "",
               detail: typeof o.detail === "string" ? o.detail : "" };
    }, function (e) {
      if (e === STALE) { throw e; }
      return { ok: false, code: -1, msg: r.ok ? "Phản hồi không hợp lệ" : ("HTTP " + r.status), detail: "" };
    });
  }
  function postText(url, text) {
    return api(url, { method: "POST", headers: { "Content-Type": "text/plain; charset=utf-8" }, body: text }).then(compat);
  }
  function syntaxText(res) { return res.code === 2 && res.detail ? "Lỗi cú pháp: " + res.detail : (res.msg || "Thất bại"); }
  // Nội dung đang soạn hợp lệ để gửi? (không trống, ≤ 256 KiB byte UTF-8) — sai thì báo và trả null.
  function editorText() {
    if (!editing) { return null; }
    var text = $("editText").value;
    if (!text.trim()) { setMsg("editMsg", "Script trống", "err"); return null; }
    if (utf8Bytes(text) > SCRIPT_MAX) { setMsg("editMsg", "Script quá lớn (tối đa 256 KiB)", "err"); return null; }
    return text;
  }
  // Kết quả chỉ ghi nếu phiên + khung soạn chưa đổi (seq); lỗi giữa chuỗi mang {msg} để báo đúng bước.
  function checkSyntax() {
    var text = editorText();
    if (text === null) { return; }
    var seq = editSeq, g = gen;
    $("editCheck").disabled = true; setMsg("editMsg", "Đang kiểm…");
    postText("/check_syntax", text)
      .then(function (res) {
        release("editCheck", g);
        if (g !== gen || seq !== editSeq) { return; }
        if ($("editText").value !== text) {          // kết quả của bản CŨ: không báo "hợp lệ" cho nội dung chưa kiểm (R17-12)
          setMsg("editMsg", "Nội dung đã đổi sau khi gửi kiểm — bấm Kiểm cú pháp lại", "muted"); return;
        }
        setMsg("editMsg", res.ok ? "Cú pháp hợp lệ" : syntaxText(res), res.ok ? "ok" : "err");
      }, function (e) { release("editCheck", g); throw e; })
      .catch(function (e) { if (e !== STALE && g === gen && seq === editSeq) { setMsg("editMsg", "Lỗi mạng", "err"); } });
  }
  // Chạy như script_edit gốc: LƯU tệp (khi có thay đổi) -> kiểm cú pháp -> /spawn nội dung đó. Hỏng bước nào dừng ở đó.
  // Khung soạn bị đóng/đổi script giữa chuỗi -> DỪNG, không gửi bước sau (R17-02); kết quả /spawn đã gửi vẫn được báo
  // (ở dòng trạng thái danh sách nếu khung soạn đã đổi).
  function runEditor() {
    if (role !== "admin") { return; }
    var text = editorText();
    if (text === null) { return; }
    var seq = editSeq, g = gen, name = editing.name, needSave = dirty(), op = null;
    if (needSave) {
      if (!confirmExternal()) { return; }
      op = beginOp(name, false);
      if (!op) { busyMsg("editMsg", name); return; }
    }
    var mine = function () { return g === gen && seq === editSeq && !!editing; };
    var say = function (t, cls) { if (mine()) { setMsg("editMsg", t, cls); } };
    var stop = function (msg) { throw { msg: msg }; };
    var still = function () { if (!mine()) { throw ABANDON; } };
    editLock(true);
    var saved = Promise.resolve();
    if (needSave) {
      say("Đang lưu…");
      saved = api(scriptUrl(name), { method: "PUT", headers: { "Content-Type": "text/plain; charset=utf-8" }, body: text })
        .then(outcome).then(function (res) {
          endOp(op);
          if (!res.ok) { stop("Không lưu được: " + (res.msg || "thất bại")); }
          if (mine()) { editing.base = text; editing.external = editing.gone = false; }
        }, function (e) { endOp(op); throw e; });
    }
    saved.then(function () { still(); say("Đang kiểm…"); return postText("/check_syntax", text); })
      .then(function (res) { if (!res.ok) { stop(syntaxText(res)); } still(); say("Đang gửi…"); return postText("/spawn", text); })
      .then(function (res) {
        editUnlock(g);
        if (!res.ok) { stop(res.msg || "Thất bại"); }
        if (mine()) { setMsg("editMsg", "Đã bắt đầu", "ok"); }
        else if (g === gen) { setMsg("scriptMsg", "Đã bắt đầu " + name, "ok"); }
        if (g === gen) { setTimeout(refresh, 800); }
      })
      .catch(function (e) {
        editUnlock(g);
        if (e === STALE || g !== gen) { return; }
        if (e === ABANDON) { setMsg("scriptMsg", "Đã dừng chạy " + name + ": khung soạn đã đóng hoặc đổi script", "muted"); return; }
        var m = e && typeof e.msg === "string" ? e.msg : "Lỗi mạng";
        if (mine()) { setMsg("editMsg", m, "err"); } else { setMsg("scriptMsg", name + ": " + m, "err"); }
      });
  }
  // ---- Tô màu cú pháp Lua + khớp ngoặc cho khung soạn (như CodeMirror của script_edit gốc, tự viết) ----
  // Lớp <pre> phủ dưới <textarea> trong suốt: cùng phông/lề/ngắt dòng, cuộn đồng bộ. Chỉ là HIỂN THỊ — văn bản vẫn nằm
  // trong textarea (chọn/sửa/hoàn tác của trình duyệt giữ nguyên). Quá HI_MAX KÝ TỰ (đơn vị UTF-16 của chuỗi JS — chi phí
  // tách token/dựng HTML tính theo ký tự, không theo byte UTF-8) -> tắt tô màu (giữ gõ mượt).
  var HI_MAX = 65536;
  var LUA_KW = Object.create(null);           // không kế thừa: "constructor"/"__proto__" KHÔNG phải từ khoá
  ("and break do else elseif end false for function goto if in local nil not or repeat return then true until while")
    .split(" ").forEach(function (k) { LUA_KW[k] = true; });
  // Mức dài của "[[", "[=[", … tại i (Lua: [ + '='* + [); -1 nếu không phải mở chuỗi dài.
  function longOpen(t, i) {
    if (t.charAt(i) !== "[") { return -1; }
    var j = i + 1;
    while (t.charAt(j) === "=") { j++; }
    return t.charAt(j) === "[" ? j - i - 1 : -1;
  }
  function longEnd(t, from, level) {
    var close = "]" + new Array(level + 1).join("=") + "]";
    var k = t.indexOf(close, from);
    return k < 0 ? t.length : k + close.length;
  }
  // Tách token: [{t: loại, s: đầu, e: cuối}] — k từ khoá, s chuỗi, c chú thích, n số, p ngoặc, x khác (gộp).
  function luaTokens(t) {
    var out = [], i = 0, n = t.length, start = 0;
    function flush(to) { if (to > start) { out.push({ t: "x", s: start, e: to }); } }
    function push(type, s, e) { flush(s); out.push({ t: type, s: s, e: e }); start = e; i = e; }
    while (i < n) {
      var ch = t.charAt(i), lv;
      if (ch === "-" && t.charAt(i + 1) === "-") {
        lv = longOpen(t, i + 2);
        if (lv >= 0) { push("c", i, longEnd(t, i + 4 + lv, lv)); continue; }
        var nl = t.indexOf("\n", i);
        push("c", i, nl < 0 ? n : nl);
        continue;
      }
      if (ch === "\"" || ch === "'") {
        var j = i + 1;
        while (j < n) {
          var c = t.charAt(j);
          if (c === "\\") {
            var d = t.charAt(j + 1), d2 = t.charAt(j + 2);
            if (d === "z") { j += 2; while (j < n && /[ \t\n\v\f\r]/.test(t.charAt(j))) { j++; } continue; }   // \z bỏ khoảng trắng kể cả xuống dòng
            if ((d === "\r" && d2 === "\n") || (d === "\n" && d2 === "\r")) { j += 3; continue; }      // \ + xuống dòng 2 ký tự
            j += 2; continue;
          }
          if (c === ch || c === "\n" || c === "\r") { j++; break; }
          j++;
        }
        push("s", i, Math.min(j, n));
        continue;
      }
      if (ch === "[") {
        lv = longOpen(t, i);
        if (lv >= 0) { push("s", i, longEnd(t, i + 2 + lv, lv)); continue; }
      }
      if (/[0-9]/.test(ch) || (ch === "." && /[0-9]/.test(t.charAt(i + 1)))) {
        // như read_numeral của Lua: chữ số hex + "." + mũ (e/E, hex: p/P) kèm dấu — quét tới hết, không cắt theo cửa sổ (R19-06)
        var hex = ch === "0" && /[xX]/.test(t.charAt(i + 1)), expo = hex ? "pP" : "eE", q = hex ? i + 2 : i;
        while (q < n) {
          var cq = t.charAt(q);
          if (expo.indexOf(cq) >= 0) { q++; if (t.charAt(q) === "+" || t.charAt(q) === "-") { q++; } }
          else if (/[0-9a-fA-F.]/.test(cq)) { q++; }
          else { break; }
        }
        push("n", i, q);
        continue;
      }
      if (/[A-Za-z_]/.test(ch)) {
        var r = i + 1;
        while (r < n && /[A-Za-z_0-9]/.test(t.charAt(r))) { r++; }
        if (LUA_KW[t.slice(i, r)]) { push("k", i, r); } else { i = r; }
        continue;
      }
      if ("()[]{}".indexOf(ch) >= 0) { push("p", i, i + 1); continue; }
      i++;
    }
    flush(n);
    return out;
  }
  // Vị trí ngoặc khớp với ngoặc sát con trỏ (ngay sau, rồi ngay trước) — bỏ qua ngoặc trong chuỗi/chú thích.
  // Trả [a, b] (b = -1: ngoặc không có cặp) hoặc null.
  function matchBracket(toks, t, caret) {
    var ps = [];
    toks.forEach(function (k) { if (k.t === "p") { ps.push(k.s); } });
    var pair = {}, stack = [], OPEN = "([{", CLOSE = ")]}";
    ps.forEach(function (p) {
      var c = t.charAt(p);
      if (OPEN.indexOf(c) >= 0) { stack.push(p); return; }
      var top = stack.length ? stack[stack.length - 1] : -1;
      if (top >= 0 && OPEN.indexOf(t.charAt(top)) === CLOSE.indexOf(c)) { stack.pop(); pair[top] = p; pair[p] = top; }
      else { pair[p] = -1; }
    });
    stack.forEach(function (p) { pair[p] = -1; });
    var at = [caret, caret - 1];
    for (var i = 0; i < at.length; i++) {
      if (Object.prototype.hasOwnProperty.call(pair, at[i])) { return [at[i], pair[at[i]]]; }
    }
    return null;
  }
  function escHtml(s) { return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;"); }
  function isW(c) { return /[A-Za-z0-9_]/.test(c); }
  // Từ để tô chỗ trùng (CodeMirror highlightSelectionMatches, showToken /\w/): vùng chọn là MỘT từ, hoặc từ chứa con trỏ;
  // 2–64 ký tự.
  function selWord(t, a, b) {
    if (typeof a !== "number" || typeof b !== "number") { return ""; }
    if (a !== b) { var w = t.slice(Math.min(a, b), Math.max(a, b)); return /^[A-Za-z0-9_]{2,64}$/.test(w) ? w : ""; }
    var l = a, r = a;
    while (l > 0 && isW(t.charAt(l - 1))) { l--; }
    while (r < t.length && isW(t.charAt(r))) { r++; }
    return r - l >= 2 && r - l <= 64 ? t.slice(l, r) : "";
  }
  // Các chỗ trùng NGUYÊN TỪ [đầu, cuối) — chỉ khi có ≥ 2 chỗ (tối đa 2000).
  function wordHits(t, w) {
    var out = [], p = 0;
    if (!w) { return out; }
    while ((p = t.indexOf(w, p)) >= 0 && out.length < 2000) {
      var e = p + w.length;
      if ((p === 0 || !isW(t.charAt(p - 1))) && (e >= t.length || !isW(t.charAt(e)))) { out.push([p, e]); }
      p = e;
    }
    return out.length >= 2 ? out : [];
  }
  // HTML tô màu (MỌI đoạn chữ qua escHtml) cho lớp phủ; caret < 0 = không khớp ngoặc; word = từ tô chỗ trùng.
  function luaHighlight(t, caret, word) {
    var toks = luaTokens(t), mark = {}, html = "", hw = wordHits(t, word), hi = 0;
    var mb = caret >= 0 ? matchBracket(toks, t, caret) : null;
    if (mb) { mark[mb[0]] = mb[1] < 0 ? "hb" : "hm"; if (mb[1] >= 0) { mark[mb[1]] = "hm"; } }
    // Đoạn [a, b) đã thoát + bọc chỗ trùng nằm TRỌN trong đoạn (chỗ trùng vắt qua hai token: bỏ qua).
    function text(a, b) {
      var out = "", at = a;
      while (hi < hw.length && hw[hi][0] < a) { hi++; }
      while (hi < hw.length && hw[hi][1] <= b) {
        out += escHtml(t.slice(at, hw[hi][0])) + "<span class=\"hw\">" + escHtml(t.slice(hw[hi][0], hw[hi][1])) + "</span>";
        at = hw[hi][1]; hi++;
      }
      return out + escHtml(t.slice(at, b));
    }
    toks.forEach(function (k) {
      var s = text(k.s, k.e);
      if (k.t === "x") { html += s; }
      else if (k.t === "p" && mark[k.s]) { html += "<span class=\"" + mark[k.s] + "\">" + s + "</span>"; }
      else if (k.t === "p") { html += s; }
      else { html += "<span class=\"h" + k.t + "\">" + s + "</span>"; }
    });
    return html + "\n";      // dòng trống cuối của textarea vẫn có chiều cao trong <pre>
  }
  function r2(x) { return Math.round(x * 100) / 100; }
  // Bước dòng THẬT của bố cục, đo bằng khối PROBE_N dòng ẩn cùng phông: WebKit làm tròn 1.45 × 16 = 23,2 px thành 23 px
  // mỗi dòng, nên nhân theo line-height CSS lệch 0,2 px/dòng cộng dồn (dòng 1000 lệch 200 px). Chỉ khi chưa đo được (khung
  // đang ẩn) mới tạm dùng line-height CSS, không ghi nhớ giá trị tạm.
  var PROBE_N = 50, pitchKey = "", pitchVal = 0;
  function lineHeight(ta) {
    var cs = window.getComputedStyle ? window.getComputedStyle(ta) : null;
    var key = cs ? cs.fontSize + "|" + cs.lineHeight + "|" + cs.fontFamily : "";
    if (key && key === pitchKey) { return pitchVal; }
    var p = $("editProbe"), h = 0;
    if (p && p.getBoundingClientRect) {
      p.textContent = new Array(PROBE_N + 1).join("0\n").slice(0, -1);
      h = p.getBoundingClientRect().height;
      p.textContent = "";
    }
    if (h > 0) { pitchKey = key; pitchVal = h / PROBE_N; return pitchVal; }
    var v = cs ? parseFloat(cs.lineHeight) : NaN;
    return v > 0 ? v : 23.2;                           // 1.45 × 16px
  }
  var curLine = 0, gutLines = 0;
  // Cột số dòng ẢO (R20-09): chỉ dựng số của vùng đang thấy ± GUT_CH dòng — tệp hàng trăm nghìn dòng không dựng chuỗi số
  // khổng lồ mỗi lần đổi số dòng. Cột ngoài (#editGutBox) KHÔNG cuộn; khối số (#editGut) dịch top = đầu × bước dòng − scrollTop
  // (giá trị nhỏ). Không dùng padding-top: hộp không thể thấp hơn padding nên cột không cuộn tới được (đo trên WebKit).
  var GUT_CH = 200, gutKey = "", gutFirst = 0;
  function drawGut(ta, lh) {
    var y = ta.scrollTop || 0, h = Math.max(ta.clientHeight || 0, 600);
    var top = Math.max(0, Math.floor((y - 8) / lh)), bot = Math.ceil((y + h) / lh);
    var first = Math.max(0, (Math.floor(top / GUT_CH) - 1) * GUT_CH);
    var last = Math.min(gutLines, (Math.floor(bot / GUT_CH) + 2) * GUT_CH);
    var key = first + "|" + last + "|" + gutLines + "|" + lh;
    if (key === gutKey) { return; }
    gutKey = key; gutFirst = first;
    var nums = [];
    for (var k = first + 1; k <= last; k++) { nums.push(k); }
    $("editGut").textContent = nums.join("\n") + "\n";
  }
  // Lớp phủ, cột số dòng, vạch dòng hiện tại theo vị trí cuộn của textarea (gọi NGAY trong sự kiện scroll — không trễ khung).
  function syncScroll() {
    var ta = $("editText"), y = ta.scrollTop || 0, x = ta.scrollLeft || 0, lh = lineHeight(ta);
    drawGut(ta, lh);
    $("editHi").scrollTop = y; $("editHi").scrollLeft = x; $("editGut").style.top = r2(gutFirst * lh - y) + "px";
    $("editAl").style.top = r2(8 + curLine * lh - y) + "px";
    $("editAl").style.height = r2(lh) + "px";
  }
  // ---- Phím như CodeMirror của script_edit gốc (indentUnit 4, tabSize 4, indentWithTabs false, Lua electricInput) ----
  // Tab: không chọn -> chèn "\t" (insertTab); có chọn -> thụt cả các dòng; Shift-Tab -> lùi. Enter: giữ thụt của dòng,
  // thụt thêm sau then/do/else/repeat/function(...)/{/(. Gõ xong end/else/elseif/until/}/) ở đầu dòng -> tự lùi về mức khối.
  // Sửa qua execCommand("insertText"): giữ ngăn xếp hoàn tác của trình duyệt (Ctrl-Z/Y như gốc); không có thì ghép tay.
  var INDENT = "    ", editDepth = 0;
  function setSel(ta, x, y, dir) {
    if (ta.setSelectionRange) { ta.setSelectionRange(x, y, dir || "none"); }
    else { ta.selectionStart = x; ta.selectionEnd = y; }
  }
  // Kết quả mong muốn dựng từ bản chụp TRƯỚC lệnh; chỉ tin kết quả, không tin giá trị trả về của execCommand (R20-03:
  // lệnh đã sửa nhưng trả false/ném lỗi không bị áp lần hai). Dải luôn 0 ≤ a ≤ b ≤ độ dài (R20-02). Trong lúc lệnh chạy,
  // editDepth > 0: sự kiện input do chính lệnh phát ra (WebKit phát đồng bộ) không kích tự lùi (R20-04).
  function editReplace(ta, a, b, s, selA, selB, dir) {
    var v0 = ta.value, n = v0.length;
    a = Math.max(0, Math.min(a, n)); b = Math.max(a, Math.min(b, n));
    var want = v0.slice(0, a) + s + v0.slice(b), ca = a + s.length;
    editDepth++;
    try {
      if (ta.focus) { ta.focus(); }
      setSel(ta, a, b);
      try { if (document.execCommand) { document.execCommand("insertText", false, s); } } catch (e) { /* dựng lại bên dưới */ }
      if (ta.value !== want) { ta.value = want; }
    } finally { editDepth--; }
    setSel(ta, selA === undefined ? ca : selA, selB === undefined ? ca : selB, dir);
  }
  function lineStartAt(v, p) { return p <= 0 ? 0 : v.lastIndexOf("\n", p - 1) + 1; }   // R20-02: lastIndexOf(x, -1) dò vị trí 0
  function lineEndAt(v, p) { var e = v.indexOf("\n", p); return e < 0 ? v.length : e; }
  function leadWs(line) { return /^[ \t]*/.exec(line)[0]; }
  // Token Lua của đoạn [ls, end) tách THEO NGỮ CẢNH cả tệp: chuỗi dài/chú thích dài/chuỗi nối dòng mở từ dòng trên bị cắt
  // ở ls nhưng GIỮ loại s/c — nên khi con trỏ nằm trong chúng, token cuối là chuỗi/chú thích và opensBlock/electric không
  // thụt/lùi (R20-05: không sửa nội dung chuỗi). Phần trước con trỏ quá HI_MAX: KHÔNG tách (chi phí có chặn) và không có
  // ngữ cảnh -> null: không tự thụt khối/tự lùi, Enter chỉ giữ thụt cũ (R21-02, R21-05 — không đoán mò rồi sửa dữ liệu).
  function ctxToks(v, ls, end) {
    if (end > HI_MAX) { return null; }
    var out = [];
    luaTokens(v.slice(0, end)).forEach(function (k) {
      var s = Math.max(k.s, ls);
      if (k.e > s) { out.push({ t: k.t, s: s, e: k.e }); }
    });
    return out;
  }
  // Chú thích dài "--[==[ … ]==]" đã đóng chưa (chú thích dòng: coi như đã đóng).
  function longClosed(x) {
    var m = /^--\[(=*)\[/.exec(x);
    if (!m) { return true; }
    return x.indexOf("]" + m[1] + "]") >= 0;          // như longEnd: có dấu đóng đúng mức (dấu mở không chứa "]")
  }
  // Dòng [ls, end) mở khối: token cuối (bỏ chú thích/khoảng trắng) là then/do/else/repeat, "{", "(",
  // hoặc ")" của dòng có từ khoá function. Con trỏ đang ở TRONG chú thích dài chưa đóng (`then --[[`) -> không (R21-03).
  function opensBlock(v, ls, end) {
    var toks = ctxToks(v, ls, end), last = null, fn = false, inLong = false;
    if (!toks) { return false; }
    toks.forEach(function (k) {
      var x = v.slice(k.s, k.e);
      inLong = k.t === "c" && !longClosed(x);
      if (k.t === "c" || (k.t === "x" && !x.trim())) { return; }
      if (k.t === "k" && x === "function") { fn = true; }
      last = { t: k.t, x: k.t === "x" ? x.replace(/\s+$/, "") : x };
    });
    if (!last || inLong) { return false; }
    if (last.t === "k") { return /^(then|do|else|repeat|function)$/.test(last.x); }
    if (last.t === "p") { return last.x === "{" || last.x === "(" || (last.x === ")" && fn); }
    return false;
  }
  function dedent(ind) {
    if (/\t$/.test(ind)) { return ind.slice(0, -1); }
    return ind.replace(/ {1,4}$/, "");
  }
  function editKey(e) {
    var ta = $("editText");
    if (ta.readOnly || e.ctrlKey || e.metaKey || e.altKey || e.isComposing) { return false; }
    var v = ta.value, a = ta.selectionStart, b = ta.selectionEnd;
    if (e.key === "Tab") {
      e.preventDefault();
      var multi = a !== b && v.slice(a, b).indexOf("\n") >= 0;
      if (!e.shiftKey && !multi && a === b) { editReplace(ta, a, b, "\t"); return true; }
      var ls = lineStartAt(v, a), le = lineEndAt(v, b > a && v.charAt(b - 1) === "\n" ? b - 1 : b);
      var old = v.slice(ls, le), out = old.split("\n").map(function (l) {
        return e.shiftKey ? dedent(leadWs(l)) + l.slice(leadWs(l).length) : INDENT + l;
      }).join("\n");
      if (a === b) {                               // Shift-Tab không chọn: lùi dòng hiện tại, con trỏ đi theo
        var c = Math.max(ls, a - (old.length - out.length));
        editReplace(ta, ls, le, out, c, c);
      } else {
        editReplace(ta, ls, le, out, ls, ls + out.length, ta.selectionDirection);
      }
      return true;
    }
    if (e.key === "Enter" && !e.shiftKey) {
      e.preventDefault();
      var ls0 = lineStartAt(v, a), before = v.slice(ls0, a);
      editReplace(ta, a, b, "\n" + leadWs(before) + (opensBlock(v, ls0, a) ? INDENT : ""));
      return true;
    }
    return false;
  }
  // Sau khi GÕ một ký tự: dòng chỉ gồm end/else/elseif/until/}/) (con trỏ ở cuối dòng) và đang ở mức tự thụt -> lùi về mức khối.
  // Chỉ ký tự gõ tay (không khi đang soạn IME — R20-07, không phải sửa do chính trang — R20-04), chỉ khi từ khoá là mã thật
  // (không nằm trong chuỗi/chú thích nhiều dòng — R20-05). Gõ tiếp ký tự định danh ngay sau khi vừa lùi (endpoint,
  // elsewhere, untilReady) -> trả lại thụt cũ (R20-06; CodeMirror gốc để nguyên mức đã lùi). Bản ghi gắn với ĐÚNG nội dung +
  // vị trí con trỏ ngay sau khi lùi: chỉ trả thụt khi nội dung bây giờ = nội dung đó + đúng một ký tự gõ ở con trỏ (R21-01 —
  // mở tệp khác/đổi nội dung bằng mã không làm bản ghi cũ áp nhầm sang tệp mới).
  var elecUndo = null;
  function electric(e) {
    var ta = $("editText"), u = elecUndo;
    elecUndo = null;
    if (editDepth > 0 || !e || e.inputType !== "insertText" || e.isComposing || ta.readOnly ||
        ta.selectionStart !== ta.selectionEnd || (typeof e.data === "string" && e.data.length !== 1)) { return; }
    var v = ta.value, a = ta.selectionStart, ls = lineStartAt(v, a);
    if (a !== lineEndAt(v, a) || ls === 0) { return; }
    var line = v.slice(ls, a), ch = line.slice(-1);
    if (u && /^[A-Za-z0-9_]$/.test(ch) && v === u.v.slice(0, u.at) + ch + u.v.slice(u.at)) {
      var back = a - u.want.length + u.orig.length;
      editReplace(ta, u.ls, u.ls + u.want.length, u.orig, back, back);
      return;
    }
    var m = /^([ \t]*)(end|else|elseif|until|\}|\))$/.exec(line);
    if (!m || !m[1]) { return; }
    var toks = ctxToks(v, ls, a), kw = toks && toks[toks.length - 1];
    if (!kw || (kw.t !== "k" && kw.t !== "p") || kw.s !== ls + m[1].length) { return; }
    var ps = ls - 1, s0 = ls, prev = "";
    while (ps > 0) {                               // dòng KHÔNG trống gần nhất phía trên
      s0 = lineStartAt(v, ps);
      prev = v.slice(s0, ps);
      if (prev.trim()) { break; }
      ps = s0 - 1; prev = "";
    }
    var pInd = leadWs(prev), opened = prev !== "" && opensBlock(v, s0, ps);
    if (m[1] !== (opened ? pInd + INDENT : pInd)) { return; }   // người dùng tự đặt thụt: không đụng
    var want = opened ? pInd : dedent(pInd), c = a - m[1].length + want.length;
    editReplace(ta, ls, ls + m[1].length, want, c, c);
    // bản chụp có chặn (R22-02): tài liệu > HI_MAX vẫn tự lùi nhưng không giữ bản chụp để trả thụt
    if (/^[a-z]/.test(m[2]) && ta.value.length <= HI_MAX) { elecUndo = { v: ta.value, at: c, ls: ls, want: want, orig: m[1] }; }
  }
  var hiQueued = false;
  function renderHi() {
    hiQueued = false;
    var ta = $("editText"), pre = $("editHi"), t = ta.value, a = ta.selectionStart, b = ta.selectionEnd;
    // cột số dòng (rộng theo số chữ số); textarea + lớp phủ bắt đầu sau cột
    var lines = 1, i = -1;
    while ((i = t.indexOf("\n", i + 1)) >= 0) { lines++; }
    var gw = r2(String(lines).length * 0.62 + 1);
    gutLines = lines;                                  // syncScroll() cuối hàm dựng lại vùng số khi số dòng/vùng thấy đổi
    $("editGutBox").style.width = gw + "em"; $("editAl").style.left = gw + "em"; pre.style.left = gw + "em";
    ta.style.marginLeft = gw + "em"; ta.style.width = "calc(100% - " + gw + "em)";
    // vạch dòng theo ĐẦU di động của vùng chọn (kéo ngược lên / Shift-Up: selectionStart — R20-08)
    var head = ta.selectionDirection === "backward" ? a : b;
    var end = typeof head === "number" ? Math.min(head, t.length) : 0;
    curLine = 0; i = -1;
    while ((i = t.indexOf("\n", i + 1)) >= 0 && i < end) { curLine++; }
    var on = $("editHiOn").checked && t.length <= HI_MAX;
    $("editWrap").classList.toggle("hl", on);
    // luaHighlight thoát &, <, > ở MỌI đoạn — chỉ thêm <span class>
    pre.innerHTML = on ? luaHighlight(t, a === b ? a : -1, selWord(t, a, b)) : "";
    syncScroll();
  }
  function queueHi() {
    if (hiQueued) { return; }
    hiQueued = true;
    if (window.requestAnimationFrame) { window.requestAnimationFrame(renderHi); } else { setTimeout(renderHi, 16); }
  }
  function newScript() {
    var raw = window.prompt("Tên script mới (thêm .lua nếu thiếu đuôi)", "new.lua");
    if (raw === null || raw === undefined) { return; }
    var c = checkName(raw, true);
    if (c.err) { setMsg("scriptMsg", c.err, "err"); return; }
    var dir = cwd, path = inDir(dir, c.name);
    var op = beginOp(path, false);
    if (!op) { busyMsg("scriptMsg", path); return; }
    var dup = { ok: false, msg: "Đã có script tên " + c.name };
    var done = report("scriptMsg", "Đã tạo " + c.name, "err", function () { loadScripts(true, c.name); openScript(path); });
    // Kiểm trùng trên danh sách MỚI tải (báo nhanh), rồi tạo bằng PUT "If-None-Match: *": máy chủ kiểm lại trong khoá
    // ghi — tệp vừa được nơi khác tạo -> 412, không bao giờ cắt cụt tệp có sẵn (R17-04).
    freshNames(dir).then(function (names) {
      if (names.indexOf(c.name) >= 0) { return dup; }
      return api(scriptUrl(path), { method: "PUT", headers: { "Content-Type": "text/plain; charset=utf-8", "If-None-Match": "*" },
                                    body: "" })
        .then(function (r) { return r.status === 412 ? dup : outcome(r); });
    }, listFailed)
      .then(function (res) { endOp(op); done(res); }, function (e) { endOp(op); throw e; })
      .catch(netError("scriptMsg"));
  }
  // Thư mục mới (script_choose gốc: /mkdir) = PUT /api/file?path=…&directory — thư mục đã có -> máy chủ báo lỗi (404 như gốc).
  function newFolder() {
    if (role !== "admin") { return; }
    var raw = window.prompt("Tên thư mục mới", "");
    if (raw === null || raw === undefined) { return; }
    var c = checkBase(raw);
    if (c.err) { setMsg("scriptMsg", c.err, "err"); return; }
    var dir = cwd, path = inDir(dir, c.name);
    var op = beginOp(path, true);
    if (!op) { busyMsg("scriptMsg", path); return; }
    var done = report("scriptMsg", "Đã tạo thư mục " + c.name, "err", function () { loadScripts(true, c.name); });
    freshNames(dir).then(function (names) {
      if (names.indexOf(c.name) >= 0) { return { ok: false, msg: "Đã có mục tên " + c.name }; }
      return api("/api/file?path=" + encodeURIComponent(scriptsPath(path)) + "&directory", { method: "PUT" }).then(outcome);
    }, listFailed)
      .then(function (res) { endOp(op); done(res); }, function (e) { endOp(op); throw e; })
      .catch(netError("scriptMsg"));
  }
  // Đổi tên tệp hoặc thư mục trong thư mục đang mở (/api/file/move, KHÔNG ghi đè đích); khung soạn theo đường dẫn mới.
  function renameScript() {
    var p = picked();
    if (!p) { return; }
    var raw = window.prompt("Tên mới cho " + p.name, p.name);
    if (raw === null || raw === undefined) { return; }
    var c = p.dir ? checkBase(raw) : checkName(raw, true);
    if (c.err) { setMsg("scriptMsg", c.err, "err"); return; }
    if (c.name === p.name) { return; }
    var to = inDir(cwd, c.name);
    var op = beginOp(p.path, p.dir, to);
    if (!op) { busyMsg("scriptMsg", p.path + " / " + to); return; }
    var done = report("scriptMsg", "Đã đổi tên thành " + c.name, "err", function () {
      noteMut("move", p.path, p.dir, to);
      loadScripts(true, c.name);
    });
    api("/api/file/move", { method: "POST", headers: { "Content-Type": "application/json" },
                            body: JSON.stringify({ from: scriptsPath(p.path), to: scriptsPath(to) }) })
      .then(outcome).then(friendly)
      .then(function (res) { endOp(op); done(res); }, function (e) { endOp(op); throw e; })
      .catch(netError("scriptMsg"));
  }
  // Xoá tệp (DELETE /api/script/<p>) hoặc thư mục CÙNG nội dung (DELETE /api/file?path= — như /rmdir gốc).
  function deleteScript() {
    var p = picked();
    if (!p) { return; }
    var ask = p.dir ? "Xoá thư mục " + p.path + " và TOÀN BỘ nội dung bên trong? Không hoàn tác được."
                    : "Xoá script " + p.path + "? Không hoàn tác được.";
    if (!window.confirm(ask)) { return; }
    var op = beginOp(p.path, p.dir);
    if (!op) { busyMsg("scriptMsg", p.path); return; }
    var done = report("scriptMsg", "Đã xoá " + p.name, "err", function () {
      noteMut("del", p.path, p.dir);
      loadScripts(true);
    });
    var req = p.dir ? api("/api/file?path=" + encodeURIComponent(scriptsPath(p.path)), { method: "DELETE" })
                    : api(scriptUrl(p.path), { method: "DELETE" });
    req.then(outcome)
      .then(function (res) { endOp(op); done(res); }, function (e) { endOp(op); throw e; })
      .catch(netError("scriptMsg"));
  }
  // Tải lên tuần tự (mỗi tệp một PUT /api/script/<tên>); trùng tên -> hỏi ghi đè; quá 256 KiB / đuôi khác -> bỏ, báo.
  function uploadFiles(list) {
    var files = Array.prototype.slice.call(list || []);
    if (!files.length || role !== "admin") { return; }
    var g = gen, dir = cwd, names = scriptNames.slice(), i = 0, okCount = 0, errors = [], last = "";
    function next() {
      if (g !== gen) { return; }
      if (i >= files.length) { finish(); return; }
      var f = files[i++], c = checkName(f && f.name, false);
      if (c.err) { errors.push((f && f.name) + ": " + c.err); next(); return; }
      if (!(f.size <= SCRIPT_MAX)) { errors.push(c.name + ": quá 256 KiB"); next(); return; }
      var known = names.indexOf(c.name) >= 0, path = inDir(dir, c.name);
      if (known && !window.confirm("Ghi đè " + c.name + "?")) { next(); return; }
      var op = beginOp(path, false);
      if (!op) { errors.push(c.name + ": đang có thao tác khác trên tệp này"); next(); return; }
      setMsg("scriptMsg", "Đang tải lên " + c.name + "…");
      // Tên không có trong danh sách -> "If-None-Match: *": tệp vừa được nơi khác tạo -> 412 -> HỎI rồi mới ghi đè (R17-04).
      var put = function (noClobber) {
        var h = { "Content-Type": "application/octet-stream" };
        if (noClobber) { h["If-None-Match"] = "*"; }
        return api(scriptUrl(path), { method: "PUT", headers: h, body: f });
      };
      put(!known).then(function (r) {
        if (r.status !== 412) { return outcome(r); }
        if (g !== gen) { throw STALE; }
        if (!window.confirm("Ghi đè " + c.name + "? (tệp vừa được tạo ở nơi khác)")) { return { ok: false, skip: true }; }
        return put(false).then(outcome);
      }).then(function (res) {
        endOp(op);
        if (res.ok) { okCount++; last = c.name; if (names.indexOf(c.name) < 0) { names.push(c.name); } noteMut("put", path, false); }
        else if (!res.skip) { errors.push(c.name + ": " + (res.msg || "thất bại")); }
        next();
      }, function (e) {
        endOp(op);
        if (e === STALE) { return; }
        errors.push(c.name + ": lỗi mạng"); next();
      });
    }
    // Tải lên đè script đang mở: noteMut("put") — khung chưa sửa -> nạp lại; đang có thay đổi -> đánh dấu, Lưu/Chạy hỏi (R17-05).
    function finish() {
      if (errors.length) { setMsg("scriptMsg", "Đã tải lên " + okCount + "/" + files.length + " — " + errors.join("; "), "err"); }
      else { setMsg("scriptMsg", "Đã tải lên " + okCount + " tệp", "ok"); }
      if (okCount && dir === cwd) { loadScripts(true, last); }
    }
    next();
  }

  // ---- Nhật ký ----
  function setLogText() {
    var pre = $("logText");
    var atEnd = pre.scrollTop + pre.clientHeight >= pre.scrollHeight - 4;
    pre.textContent = logLines.length ? logLines.join("\n") : "(trống)";   // textContent: văn bản, không bao giờ là HTML
    if (atEnd) { pre.scrollTop = pre.scrollHeight; }
  }
  function capLines() { if (logLines.length > LOG_MAX) { logLines.splice(0, logLines.length - LOG_MAX); } }
  function pushText(t) {                 // một mục nhật ký có thể nhiều dòng: tính trần theo dòng hiển thị
    String(t).split("\n").forEach(function (l) { logLines.push(l); });
  }

  // Ảnh chụp /api/system/log: một yêu cầu tại một lúc cho mỗi nguồn; chỉ ghi nếu phiên VÀ nguồn chưa đổi.
  function loadLog() {
    if (logReq && logReq.src === logSrc && logReq.c === clearSeq) { return; }
    var g = gen, src = logSrc, me = { src: logSrc, c: clearSeq };
    logReq = me;
    function live() { return g === gen && src === logSrc && me.c === clearSeq; }
    api("/api/system/log?last=500")
      .then(function (r) {
        if (!r.ok) { throw new Error("HTTP " + r.status); }
        return r.text();
      })
      .then(function (t) {
        if (!live()) { return; }
        logLines = [];
        if (t) { pushText(t.replace(/\r\n?/g, "\n").replace(/\n$/, "")); }
        capLines(); setLogText();
        setMsg("logMsg", logNote);
      })
      .catch(function (e) {
        if (e !== STALE && live()) { setMsg("logMsg", "Không tải được nhật ký", "err muted"); }
      })
      .then(function () { if (logReq === me) { logReq = null; } });
  }
  function clearLog() {
    if (!window.confirm("Xoá toàn bộ nhật ký engine?")) { return; }
    api("/api/system/log", { method: "DELETE" })
      .then(outcome)
      .then(report("logMsg", "", "err muted", function () {
        clearSeq++;                                  // ảnh chụp đang chờ (chụp trước lúc xoá) không được hiện
        if (!stream) { logLines = []; setLogText(); loadLog(); }   // đang có luồng: server tự gửi "clear"
      }))
      .catch(netError("logMsg", "err muted"));
  }

  // Bộ phân tích Server-Sent Events (theo đặc tả WHATWG): push(khúc byte) gọi onEvent(type, data) mỗi sự kiện trọn;
  // end() khi luồng đóng: xả bộ giải mã, xử lý CR cuối (đang chờ xem có phải CRLF), bỏ sự kiện chưa trọn.
  function sseParser(onEvent) {
    var dec = new TextDecoder("utf-8"), buf = "", data = "", type = "";
    function line(l) {
      if (l === "") {
        if (data !== "") { onEvent(type || "message", data.slice(0, -1)); }
        data = ""; type = ""; return;
      }
      if (l.charAt(0) === ":") { return; }
      var i = l.indexOf(":"), f = i < 0 ? l : l.slice(0, i), v = i < 0 ? "" : l.slice(i + 1);
      if (v.charAt(0) === " ") { v = v.slice(1); }
      if (f === "data") { data += v + "\n"; } else if (f === "event") { type = v; }
    }
    function drain(final) {
      var m;
      while ((m = /\r\n|\r|\n/.exec(buf))) {
        if (!final && m[0] === "\r" && m.index === buf.length - 1) { break; }   // có thể là nửa đầu CRLF: chờ khúc sau
        line(buf.slice(0, m.index));
        buf = buf.slice(m.index + m[0].length);
      }
    }
    return {
      push: function (chunk) { buf += dec.decode(chunk, { stream: true }); drain(false); },
      end: function () { buf += dec.decode(); drain(true); buf = ""; data = ""; type = ""; }
    };
  }

  // Tắt MỌI nguồn nhật ký trực tiếp (hỏi lại + luồng + hẹn nối lại) và vô hiệu ảnh chụp đang bay.
  function stopLive() {
    logSrc++;
    logNote = "";
    if (logTimer) { clearInterval(logTimer); logTimer = null; }
    if (streamRetry) { clearTimeout(streamRetry); streamRetry = null; }
    if (stream) {
      var s = stream; stream = null; clearTimeout(s.dog);
      try { s.ctl.abort(); } catch (e) {}
      try { if (s.reader) { s.reader.cancel().catch(function () {}); } } catch (e2) {}
    }
  }
  function startPolling(why) {
    if (!logTimer) { logTimer = setInterval(function () { if (!document.hidden) { loadLog(); } }, 2000); }
    logNote = why ? why + " — hỏi lại mỗi 2 giây" : "";
    setMsg("logMsg", logNote);
    loadLog();
  }
  // Nhật ký trực tiếp: GET /api/log/stream (SSE) đọc bằng fetch — EventSource không gửi được Bearer.
  // Trình duyệt/server không hỗ trợ -> hỏi lại /api/system/log mỗi 2 giây.
  function startStream() {
    stopLive();
    if (!$("logAuto").checked) { return; }
    if (typeof AbortController === "undefined" || typeof TextDecoder === "undefined") { startPolling(""); return; }
    var g = gen, src = logSrc, s = { ctl: new AbortController(), reader: null };
    function current() { return stream === s && g === gen && src === logSrc; }
    function abandon() { clearTimeout(s.dog); if (stream === s) { stream = null; } try { s.ctl.abort(); } catch (e) {} }
    stream = s;
    setMsg("logMsg", "Đang kết nối…", "muted");
    api("/api/log/stream?last=500", { signal: s.ctl.signal, headers: { "Accept": "text/event-stream" } })
      .then(function (r) {
        if (!current()) { throw STALE; }
        if (r.status === 404 || r.status === 405 || r.status === 501 || r.status === 503 || !r.body || !r.body.getReader) {
          abandon();   // huỷ yêu cầu luồng (không để treo kết nối) rồi lùi về hỏi lại
          startPolling(r.status === 503 ? "Máy đang mở quá nhiều luồng" : "Không có luồng trực tiếp");
          throw STALE;
        }
        if (!r.ok) { throw new Error("HTTP " + r.status); }
        s.reader = r.body.getReader();
        logLines = []; setLogText();          // server gửi lại ?last= dòng gần nhất ngay sau khi mở
        setMsg("logMsg", "Đang nhận trực tiếp", "ok");
        var dirty = false;
        var parser = sseParser(function (type, data) {
          if (type === "message") { pushText(data); }
          else if (type === "clear") { logLines = []; }
          else if (type === "dropped") { logLines.push("… (bỏ qua " + data + " dòng)"); }
          else { return; }
          capLines();
          dirty = true;
        });
        // Máy gửi nhịp mỗi 15 giây. 50 giây không có byte nào: mạng đã đứt mà trình duyệt chưa biết (đổi Wi-Fi) -> nối lại.
        function beat() { clearTimeout(s.dog); s.dog = setTimeout(function () { if (current()) { lost("quiet"); } }, 50000); }
        beat();
        function pump() {
          return s.reader.read().then(function (x) {
            if (!current()) { throw STALE; }
            beat();
            dirty = false;
            if (x.done) { parser.end(); if (dirty) { setLogText(); } throw "done"; }
            parser.push(x.value);
            if (dirty) { setLogText(); }
            return pump();
          });
        }
        return pump();
      })
      .catch(lost);
    function lost(e) {
        if (e === STALE || !current()) { return; }
        abandon();
        if (!$("logAuto").checked) { return; }
        // Server đóng luồng (hết 30 phút, đăng xuất ở nơi khác…) -> nối lại; nếu phiên đã hết, lần nối sẽ nhận 401.
        var again = e === "done";
        setMsg("logMsg", again ? "Đang kết nối lại…" : "Mất luồng nhật ký — thử lại sau 2 giây", again ? "muted" : "err muted");
        streamRetry = setTimeout(function () {
          streamRetry = null;
          if (g === gen && src === logSrc && $("logAuto").checked) { startStream(); }
        }, again ? 1000 : 2000);
    }
  }
  function toggleAutoLog() {
    if ($("logAuto").checked) { startStream(); } else { stopLive(); setMsg("logMsg", ""); }
  }
  // Nobody looks at a page in the background: its stream is given back (the device has four for everybody) and opened again, with the last lines, when the page is seen.
  document.addEventListener("visibilitychange", function () {
    if (document.hidden) { if (stream || streamRetry) { stopLive(); } }
    else if (token && $("logAuto").checked && !stream && !streamRetry && !logTimer) { startStream(); }
  });
  function reloadLog() { if (stream || streamRetry) { startStream(); } else { loadLog(); } }

  // Only the newest question counts, whatever order the answers come in. pausing: a pause or resume is on its way; the button waits until the device has said how it stands.
  var statusSeq = 0, pausing = false, engineOn = false;
  function pauseState() { $("pauseBtn").textContent = paused ? "Tiếp tục" : "Tạm dừng"; $("pauseBtn").disabled = !engineOn || pausing; }
  function refresh() {
    var g = gen, me = ++statusSeq;
    setMsg("statusMsg", "");
    api("/api/status")
      .then(function (r) {
        if (!r.ok) { throw new Error("HTTP " + r.status); }
        return r.json();
      })
      .then(function (s) {
        if (g !== gen || me !== statusSeq) { return; }
        var html = "";
        html += "<dt>Engine</dt><dd>" + (s.engineRunning ? (s.enginePaused ? "Tạm dừng" : "Đang chạy") : "Rảnh") + "</dd>";
        paused = !!s.enginePaused; engineOn = !!s.engineRunning; pauseState();
        html += "<dt>Tác vụ bật</dt><dd>" + fmt(s.scheduledEnabled) + "</dd>";
        html += "<dt>Kế tiếp</dt><dd>" + fmt(s.nextRunName) + "</dd>";
        html += "<dt>Giờ kế tiếp</dt><dd>" + fmt(s.nextRunAt) + "</dd>";
        html += "<dt>Lần chạy gần nhất</dt><dd>" + fmt(s.lastRunName) + "</dd>";
        html += "<dt>Kết quả</dt><dd>" + (s.lastRunName ? (s.lastRunOK ? "OK" : "Lỗi") : "—") + "</dd>";
        $("statusList").innerHTML = html;
      })
      .catch(function (e) { if (e !== STALE && g === gen && me === statusSeq) { pauseState(); setMsg("statusMsg", "Không tải được trạng thái", "err muted"); } });
  }

  function run() {
    var code = $("script").value;
    if (!code.trim()) { setMsg("runMsg", "Chưa có mã để chạy", "err"); $("script").focus(); return; }
    var g = gen;
    $("runBtn").disabled = true; setMsg("runMsg", "Đang gửi…");
    var done = report("runMsg", "Đã bắt đầu", "err", function () { setTimeout(refresh, 800); });
    api("/api/run", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ script: code }) })
      .then(outcome)
      .then(function (res) { release("runBtn", g); done(res); },
            function (e) { release("runBtn", g); throw e; })
      .catch(netError("runMsg"));
  }

  function stopEngine() {
    api("/api/stop", { method: "POST" })
      .then(outcome)
      .then(report("statusMsg", "Đã yêu cầu dừng", "err muted", function () { setTimeout(refresh, 600); }))
      .catch(netError("statusMsg", "err muted"));
  }

  function togglePause() {
    if (pausing) { return; }
    var g = gen, net = netError("statusMsg", "err muted"), done = report("statusMsg", "", "err muted", function () {});
    pausing = true; statusSeq++; pauseState();                       // an answer that is on its way tells how it was before
    api(paused ? "/api/script/resume" : "/api/script/pause", { method: "POST" })
      .then(outcome)
      .then(function (res) { done(res); if (g !== gen) { return; } if (!res.ok) { pausing = false; pauseState(); return; } setTimeout(function () { if (g === gen) { pausing = false; refresh(); } }, 300); },
            function (e) { if (g === gen) { pausing = false; pauseState(); } throw e; })
      .catch(net);
  }

  // Đăng xuất NGAY trên trang (thế hệ mới), rồi báo máy chủ bằng token cũ — không chờ phản hồi. The device did not say yes: that is shown, its session may live on.
  function logout() {
    if (dirty() && !window.confirm("Đăng xuất và bỏ thay đổi chưa lưu của " + editing.name + "?")) { return; }
    var h = authHeaders();
    if (role === "admin") { kept = null; }              // viewer đăng xuất để quản trị vào lại: nội dung đang giữ vẫn còn
    showLoggedOut("");
    tellLogout(h);
  }
  function tellLogout(h) {
    var g = gen, over = false, timer = setTimeout(unsure, 8000);
    function unsure() {
      if (over || g !== gen) { return; }
      over = true; clearTimeout(timer);
      $("logoutRetry").onclick = function () { $("logoutNote").classList.add("hidden"); tellLogout(h); };
      $("logoutNote").classList.remove("hidden");
    }
    fetch("/api/logout", { method: "POST", headers: h }).then(function (r) { if (!r.ok && r.status !== 401) { throw new Error("HTTP " + r.status); } clearTimeout(timer); over = true; }).catch(unsure);
  }

  $("loginBtn").addEventListener("click", login);
  $("pw").addEventListener("keydown", function (e) { if (e.key === "Enter") { login(); } });
  $("refreshBtn").addEventListener("click", refresh);
  $("runBtn").addEventListener("click", run);
  $("stopBtn").addEventListener("click", stopEngine);
  $("pauseBtn").addEventListener("click", togglePause);
  $("logoutBtn").addEventListener("click", logout);
  window.addEventListener("beforeunload", function (e) { if (dirty() || kept) { e.preventDefault(); e.returnValue = ""; } });      // sang trang khác hoặc đóng thẻ khi chưa lưu
  $("scriptReload").addEventListener("click", function () { loadScripts(false); });
  $("scriptPick").addEventListener("click", pickScript);
  $("scriptRun").addEventListener("click", runSelected);
  $("scriptOpen").addEventListener("click", openSelected);
  $("scriptUp").addEventListener("click", goUp);
  $("scriptMkdir").addEventListener("click", newFolder);
  $("scriptNew").addEventListener("click", newScript);
  $("scriptRename").addEventListener("click", renameScript);
  $("scriptDelete").addEventListener("click", deleteScript);
  $("scriptUpload").addEventListener("click", function () { $("upFile").click(); });
  $("upFile").addEventListener("change", function () {
    var list = Array.prototype.slice.call($("upFile").files || []);
    $("upFile").value = "";
    uploadFiles(list);
  });
  $("scriptBox").addEventListener("dragover", function (e) { if (role === "admin" && e.dataTransfer) { e.preventDefault(); } });
  $("scriptBox").addEventListener("drop", function (e) {
    if (role !== "admin" || !e.dataTransfer) { return; }
    e.preventDefault();
    uploadFiles(e.dataTransfer.files);
  });
  $("editSave").addEventListener("click", saveScript);
  $("editCheck").addEventListener("click", checkSyntax);
  ["keyup", "click", "focus", "select"].forEach(function (ev) { $("editText").addEventListener(ev, queueHi); });
  $("editText").addEventListener("input", function (e) { electric(e); queueHi(); });
  $("editHiOn").addEventListener("change", queueHi);
  $("editText").addEventListener("scroll", syncScroll);
  // Bố cục đổi mà không có sự kiện gõ/cuộn (kéo giãn textarea, xoay máy, cỡ chữ): đo lại bước dòng + đặt lại vị trí vạch
  // dòng/cột số (R21-04). CHỈ hình học, gộp theo khung — không đếm lại dòng, không tách token/dựng lại lớp phủ (R22-03).
  var geomQueued = false;
  function relayout() {
    pitchKey = "";
    if (geomQueued) { return; }
    geomQueued = true;
    var f = function () { geomQueued = false; syncScroll(); };
    if (window.requestAnimationFrame) { window.requestAnimationFrame(f); } else { setTimeout(f, 16); }
  }
  if (window.ResizeObserver) { new window.ResizeObserver(relayout).observe($("editText")); }
  window.addEventListener("resize", relayout);
  // Ctrl-S / Cmd-S trong khung soạn = Lưu (như trình soạn của script_edit gốc), không mở hộp lưu của trình duyệt.
  $("editText").addEventListener("keydown", function (e) {
    if ((e.ctrlKey || e.metaKey) && (e.key === "s" || e.key === "S")) {
      e.preventDefault();
      if (!$("editSave").disabled) { saveScript(); }
      return;
    }
    if (editKey(e)) { queueHi(); }
  });
  $("editRun").addEventListener("click", runEditor);
  $("editClose").addEventListener("click", function () { closeEditor(); });
  CONF.forEach(function (k) { $("conf_" + k).addEventListener("change", saveConf); });
  $("confRetry").addEventListener("click", function () { if (!confBusy) { loadConf(false); } });
  $("logReload").addEventListener("click", reloadLog);
  $("logClear").addEventListener("click", clearLog);
  $("logAuto").addEventListener("change", toggleAutoLog);

  // In the local network the device may let the page in without a password (setting of the app).
  var lastOpen = 0;
  function openLogin(message) {
    showLoggedOut(message);
    if (Date.now() - lastOpen < 5000) { return; }          // let in and refused again at once: ask for the password instead of going round in circles
    lastOpen = Date.now();
    var g = gen, attempt = ++loginSeq;
    fetch("/api/login", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ password: "" }) })
      .then(function (r) { return r.ok ? r.json() : null; })
      .then(function (j) {
        if (!j || !j.token || token || g !== gen || attempt !== loginSeq) { return; }
        token = j.token; role = j.role || "";
        if (ss(function (s) { s.setItem("moc_token", token); s.setItem("moc_role", role); return true; }) !== true) {
          ss(function (s) { s.removeItem("moc_token"); s.removeItem("moc_role"); });
        }
        setMsg("loginMsg", ""); showLoggedIn();
      }).catch(function () {});
  }
  if (token) { showLoggedIn(); } else { openLogin(""); }
})();
</script>
</body>
</html>
"""#
}
