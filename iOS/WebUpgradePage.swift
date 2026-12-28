import Foundation

/// Trang "Cập nhật" tại /upgrade và /update (= upgrade.html / update.html gốc). Bản gốc gửi .deb/.tipa cho daemon root tự cài; trên iOS không
/// jailbreak ứng dụng không cài được gói -> trang nhận gói (kéo thả/chọn), kiểm nội dung, so phiên bản rồi hướng dẫn cài bằng tay.
enum WebUpgradePage {
    static let html = #"""
<!DOCTYPE html>
<html lang="vi">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>XtouchPR • Cập nhật</title>
<style>
  body { margin: 0 auto; max-width: 760px; }
  h1 { font-size: 1.3rem; } h2 { font-size: 1.05rem; margin: 0 0 8px; }
  section { border: 1px solid; border-radius: 12px; padding: 12px 16px; margin: 12px 0; }
  button { font: inherit; padding: 8px 14px; border: 0; background: var(--tint); color: #fff; cursor: pointer; }
  button.secondary { background: rgba(128,128,128,.25); color: inherit; }
  button:disabled { opacity: .5; cursor: not-allowed; }
  .row { display: flex; gap: 8px; align-items: center; flex-wrap: wrap; margin: 8px 0; }
  .muted { opacity: .7; font-size: .9rem; } .err { color: #ff453a; } .ok { color: #30d158; } .hidden { display: none; }
  dl { display: grid; grid-template-columns: auto 1fr; gap: 4px 14px; margin: 0; } dt { opacity: .7; } dd { margin: 0; word-break: break-word; }
  .drop { border: 2px dashed rgba(128,128,128,.5); border-radius: 12px; padding: 26px 16px; text-align: center; }
  .drop.over { border-color: var(--tint); background: rgba(0,150,150,.1); }
  progress { width: 100%; height: 10px; }
  li { margin: 10px 0; }
/*THEME*/
</style>
<!--UI-->
</head>
<body class="cols">
<!--NAV-->
<h1>Cập nhật ứng dụng</h1>
<p id="needLogin" class="err hidden">Cần đăng nhập quyền admin ở <a href="/">trang Web Control</a> (cùng thẻ trình duyệt).</p>

<section class="half">
  <h2>Bản đang chạy</h2>
  <dl><dt>Ứng dụng</dt><dd id="appName">—</dd><dt>Phiên bản</dt><dd id="appVer">—</dd><dt>Loại gói</dt><dd>.tipa / .ipa</dd></dl>
</section>

<section class="half tall">
  <h2>Gửi gói từ máy tính</h2>
  <div id="drop" class="drop"><p>Kéo thả gói .tipa / .ipa vào đây</p><button id="choose">Chọn gói…</button><input type="file" id="file" class="hidden" accept=".tipa,.ipa" aria-label="Gói cập nhật"></div>
  <div class="row hidden" id="progBox"><progress id="prog" max="100" value="0" aria-label="Tiến độ tải lên"></progress><button class="secondary" id="cancel">Huỷ</button></div>
  <p id="msg" class="muted" role="status"></p>
  <p id="busyMsg" class="err" role="status"></p>
  <p id="guide" class="muted">Trên thiết bị: mở Tệp → updates → giữ vào gói → Chia sẻ → TrollStore (hoặc cài lại bằng công cụ ký đã dùng). iOS không cho XtouchPR tự cài.</p>
</section>

<section class="half">
  <h2>Gói trên máy (Tệp → updates)</h2>
  <ul id="list"></ul>
  <p id="listMsg" class="muted">Chưa có gói nào.</p>
</section>

<script>
(window.MocStart || function (f) { f(); })(function () {
  "use strict";
  var $ = function (id) { return document.getElementById(id); };
  function ss(k) { try { return window.sessionStorage.getItem(k) || ""; } catch (e) { return ""; } }
  var token = ss("moc_token"), admin = ss("moc_role") === "admin" && !!token, xhr = null, current = "", seq = 0, packages = [], deleting = false;
  // One thing at a time with the packages: while one is sent none is deleted, and the other way round.
  function lock() { if (!xhr && !deleting) { msg("busyMsg", "", "err"); } $("choose").disabled = !admin || !!xhr || deleting; Array.prototype.forEach.call($("list").querySelectorAll("button"), function (b) { b.disabled = !!xhr || deleting; }); }
  // The button that tries again, behind the message of what failed; the next message takes it away.
  function again(id, f) {
    var b = $(id).nextElementSibling;
    if (b && b.classList.contains("again")) { b.remove(); }
    if (!f) { return; }
    b = document.createElement("button"); b.type = "button"; b.className = "secondary again"; b.textContent = "Thử lại"; b.addEventListener("click", function () { again(id); f(); }); $(id).insertAdjacentElement("afterend", b);
  }
  function msg(id, t, c) { again(id); $(id).textContent = t; $(id).className = c || "muted"; }
  function size(n) { return n >= 1048576 ? (n / 1048576).toFixed(1) + " MiB" : Math.ceil(n / 1024) + " KiB"; }
  function verdict(p) {
    if (p.problem) { return { t: p.problem, c: "err" }; }
    return p.order === 1 ? { t: "Mới hơn bản đang chạy — sẵn sàng cài bằng tay", c: "ok" }
         : p.order === 0 ? { t: "Cùng phiên bản đang chạy", c: "muted" } : { t: "Cũ hơn bản đang chạy", c: "err" };
  }
  // Kiểm ĐỦ khuôn của một gói trước khi vẽ: tên, dung lượng, phiên bản là chuỗi; lỗi là chuỗi; có lỗi thì không có thứ tự phiên bản (null), không lỗi thì là -1, 0 hoặc 1.
  function valid(p) {
    return !!p && typeof p === "object" && ["file", "kind", "name", "identifier", "version", "build", "minimumOS", "problem"].every(function (k) { return typeof p[k] === "string"; }) && p.file !== "" &&
      Number.isSafeInteger(p.size) && p.size >= 0 && (p.problem !== "" ? p.order === null : p.order === -1 || p.order === 0 || p.order === 1);
  }
  function denied() { admin = false; seq++; render([]); $("needLogin").classList.remove("hidden"); $("choose").disabled = true; }
  function render(list) {
    var ul = $("list"); packages = list;
    while (ul.firstChild) { ul.removeChild(ul.firstChild); }
    list.forEach(function (p) {
      var li = document.createElement("li"), a = document.createElement("div"), b = document.createElement("div"), v = verdict(p), del = document.createElement("button");
      a.textContent = p.file + (p.version ? " · " + p.version + " (" + p.build + ")" : "") + " · " + size(p.size);
      b.textContent = v.t; b.className = v.c;
      del.className = "secondary"; del.textContent = "Xoá gói";
      del.addEventListener("click", function () {
        if (!xhr && !deleting && window.confirm("Xoá " + p.file + " khỏi máy?")) { remove(p.file); }
      });
      li.appendChild(a); li.appendChild(b); li.appendChild(del); ul.appendChild(li);
    });
    msg("listMsg", list.length ? "" : "Chưa có gói nào."); lock();
  }
  function remove(name) {
    if (xhr || deleting || !admin) { return; }
    deleting = true; lock();
    fetch("/api/update/package?name=" + encodeURIComponent(name), { method: "DELETE", headers: { "Authorization": "Bearer " + token } }).then(function (r) {
      deleting = false; lock();
      if (r.status === 204) { load(); } else if (r.status === 401 || r.status === 403) { denied(); msg("listMsg", "Phiên hết hạn — đăng nhập lại", "err"); } else { msg("listMsg", "Không xoá được (HTTP " + r.status + ")", "err"); again("listMsg", function () { remove(name); }); }
    }, function () { deleting = false; lock(); msg("listMsg", "Lỗi mạng", "err"); again("listMsg", load); });      // it may be gone: the list says
  }
  function load() {
    var me = ++seq;                                       // chỉ lần tải danh sách MỚI NHẤT được ghi lên trang
    return fetch("/api/update", { headers: { "Authorization": "Bearer " + token } }).then(function (r) {
      if (r.status === 401 || r.status === 403) { denied(); throw new Error("Phiên hết hạn — đăng nhập lại"); }
      return r.json().catch(function () { throw new Error("HTTP " + r.status); }).then(function (j) {
        if (!r.ok || !j || j.code || !j.data || !Array.isArray(j.data.packages) || !j.data.packages.every(valid)) { throw new Error((j && (j.message || j.error)) || "Phản hồi không hợp lệ (HTTP " + r.status + ")"); }
        return j;
      });
    }).then(function (j) {
      if (me !== seq || !admin) { return; }
      var d = j.data;
      current = d.version;
      $("appName").textContent = d.name + " (" + d.identifier + ")"; $("appVer").textContent = d.version + " (" + d.build + ")";
      render(d.packages);
      if (d.more > 0) { msg("listMsg", "Còn " + d.more + " gói cũ hơn không hiện — xoá bớt để thấy.", "muted"); }
    }).catch(function (e) { if (me === seq || !admin) { msg("listMsg", e.message || "Lỗi mạng", "err"); if (admin) { again("listMsg", load); } } });
  }
  function upload(f, sure) {
    if (!f || !admin) { return; }
    if (xhr || deleting) { msg("busyMsg", "Đang xử lý một gói khác. Chờ xong rồi thử lại.", "err"); return; }
    if (/\.deb$/i.test(f.name)) { msg("msg", "Gói .deb chỉ cài được trên máy jailbreak; cần gói .tipa hoặc .ipa.", "err"); return; }
    if (!/\.(tipa|ipa)$/i.test(f.name)) { msg("msg", "Cần gói .tipa hoặc .ipa.", "err"); return; }
    if (!sure && packages.some(function (p) { return p.file.normalize().toLowerCase() === f.name.normalize().toLowerCase(); }) && !window.confirm(f.name + " đã có trên máy. Ghi đè?")) { return; }
    var x = xhr = new XMLHttpRequest();
    x.open("PUT", "/api/update/package?name=" + encodeURIComponent(f.name));
    x.setRequestHeader("Authorization", "Bearer " + token);
    x.upload.onprogress = function (e) { if (e.lengthComputable) { $("prog").value = Math.round(e.loaded * 100 / e.total); msg("msg", "Đang gửi " + size(e.loaded) + " / " + size(e.total)); } };
    x.onload = function () {
      var j = null;
      done();
      try { j = JSON.parse(x.responseText); } catch (e) { /* không phải JSON */ }
      if (x.status === 401 || x.status === 403) { denied(); msg("msg", "Phiên hết hạn — đăng nhập lại", "err"); return; }
      var p = j && j.data && j.data["package"];
      if (x.status !== 200 || !j || j.code || !valid(p)) { msg("msg", (j && j.message && j.code) ? j.message : "Gửi thất bại (HTTP " + x.status + ")", "err"); again("msg", function () { upload(f, true); }); load(); return; }
      var v = verdict(p);
      msg("msg", "Đã nhận " + f.name + ". " + v.t + ". Trang này không tự cài.", v.c);
      load();
    };
    // Máy có thể đã nhận đủ ngay trước khi mất kết nối: không khẳng định gói cũ còn hay mất — đọc lại danh sách thật.
    x.onerror = function () { done(); msg("msg", "Mất kết nối khi gửi. Xem danh sách bên dưới để biết gói trên máy.", "err"); again("msg", function () { upload(f, true); }); load(); };
    x.onabort = function () { done(); msg("msg", "Đã huỷ. Xem danh sách bên dưới để biết gói trên máy."); load(); };
    $("progBox").classList.remove("hidden"); $("prog").value = 0; msg("msg", ""); lock();
    x.send(f);
  }
  function done() { xhr = null; $("progBox").classList.add("hidden"); lock(); }

  $("choose").addEventListener("click", function () { $("file").click(); });
  $("file").addEventListener("change", function () { upload($("file").files && $("file").files[0]); $("file").value = ""; });
  $("cancel").addEventListener("click", function () { if (xhr) { xhr.abort(); } });
  ["dragover", "dragenter"].forEach(function (n) { $("drop").addEventListener(n, function (e) { e.preventDefault(); $("drop").classList.add("over"); }); });
  ["dragleave", "drop"].forEach(function (n) { $("drop").addEventListener(n, function (e) { e.preventDefault(); $("drop").classList.remove("over"); }); });
  $("drop").addEventListener("drop", function (e) { upload(e.dataTransfer && e.dataTransfer.files[0]); });
  if (admin) { load(); } else { denied(); }
  window.MocUp = { verdict: verdict, current: function () { return current; } };
});
</script>
</body>
</html>
"""#
}
