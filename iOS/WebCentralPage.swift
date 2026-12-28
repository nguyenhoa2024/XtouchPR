import Foundation

/// Trang "Điều khiển tập trung" tại /cc (= cc.html gốc: tìm thiết bị trong LAN, chạy/dừng script, gửi tệp, xem trạng thái cho nhiều máy).
/// Tự viết. Khác gốc: trình duyệt KHÔNG nối thẳng tới từng máy (WebSocket 46969, không mật khẩu) — mọi lệnh đi qua máy này
/// (/api/cc/*, admin) và máy XtouchPR phải đăng nhập bằng mật khẩu admin của chính nó. Bỏ phần "授权/UDID/序列号" (license và định danh
/// của bản gốc, không có trên iOS không jailbreak).
enum WebCentralPage {
    static let html = #"""
<!DOCTYPE html>
<html lang="vi">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>XtouchPR • Điều khiển tập trung</title>
<style>
  body { margin: 0 auto; max-width: 980px; }
  h1 { font-size: 1.3rem; } h2 { font-size: 1.05rem; margin: 0 0 8px; }
  section { border: 1px solid; border-radius: 12px; padding: 12px 16px; margin: 12px 0; }
  input[type=text], input[type=password], textarea, select { font: inherit; box-sizing: border-box; padding: 8px; border: 1px solid rgba(128,128,128,.4); background: transparent; color: inherit; }
  textarea { width: 100%; min-height: 130px; font-family: ui-monospace, monospace; }
  button { font: inherit; padding: 8px 14px; border: 0; background: var(--tint); color: #fff; cursor: pointer; }
  button.secondary { background: rgba(128,128,128,.25); color: inherit; }
  button:disabled { opacity: .5; cursor: not-allowed; }
  .row { display: flex; gap: 8px; align-items: center; flex-wrap: wrap; margin: 8px 0; }
  .grow { flex: 1; min-width: 12em; }
  .muted { opacity: .7; font-size: .9rem; } .err { color: #ff453a; } .ok { color: #30d158; } .hidden { display: none; }
  .wrap { overflow-x: auto; }
  table { border-collapse: collapse; width: 100%; }
  th, td { padding: 8px; border-bottom: 1px solid rgba(128,128,128,.25); text-align: left; vertical-align: top; }
  tbody tr.on { background: rgba(0,150,150,.14); }
  td.state { white-space: pre-wrap; word-break: break-word; max-width: 420px; }
  pre { max-height: 300px; overflow: auto; white-space: pre-wrap; word-break: break-word; font-family: ui-monospace, monospace; font-size: .85rem; }
  .drop { border: 2px dashed rgba(128,128,128,.5); border-radius: 12px; padding: 18px; text-align: center; }
  .drop.over { border-color: var(--tint); background: rgba(0,150,150,.1); }
  /* Điện thoại: mỗi thiết bị là một thẻ thay cho hàng bảng. */
  @media (max-width: 599px) {
    thead { display: none; } tbody tr { display: grid; grid-template-columns: auto 1fr auto; gap: 2px 10px; padding: 8px 0; border-bottom: 1px solid rgba(128,128,128,.25); }
    td { border: 0; padding: 2px 4px; } td.info { grid-column: 2; } td.state { grid-column: 1 / -1; max-width: none; } td.act { grid-column: 3; grid-row: 1; }
  }
/*THEME*/
</style>
<!--UI-->
</head>
<body class="cols">
<!--NAV-->
<h1>Điều khiển tập trung</h1>
<p id="needLogin" class="err hidden">Cần đăng nhập quyền admin ở <a href="/">trang Web Control</a> (cùng thẻ trình duyệt).</p>

<section id="deviceBox" class="half tall">
  <h2>Thiết bị (<span id="count">0</span>)</h2>
  <div class="row">
    <button id="scan">Quét mạng</button>
    <button class="secondary" id="all">Chọn tất cả</button>
    <button class="secondary" id="stateBtn">Lấy trạng thái</button>
    <button class="secondary" id="udids">Chép UDID</button>
    <button class="secondary" id="serials">Chép số sê-ri</button>
    <span id="scanMsg" class="muted" role="status"></span>
  </div>
  <textarea id="facts" class="hidden" rows="4" readonly spellcheck="false" translate="no" aria-label="Danh sách đã chép"></textarea>
  <div class="row">
    <input type="text" id="addr" class="grow" placeholder="Thêm bằng tay: 192.168.1.20 hoặc 192.168.1.20:46980" aria-label="Địa chỉ thiết bị" autocapitalize="off" spellcheck="false">
    <label><input type="checkbox" id="native" checked> XtouchPR</label>
    <button class="secondary" id="add">Thêm</button>
  </div>
  <div class="wrap"><table><thead><tr><th><span aria-label="Chọn">✓</span></th><th>Thiết bị</th><th>Địa chỉ</th><th>Kết quả</th><th></th></tr></thead><tbody id="list"></tbody></table></div>
  <p class="muted">Bỏ dấu "XtouchPR" khi thêm máy chạy dịch vụ gốc (cổng 46952, không mật khẩu). Chuột phải hoặc chạm giữ một máy để mở menu.</p>
</section>

<section id="runBox" class="half">
  <h2>Chạy script</h2>
  <div class="row"><label class="grow">Mật khẩu admin của các máy XtouchPR <input type="password" id="pw" class="grow" autocomplete="off" style="width:100%"></label></div>
  <p class="muted">Mật khẩu chỉ gửi tới các máy đã chọn để lấy phiên, không lưu trên đĩa hay trong trình duyệt.</p>
  <textarea id="script" aria-label="Mã Lua" spellcheck="false" placeholder="sys.log('xin chào từ ' .. device.name())"></textarea>
  <div class="row"><input type="text" id="args" class="grow" placeholder='Tham số (JSON, tuỳ chọn) — vd. {"nhom":1}; đọc bằng utils.launch_args()' aria-label="Tham số" spellcheck="false"></div>
  <div class="row">
    <button id="run">Chạy trên máy đã chọn</button>
    <button class="secondary" id="stop">Dừng</button>
    <button class="secondary" id="pause">Tạm dừng</button>
    <button class="secondary" id="resume">Tiếp tục</button>
    <button class="secondary" id="log">Nhật ký</button>
  </div>
  <p id="runMsg" class="muted" role="status"></p>
  <pre id="logs" class="hidden"></pre>
</section>

<section id="fileBox" class="half">
  <h2>Gửi tệp</h2>
  <div id="drop" class="drop"><p>Kéo thả tệp vào đây (≤ 32 MiB)</p><button class="secondary" id="choose">Chọn tệp…</button><input type="file" id="file" class="hidden" aria-label="Tệp để gửi"></div>
  <div class="row"><label class="grow">Thư mục đích <input type="text" id="to" value="lua/scripts" class="grow" spellcheck="false" autocapitalize="off"></label>
    <button id="send" disabled>Gửi tới máy đã chọn</button></div>
  <p id="fileMsg" class="muted" role="status">Chưa chọn tệp.</p>
  <p id="tmpMsg" class="muted" role="status"></p>
</section>

<script>
(window.MocStart || function (f) { f(); })(function () {
  "use strict";
  var $ = function (id) { return document.getElementById(id); };
  function ss(k) { try { return window.sessionStorage.getItem(k) || ""; } catch (e) { return ""; } }
  var token = ss("moc_token"), admin = ss("moc_role") === "admin" && !!token;
  var devices = [], chosen = {}, file = null, busy = false, seq = 0, UI = window.MocUI || null;
  // The button that tries again, behind the message of what failed; the next message takes it away.
  function again(id, f) {
    var b = $(id).nextElementSibling;
    if (b && b.classList.contains("again")) { b.remove(); }
    if (!f) { return; }
    b = document.createElement("button"); b.type = "button"; b.className = "secondary again"; b.textContent = "Thử lại"; b.addEventListener("click", function () { again(id); f(); }); $(id).insertAdjacentElement("afterend", b);
  }
  function msg(id, t, c) { again(id); $(id).textContent = t; $(id).className = c || "muted"; }
  function lock(on) { busy = on; ["scan", "stateBtn", "udids", "serials", "run", "stop", "pause", "resume", "log", "add"].forEach(function (i) { $(i).disabled = on || !admin; }); $("send").disabled = on || !admin || !file; ["all", "choose"].forEach(function (i) { $(i).disabled = !admin; }); }
  // Kiểm ĐỦ khuôn của từng máy trước khi thay danh sách.
  function valid(list) {
    return Array.isArray(list) && list.every(function (d) {
      return !!d && typeof d === "object" && d.id !== "" && ["id", "ip", "name", "model", "version", "system", "state"].every(function (k) { return typeof d[k] === "string"; }) &&
        typeof d.login === "boolean" && typeof d.ok === "boolean" && typeof d.port === "number" && d.port % 1 === 0 && d.port > 0 && d.port < 65536;
    });
  }

  // Phản hồi {code, message, data}; HTTP 401 -> yêu cầu đăng nhập lại. Ném Error có nội dung hiển thị được.
  function failed(r, text) { var e = new Error(text); e.status = r.status; return e; }
  function api(method, path, body, raw) {
    var h = { "Authorization": "Bearer " + token };
    if (body !== undefined && !raw) { h["Content-Type"] = "application/json"; }
    return fetch(path, { method: method, headers: h, body: body === undefined ? undefined : raw ? body : JSON.stringify(body) }).then(function (r) {
      if (r.status === 401) { expire(); throw new Error("Phiên hết hạn — đăng nhập lại"); }
      if (r.status === 204) { return null; }
      return r.json().then(function (j) {
        if (!r.ok || !j || typeof j !== "object" || j.code) { throw failed(r, (j && (j.message || j.error)) || "HTTP " + r.status); }
        return j.data;
      }, function () { throw failed(r, "HTTP " + r.status); });
    }, function () { throw new Error("Lỗi mạng"); });
  }
  // Phiên hết hạn: khoá mọi nút, đóng menu, bỏ danh sách máy — không thao tác nào còn gọi được cho tới khi đăng nhập lại.
  function expire() { admin = false; seq++; if (UI) { UI.close(); } devices = []; chosen = {}; file = null; msg("fileMsg", ""); render(); $("needLogin").classList.remove("hidden"); lock(busy); }
  // Một thao tác đổi danh sách tại một thời điểm; phản hồi của lần gọi cũ hơn (vd. danh sách lúc mở trang) không đè lần mới. Trả về luôn mở khoá, kể cả khi `use` ném lỗi.
  function list(p, id, use, quiet) {
    var me = ++seq;
    if (!quiet) { lock(true); }
    return p.then(function (d) {
      if (!valid(d)) { throw new Error("Phản hồi không hợp lệ"); }
      if (me === seq) { take(d); if (use) { use(d); } }
    }).catch(function (e) { if (me === seq || !admin) { msg(id, e.message, "err"); } }).then(function () { if (!quiet) { lock(false); } });
  }
  function ids() { return devices.filter(function (d) { return chosen[d.id]; }).map(function (d) { return d.id; }); }

  function render() {
    var tb = $("list");
    while (tb.firstChild) { tb.removeChild(tb.firstChild); }
    devices.forEach(function (d) {
      var tr = document.createElement("tr"), box = document.createElement("input"), c = [], more = document.createElement("button");
      function td(cls) { var t = document.createElement("td"); if (cls) { t.className = cls; } tr.appendChild(t); c.push(t); return t; }
      function line(p, text, cls) { var s = document.createElement("div"); s.textContent = text; if (cls) { s.className = cls; } p.appendChild(s); }
      tr.className = chosen[d.id] ? "on" : "";
      box.type = "checkbox"; box.checked = !!chosen[d.id]; box.setAttribute("aria-label", "Chọn " + d.name);
      box.addEventListener("change", function () { chosen[d.id] = box.checked; tr.className = box.checked ? "on" : ""; count(); });
      td().appendChild(box);
      var info = td("info"); line(info, d.name || d.ip); line(info, [d.model, d.system && "iOS " + d.system, d.version && "v" + d.version].filter(Boolean).join(" · "), "muted");
      line(td("info"), d.ip + ":" + d.port + (d.login ? "" : " · dịch vụ gốc"));
      var st = td("state"); st.textContent = d.state; st.className = "state" + (d.state ? (d.ok ? " ok" : " err") : "");
      more.className = "secondary"; more.textContent = "⋯"; more.setAttribute("aria-haspopup", "menu"); more.setAttribute("aria-label", "Thao tác " + d.name);
      more.addEventListener("click", function () { if (UI) { var r = more.getBoundingClientRect(); UI.show(r.left, r.bottom + 4, menu(d), more, true); } });
      td("act").appendChild(more);
      tb.appendChild(tr);
    });
    count();
  }
  function count() { var n = ids().length; $("count").textContent = devices.length + (n ? ", chọn " + n : ""); $("all").textContent = devices.length && n === devices.length ? "Bỏ chọn tất cả" : "Chọn tất cả"; }
  function take(list) { devices = list; var keep = {}; devices.forEach(function (d) { if (chosen[d.id]) { keep[d.id] = true; } }); chosen = keep; render(); }
  function menu(d) {
    if (!admin || busy) { return [{ label: admin ? "Đang bận…" : "Cần đăng nhập", disabled: true, run: function () {} }]; }
    function one(a, extra) { return function () { act(a, [d.id], extra); }; }
    return [{ label: "Trạng thái", run: one("state") }, { label: "Chạy script đang soạn", run: function () { runScript([d.id]); } },
            { label: "Dừng", run: one("stop") }, { label: "Nhật ký", run: one("log") }, null,
            { label: "Mở Web Control của máy", disabled: !d.login, run: function () { window.open((d.tls === true ? "https://" : "http://") + d.ip + ":" + d.port + "/", "_blank", "noopener"); } },
            { label: "Bỏ khỏi danh sách", danger: true, run: function () { list(api("DELETE", "/api/cc/devices?id=" + encodeURIComponent(d.id)), "scanMsg", function () { msg("scanMsg", "Đã bỏ " + (d.name || d.ip)); }); } }];
  }

  function act(action, targets, extra, where, password, use) {
    var id = where || "runMsg", body = { devices: targets, action: action, password: password === undefined ? $("pw").value : password }, k, me;
    if (busy || !admin) { return Promise.resolve(false); }
    if (!targets.length) { msg(id, "Chưa chọn máy nào", "err"); return Promise.resolve(false); }
    for (k in extra || {}) { body[k] = extra[k]; }
    lock(true); me = ++seq; msg(id, "Đang gửi tới " + targets.length + " máy…");
    return api("POST", "/api/cc/run", body).then(function (r) {
      if (!r || typeof r.results !== "object" || !r.results || !valid(r.devices)) { throw new Error("Phản hồi không hợp lệ"); }
      var res = r.results, bad = targets.filter(function (t) { return !res[t] || !res[t].ok; }).length;
      if (me === seq) { take(r.devices); }
      msg(id, bad ? (targets.length - bad) + "/" + targets.length + " máy thành công — xem cột Kết quả" : "Xong trên " + targets.length + " máy", bad ? "err" : "ok");
      if (use) { use(res); }
      if (action === "log") {
        $("logs").classList.remove("hidden");
        $("logs").textContent = devices.filter(function (d) { return res[d.id]; }).map(function (d) { return "── " + (d.name || d.ip) + " ──\n" + res[d.id].text; }).join("\n\n");
      }
      return !bad;
    }).catch(function (e) { msg(id, e.message, "err"); return false; }).then(function (ok) { lock(false); return ok; });
  }
  // UDIDs or serial numbers, one device a line, of the chosen devices or of all: asked anew, shown below the buttons and copied. The clipboard may be closed to a page that waited for an answer: then the text stands there, marked.
  function facts(key) {
    var t = ids().length ? ids() : devices.map(function (d) { return d.id; }), box = $("facts");
    box.classList.add("hidden"); box.value = "";
    act("facts", t, null, "scanMsg", undefined, function (r) {
      var l = devices.map(function (d) { return t.indexOf(d.id) >= 0 && r[d.id] && r[d.id].ok === true && typeof r[d.id][key] === "string" ? r[d.id][key] : ""; }).filter(Boolean), bad = t.length - l.length;
      if (!l.length) { msg("scanMsg", "Không máy nào trả lời — xem cột Kết quả", "err"); return; }
      box.value = l.join("\n"); box.classList.remove("hidden");
      function say(ok) { msg("scanMsg", (ok ? "Đã chép: " : "Chép bằng tay danh sách bên dưới: ") + l.length + "/" + t.length, bad || !ok ? "err" : "ok"); }
      function old() { var ok = false; box.focus(); box.select(); try { ok = document.execCommand("copy"); } catch (e) { /* not allowed */ } say(ok); }
      if (window.navigator.clipboard && window.isSecureContext) { window.navigator.clipboard.writeText(box.value).then(function () { say(true); }, old); } else { old(); }
    });
  }
  function runScript(targets) {
    var a = $("args").value.trim(), extra = { script: $("script").value };
    if (!extra.script.trim()) { msg("runMsg", "Chưa có mã để chạy", "err"); return; }
    if (a) { try { extra.args = JSON.parse(a); } catch (e) { extra.args = null; } if (!extra.args || typeof extra.args !== "object") { msg("runMsg", "Tham số phải là đối tượng hoặc mảng JSON", "err"); return; } }
    act("spawn", targets, extra);
  }
  function pick(f) {
    if (!f || !admin) { return; }
    // Bỏ luôn tệp chọn trước: không để nút Gửi gửi nhầm tệp cũ sau khi tệp mới bị từ chối.
    if (f.size > 32 * 1024 * 1024) { file = null; msg("fileMsg", f.name + " quá 32 MiB — chưa chọn tệp nào", "err"); lock(busy); return; }
    file = f; msg("fileMsg", f.name + " · " + f.size + " byte"); lock(busy);
  }
  // Gửi tệp: tải lên máy này (caches/) rồi máy này chuyển tới các máy đã chọn; xong xoá bản tạm.
  function send() {
    // Chụp mọi tham số lúc bấm Gửi: sửa ô đích/mật khẩu trong lúc tải lên không đổi lần gửi đang chạy.
    var t = ids(), f = file, to = $("to").value.trim() || "lua/scripts", pw = $("pw").value, dir = "caches/cc-" + Date.now().toString(36) + "-" + Math.random().toString(36).slice(2, 12), made = false, path = dir + "/" + (f ? f.name.replace(/[\/\\\u0000]/g, "_") : "");
    if (!f || busy) { return; }
    if (!t.length) { msg("fileMsg", "Chưa chọn máy nào", "err"); return; }
    lock(true); msg("fileMsg", "Đang tải lên máy này…");
    api("PUT", "/api/file?directory&path=" + encodeURIComponent(dir)).then(function () { made = true; return api("PUT", "/write_file?filename=" + encodeURIComponent(path), f, true); }, function (e) { made = !e.status; throw e; }).then(function () {      // no answer at all: the folder may be there
      lock(false);
      return act("file", t, { source: path, to: to }, "fileMsg", pw);
    }).catch(function (e) { lock(false); msg("fileMsg", e.message, "err"); }).then(function () { if (made) { junk.push(dir); return tidy(); } });
  }
  // The copies on this device that have done their work. One that cannot be deleted is said apart from the result of the sending, and can be tried again; one that is gone already is no failure.
  var junk = [];
  function tidy() {
    var l = junk.splice(0), why = "";
    return l.reduce(function (p, d) { return p.then(function () { return api("DELETE", "/api/file?path=" + encodeURIComponent(d)); }).catch(function (e) { if (e.status !== 404) { junk.push(d); why = e.message; } }); }, Promise.resolve())
      .then(function () { msg("tmpMsg", junk.length ? "Chưa xoá được bản tạm trên máy này. " + why : "", junk.length ? "err" : "muted"); if (junk.length) { again("tmpMsg", tidy); } });
  }

  $("scan").addEventListener("click", function () {
    if (busy) { return; }
    msg("scanMsg", "Đang quét mạng nội bộ…");
    list(api("POST", "/api/cc/scan", {}), "scanMsg", function (d) { msg("scanMsg", d.length ? "Tìm thấy " + d.length + " máy" : "Không thấy máy nào — máy kia cần mở XtouchPR và bật Web Control", d.length ? "ok" : "muted"); });
  });
  $("add").addEventListener("click", function () {
    if (busy || !admin) { return; }
    var a = $("addr").value;
    list(api("POST", "/api/cc/devices", { address: a.trim(), native: $("native").checked }), "scanMsg", function () { if ($("addr").value === a) { $("addr").value = ""; } msg("scanMsg", "Đã thêm", "ok"); });
  });
  $("addr").addEventListener("keydown", function (e) { if (e.key === "Enter") { $("add").click(); } });
  $("all").addEventListener("click", function () { var on = ids().length !== devices.length; chosen = {}; if (on) { devices.forEach(function (d) { chosen[d.id] = true; }); } render(); });
  $("stateBtn").addEventListener("click", function () { act("state", ids().length ? ids() : devices.map(function (d) { return d.id; }), null, "scanMsg"); });
  $("udids").addEventListener("click", function () { facts("udid"); }); $("serials").addEventListener("click", function () { facts("serial"); });
  $("run").addEventListener("click", function () { runScript(ids()); });
  ["stop", "pause", "resume", "log"].forEach(function (a) { $(a).addEventListener("click", function () { act(a, ids(), a === "log" ? { lines: 100 } : null); }); });
  $("choose").addEventListener("click", function () { $("file").click(); });
  $("file").addEventListener("change", function () { pick($("file").files && $("file").files[0]); $("file").value = ""; });
  ["dragover", "dragenter"].forEach(function (n) { $("drop").addEventListener(n, function (e) { e.preventDefault(); $("drop").classList.add("over"); }); });
  ["dragleave", "drop"].forEach(function (n) { $("drop").addEventListener(n, function (e) { e.preventDefault(); $("drop").classList.remove("over"); }); });
  $("drop").addEventListener("drop", function (e) { pick(e.dataTransfer && e.dataTransfer.files[0]); });
  $("send").addEventListener("click", send);
  if (UI) {
    UI.menu($("list"), function (e) {
      var n = e.target;
      while (n && n.parentNode !== $("list")) { n = n.parentNode; }
      var i = n ? Array.prototype.indexOf.call($("list").children, n) : -1;
      return i < 0 ? null : { items: menu(devices[i]), from: n.querySelector("button") };
    });
  }
  function first() { msg("scanMsg", ""); var ok = false; list(api("GET", "/api/cc/devices").then(function (d) { ok = valid(d); return d; }), "scanMsg", null, true).then(function () { if (!ok && admin && $("scanMsg").className === "err") { again("scanMsg", first); } }); }
  lock(false);
  if (!admin) { $("needLogin").classList.remove("hidden"); } else { first(); }
  window.MocCC = { state: function () { return { devices: devices, chosen: chosen, file: file, busy: busy }; } };
});
</script>
</body>
</html>
"""#
}
