import Foundation

// Trang điều khiển phục vụ tại "/". Tĩnh, tự chứa, KHÔNG tải tài nguyên ngoài (an toàn + chạy offline LAN).
// JS gọi /api/* với token Bearer lưu trong sessionStorage. Dùng raw string để không bị Swift xử lý escape.
enum WebControlPage {
    static let html = #"""
<!DOCTYPE html>
<html lang="vi">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>XtouchPR • Web Control</title>
<style>
  :root { color-scheme: light dark; }
  body { font-family: -apple-system, system-ui, sans-serif; margin: 0; padding: 16px; max-width: 760px; margin: 0 auto; }
  h1 { font-size: 1.3rem; }
  section { border: 1px solid rgba(128,128,128,.3); border-radius: 12px; padding: 12px 16px; margin: 12px 0; }
  input, textarea, button { font: inherit; }
  input, textarea { width: 100%; box-sizing: border-box; padding: 8px; border-radius: 8px;
    border: 1px solid rgba(128,128,128,.4); background: transparent; color: inherit; }
  textarea { min-height: 160px; font-family: ui-monospace, monospace; }
  button { padding: 8px 16px; border-radius: 8px; border: 0; background: #0a84ff; color: #fff; cursor: pointer; }
  button.secondary { background: rgba(128,128,128,.25); color: inherit; }
  button:disabled { opacity: .5; cursor: not-allowed; }
  .row { display: flex; gap: 8px; align-items: center; flex-wrap: wrap; }
  .muted { opacity: .7; font-size: .9rem; }
  .err { color: #ff453a; }
  .ok { color: #30d158; }
  .hidden { display: none; }
  dl { display: grid; grid-template-columns: auto 1fr; gap: 4px 12px; margin: 0; }
  dt { opacity: .7; } dd { margin: 0; text-align: right; font-variant-numeric: tabular-nums; }
</style>
</head>
<body>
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
</section>

<section id="panel" class="hidden">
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
    <span role="status" id="statusMsg" class="muted"></span>
  </div>
</section>

<section id="runBox" class="hidden">
  <h2>Chạy script Lua</h2>
  <textarea aria-label="Script Lua" id="script" placeholder="sys.log('xin chào từ web')"></textarea>
  <div class="row" style="margin-top:8px">
    <button id="runBtn">Chạy</button>
    <span role="status" id="runMsg" class="muted"></span>
  </div>
</section>

<script>
(function () {
  "use strict";
  var token = sessionStorage.getItem("moc_token") || "";
  var role = sessionStorage.getItem("moc_role") || "";
  var $ = function (id) { return document.getElementById(id); };

  function authHeaders(extra) {
    var h = extra || {};
    if (token) h["Authorization"] = "Bearer " + token;
    return h;
  }

  function showLoggedIn() {
    $("loginBox").classList.add("hidden");
    $("panel").classList.remove("hidden");
    $("roleTag").textContent = "Vai trò: " + role;
    if (role === "admin") { $("runBox").classList.remove("hidden"); }
    else { $("runBox").classList.add("hidden"); $("stopBtn").classList.add("hidden"); }
    refresh();
  }
  function showLoggedOut(msg) {
    token = ""; role = "";
    sessionStorage.removeItem("moc_token"); sessionStorage.removeItem("moc_role");
    $("panel").classList.add("hidden"); $("runBox").classList.add("hidden");
    $("loginBox").classList.remove("hidden");
    $("loginMsg").textContent = msg || "";
    $("loginMsg").className = msg ? "err" : "muted";
  }

  function login() {
    var pw = $("pw").value;
    if (!pw) { return; }
    $("loginBtn").disabled = true; $("loginMsg").textContent = "Đang kiểm tra…"; $("loginMsg").className = "muted";
    fetch("/api/login", { method: "POST", headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ password: pw }) })
      .then(function (r) { return r.json().then(function (j) { return { ok: r.ok, j: j }; }); })
      .then(function (res) {
        $("loginBtn").disabled = false;
        if (res.ok && res.j.token) {
          token = res.j.token; role = res.j.role || "";
          sessionStorage.setItem("moc_token", token); sessionStorage.setItem("moc_role", role);
          $("pw").value = ""; $("loginMsg").textContent = "";
          showLoggedIn();
        } else {
          $("loginMsg").textContent = (res.j && res.j.error) || "Đăng nhập thất bại";
          $("loginMsg").className = "err";
        }
      })
      .catch(function () { $("loginBtn").disabled = false; $("loginMsg").textContent = "Lỗi mạng"; $("loginMsg").className = "err"; });
  }

  function fmt(v) { return (v === null || v === undefined || v === "") ? "—" : v; }

  function refresh() {
    $("statusMsg").textContent = "";
    fetch("/api/status", { headers: authHeaders() })
      .then(function (r) {
        if (r.status === 401) { showLoggedOut("Phiên đã hết hạn, hãy đăng nhập lại."); return null; }
        return r.json();
      })
      .then(function (s) {
        if (!s) { return; }
        var html = "";
        html += "<dt>Engine</dt><dd>" + (s.engineRunning ? "Đang chạy" : "Rảnh") + "</dd>";
        html += "<dt>Tác vụ bật</dt><dd>" + fmt(s.scheduledEnabled) + "</dd>";
        html += "<dt>Kế tiếp</dt><dd>" + fmt(s.nextRunName) + "</dd>";
        html += "<dt>Giờ kế tiếp</dt><dd>" + fmt(s.nextRunAt) + "</dd>";
        html += "<dt>Lần chạy gần nhất</dt><dd>" + fmt(s.lastRunName) + "</dd>";
        html += "<dt>Kết quả</dt><dd>" + (s.lastRunName ? (s.lastRunOK ? "OK" : "Lỗi") : "—") + "</dd>";
        $("statusList").innerHTML = html;
      })
      .catch(function () { $("statusMsg").textContent = "Không tải được trạng thái"; $("statusMsg").className = "err muted"; });
  }

  function run() {
    var code = $("script").value;
    if (!code.trim()) { return; }
    $("runBtn").disabled = true; $("runMsg").textContent = "Đang gửi…"; $("runMsg").className = "muted";
    fetch("/api/run", { method: "POST", headers: authHeaders({ "Content-Type": "application/json" }),
      body: JSON.stringify({ script: code }) })
      .then(function (r) { return r.json().then(function (j) { return { ok: r.ok, j: j }; }); })
      .then(function (res) {
        $("runBtn").disabled = false;
        if (res.ok) { $("runMsg").textContent = "Đã bắt đầu"; $("runMsg").className = "ok"; setTimeout(refresh, 800); }
        else { $("runMsg").textContent = (res.j && res.j.error) || "Thất bại"; $("runMsg").className = "err"; }
      })
      .catch(function () { $("runBtn").disabled = false; $("runMsg").textContent = "Lỗi mạng"; $("runMsg").className = "err"; });
  }

  function stopEngine() {
    fetch("/api/stop", { method: "POST", headers: authHeaders() })
      .then(function () { $("statusMsg").textContent = "Đã yêu cầu dừng"; setTimeout(refresh, 600); });
  }

  function logout() {
    fetch("/api/logout", { method: "POST", headers: authHeaders() }).finally(function () { showLoggedOut(""); });
  }

  $("loginBtn").addEventListener("click", login);
  $("pw").addEventListener("keydown", function (e) { if (e.key === "Enter") { login(); } });
  $("refreshBtn").addEventListener("click", refresh);
  $("runBtn").addEventListener("click", run);
  $("stopBtn").addEventListener("click", stopEngine);
  $("logoutBtn").addEventListener("click", logout);

  if (token) { showLoggedIn(); } else { showLoggedOut(""); }
})();
</script>
</body>
</html>
"""#
}
