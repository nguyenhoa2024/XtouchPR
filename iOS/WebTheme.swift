import Foundation

/// Giao diện DÙNG CHUNG cho mọi trang web phục vụ từ máy (/, /cc, /matrix_dict, /upgrade): màu/nút/khung như ứng dụng iOS, thanh điều
/// hướng (PC và iPad ngang: cột trái như ứng dụng trên iPad; điện thoại: hàng cuộn ngang), menu ngữ cảnh (chuột phải, chạm giữ, bàn phím)
/// và kéo sắp xếp. Tự viết, không tải tài nguyên ngoài. Trang gốc đặt ba dấu chỗ: /*THEME*/ (cuối <style>), <!--NAV-->, <!--UI-->.
enum WebTheme {
    struct Link { let href: String, title: String, icon: String }
    /// The menu of the console (iOS/WebConsolePage.swift), for the pages that are written apart from it. `icon`: path in a 24 x 24 box.
    static let groups: [(title: String, links: [Link])] = [
        ("Điều khiển", [
            Link(href: "/script_choose.html", title: "Script", icon: "M6 3h8l4 4v14H6zM14 3v4h4"),
            Link(href: "/script_edit.html", title: "Soạn mã", icon: "M4 20h4L19 9l-4-4L4 16z"),
            Link(href: "/screen.html", title: "Màn hình trực tiếp", icon: "M7 2h10v20H7zM11 19h2"),
            Link(href: "/log.html", title: "Nhật ký", icon: "M5 4h14v16H5zM8 9h8M8 13h8M8 17h5"),
        ]),
        ("Thiết bị", [
            Link(href: "/applist.html", title: "Ứng dụng", icon: "M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 14h6v6h-6z"),
            Link(href: "/xxtouch_service.html", title: "Thiết bị &amp; dịch vụ", icon: "M12 3v8M6.5 7a8 8 0 1 0 11 0"),
            Link(href: "/xxtouch_auth.html", title: "Giấy phép", icon: "M14 10a4 4 0 1 0-3 3l2 2h2v2h2v2h3v-3l-6-6z"),
        ]),
        ("Công cụ", [
            Link(href: "/picker.html", title: "Lấy màu, toạ độ", icon: "M12 3s6 6.5 6 11a6 6 0 0 1-12 0c0-4.500 6-11 6-11z"),
            Link(href: "/panel.html", title: "Bảng tổng hợp", icon: "M4 7h10M18 7h2M4 17h2M10 17h10M16 5v4M8 15v4"),
            Link(href: "/matrix_dict", title: "Từ điển chữ", icon: "M5 5h14M12 5v14M8 19h8"),
            Link(href: "/cc", title: "Nhiều thiết bị", icon: "M3 5h12v9H3zM15 9h6v11h-6zM6 18h6"),
        ]),
        ("Cài đặt", [
            Link(href: "/action_conf.html", title: "Phím âm lượng", icon: "M4 9v6h4l5 4V5L8 9zM17 9a4 4 0 0 1 0 6"),
            Link(href: "/startup_conf.html", title: "Script khởi động", icon: "M12 2c4 3 5 7 5 11l2 3-4 1-3 4-3-4-4-1 2-3c0-4 1-8 5-11z"),
            Link(href: "/user_conf.html", title: "Tuỳ chọn", icon: "M4 7h10M18 7h2M4 17h2M10 17h10M16 5v4M8 15v4"),
            Link(href: "/upgrade", title: "Cập nhật", icon: "M12 16V4M7 9l5-5 5 5M4 20h16"),
            Link(href: "/about.html", title: "Giới thiệu", icon: "M12 11v6M12 7v.1M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18z"),
        ]),
    ]

    /// The chosen look (the menu of the console stores it), else the one of the system; set before the page is painted.
    private static let theme = "<script>(function(){var t='';try{t=localStorage.getItem('moc_theme')||''}catch(e){}var m=matchMedia('(prefers-color-scheme:dark)');function set(){document.documentElement.dataset.theme=t||(m.matches?'dark':'light')}set();if(m.addEventListener)m.addEventListener('change',set)})()</script>"
    /// docs/brand/icon.svg
    private static let icon = ##"<svg xmlns="http://www.w3.org/2000/svg" aria-hidden="true" viewBox="0 0 1024 1024"><radialGradient id="b" cx=".32" cy=".12" r=".95"><stop offset="0.0" stop-color="#138894"/><stop offset="0.5" stop-color="#064e62"/><stop offset="1.0" stop-color="#03192e"/></radialGradient><linearGradient id="f" x1="0" y1="0" x2=".18" y2="1"><stop offset="0.0" stop-color="#ffffe4"/><stop offset="0.5" stop-color="#75ffda"/><stop offset="1.0" stop-color="#14bbbf"/></linearGradient><rect width="1024" height="1024" fill="url(#b)"/><filter id="s" x="-40%" y="-40%" width="180%" height="180%"><feGaussianBlur stdDeviation="17"/></filter><g opacity=".34" transform="translate(0 21)" filter="url(#s)"><g transform="translate(61 0) skewX(-7)"><path fill="#100329" fill-rule="evenodd" d="M140 787V355Q140 235 260 235H310C450 235 510 366 450 499H530V235H685C910 235 935 530 772 594L906 787H768L648 610H644V685Q644 787 530 787V610H254V685Q254 787 140 787ZM254 499H302C410 499 410 345 302 345H254ZM644 499H685C800 499 800 345 685 345H644Z"/></g></g><g opacity=".38" transform="translate(0 9)"><g transform="translate(61 0) skewX(-7)"><path fill="#190943" fill-rule="evenodd" d="M140 787V355Q140 235 260 235H310C450 235 510 366 450 499H530V235H685C910 235 935 530 772 594L906 787H768L648 610H644V685Q644 787 530 787V610H254V685Q254 787 140 787ZM254 499H302C410 499 410 345 302 345H254ZM644 499H685C800 499 800 345 685 345H644Z"/></g></g><g transform="translate(0 -3)"><g transform="translate(61 0) skewX(-7)"><path fill="white" fill-rule="evenodd" d="M140 787V355Q140 235 260 235H310C450 235 510 366 450 499H530V235H685C910 235 935 530 772 594L906 787H768L648 610H644V685Q644 787 530 787V610H254V685Q254 787 140 787ZM254 499H302C410 499 410 345 302 345H254ZM644 499H685C800 499 800 345 685 345H644Z"/></g></g><g transform="translate(61 0) skewX(-7)"><path fill="url(#f)" fill-rule="evenodd" d="M140 787V355Q140 235 260 235H310C450 235 510 366 450 499H530V235H685C910 235 935 530 772 594L906 787H768L648 610H644V685Q644 787 530 787V610H254V685Q254 787 140 787ZM254 499H302C410 499 410 345 302 345H254ZM644 499H685C800 499 800 345 685 345H644Z"/></g></svg>"##

    static func nav(active: String) -> String {
        theme + "<nav class=\"moc\" aria-label=\"Điều hướng\"><strong>" + icon + "XtouchPR</strong>" + groups.map { g in
            "<h4>\(g.title)</h4>" + g.links.map { l in
                "<a href=\"\(l.href)\"\(l.href == active ? " aria-current=\"page\"" : "")><svg viewBox=\"0 0 24 24\" aria-hidden=\"true\"><path d=\"\(l.icon)\"/></svg>\(l.title)</a>"
            }.joined()
        }.joined() + "</nav>"
    }
    /// The device may let the local network in without a password: sign in before the script of the page looks for its session.
    private static let enter = """
    <script>
    (function () { try {
      if (sessionStorage.getItem("moc_token")) { return; }
      var r = new XMLHttpRequest(); r.open("POST", "/api/login", false); r.setRequestHeader("Content-Type", "application/json"); r.send('{"password":""}');
      var j = r.status === 200 ? JSON.parse(r.responseText) : null;
      if (j && j.token) { sessionStorage.setItem("moc_token", j.token); sessionStorage.setItem("moc_role", j.role || ""); }
    } catch (e) {} })();
    </script>

    """

    /// Trang hoàn chỉnh từ khuôn của trang.
    static func page(_ html: String, active: String) -> String {
        html.replacingOccurrences(of: "/*THEME*/", with: css).replacingOccurrences(of: "<!--NAV-->", with: nav(active: active))
            .replacingOccurrences(of: "<!--UI-->", with: (active == "/panel.html" ? "" : enter) + "<script>\n" + ui + "</script>")
    }

    static let css = #"""
  /* ===== Giao diện chung ===== */
  :root { color-scheme: light; --tint: #00757f; --onTint: #fff; --line: #dde8e8; --fill: #eaf3f3; --side: #fff; --card: #fff; --page: #f4f8f8; --text: #14282c; --mute: #546b70; --on: #e0f4f2; --err: #bb3046; --ok: #0a7d4f; }
  :root[data-theme=dark] { color-scheme: dark; --tint: #5fe0cc; --onTint: #04211f; --line: #263539; --fill: #1b2a2f; --side: #131d21; --card: #131d21; --page: #0c1417; --text: #e8f3f3; --mute: #9fb6ba; --on: #12383c; --err: #ff96a2; --ok: #63dc93; }
  html { -webkit-text-size-adjust: 100%; scroll-padding-top: 64px; background: var(--page); }
  body { font: 14px/1.45 -apple-system, system-ui, "Segoe UI", Roboto, sans-serif; background: var(--page); color: var(--text);
    padding: 16px max(16px, env(safe-area-inset-right)) max(16px, env(safe-area-inset-bottom)) max(16px, env(safe-area-inset-left)); }
  section { background: var(--card); border-color: var(--line); border-radius: 14px; box-shadow: 0 2px 5px #14282c08; } .err { color: var(--err); } .ok { color: var(--ok); } h2 { font-size: 1.05rem; margin: 0 0 8px; }
  button, input, select, textarea { border-radius: 8px; font-size: 14px; } h1 { font-size: 1.15rem; } button { background: var(--tint); color: var(--onTint); }
  button:focus-visible, a:focus-visible, input:focus-visible, select:focus-visible, textarea:focus-visible { outline: 2px solid var(--tint); outline-offset: 1px; }
  button.danger { background: #c22e46; color: #fff; } button:focus-visible { box-shadow: none; }
  a { color: var(--tint); }
  button.secondary { background: var(--card); color: var(--text); box-shadow: inset 0 0 0 1px var(--line); } input[type=checkbox], input[type=radio] { accent-color: var(--tint); }
  img, table, input, select, label { max-width: 100%; } input[type=file] { min-width: 0; }
  @media (max-width: 899px) { body { max-width: none; } body > *:not(nav):not(.mocmenu) { max-width: 760px; margin-left: auto; margin-right: auto; } }
  nav.moc { display: flex; align-items: center; gap: 4px; position: sticky; top: 0; z-index: 20; margin: -16px -16px 12px; padding: 8px 12px;
    padding-top: max(8px, env(safe-area-inset-top)); overflow-x: auto; -webkit-overflow-scrolling: touch; scrollbar-width: none;
    background: var(--card); border-bottom: 1px solid var(--line); }
  nav.moc h4 { display: none; }
  nav.moc::-webkit-scrollbar { display: none; }
  nav.moc strong { display: none; }
  nav.moc a { flex: none; display: inline-flex; align-items: center; gap: 10px; padding: 7px 10px; border-radius: 8px; color: inherit;
    text-decoration: none; white-space: nowrap; }
  nav.moc a svg { width: 18px; height: 18px; flex: none; stroke: var(--mute); fill: none; stroke-width: 1.7; stroke-linecap: round; stroke-linejoin: round; }
  nav.moc a[aria-current] { background: var(--on); color: var(--tint); font-weight: 600; box-shadow: inset 3px 0 var(--tint); } nav.moc a[aria-current] svg { stroke: var(--tint); }
  @media (hover: hover) { nav.moc a:hover { background: var(--fill); } button:not(:disabled):hover { filter: brightness(1.08); } }
  /* Ngón tay: vùng chạm ≥ 44 điểm như iOS; ô nhập ≥ 16px để Safari không tự phóng to. */
  @media (pointer: coarse) { button, select, input:not([type=checkbox]):not([type=radio]) { min-height: 44px; } input, select, textarea { font-size: max(16px, 1rem); }
    input[type=checkbox], input[type=radio] { width: 22px; height: 22px; vertical-align: middle; } }
  @media (max-width: 599px) { .row > button { flex: 1 1 auto; } section { padding: 12px; margin: 10px 0; } h1 { font-size: 1.15rem; } }
  /* PC và iPad ngang: cột trái cố định như cột mục trong ứng dụng trên iPad. */
  @media (min-width: 900px) {
    body { max-width: none; margin: 0; padding: 20px 28px 28px 260px; }
    nav.moc { position: fixed; left: 0; top: 0; bottom: 0; width: 232px; box-sizing: border-box; flex-direction: column; align-items: stretch; gap: 2px;
      margin: 0; padding: 0 8px 12px; overflow-y: auto; background: var(--side); border-bottom: 0; border-right: 1px solid var(--line); }
    nav.moc strong { display: flex; align-items: center; gap: 10px; margin: 0 -8px 4px; padding: 15px 20px; font-size: 17px; letter-spacing: -.5px; color: var(--text); border-bottom: 1px solid var(--line); } nav.moc strong svg { width: 32px; height: 32px; border-radius: 8px; }
    nav.moc h4 { display: block; margin: 12px 10px 4px; font-size: 11px; letter-spacing: .5px; text-transform: uppercase; color: var(--mute); }
    body > *:not(nav):not(.mocmenu) { max-width: 1240px; }
  }
  @media (min-width: 1280px) {
    body.cols { display: grid; grid-template-columns: minmax(0,1fr) minmax(0,1fr); column-gap: 16px; align-items: start; align-content: start; }
    body.cols > *:not(.half) { grid-column: 1 / -1; }
    body.cols > section { margin: 8px 0; }
  }
  /* Menu ngữ cảnh: con trỏ -> hộp nhỏ cạnh chuột; ngón tay trên màn hẹp -> tấm dưới đáy. */
  .mocmenu { position: fixed; z-index: 100; min-width: 200px; max-width: min(320px, calc(100vw - 16px)); max-height: calc(100vh - 16px); overflow: auto;
    background: var(--card); color: var(--text); border: 1px solid var(--line); border-radius: 12px; padding: 5px; box-shadow: 0 10px 34px rgba(0,0,0,.35);
    -webkit-user-select: none; user-select: none; }
  .mocmenu button { display: flex; width: 100%; gap: 10px; align-items: center; text-align: left; background: transparent; color: inherit; padding: 8px 10px; border-radius: 8px; min-height: 36px; }
  .mocmenu button:focus, .mocmenu button:not(:disabled):hover { background: var(--fill); outline: 0; filter: none; }
  .mocmenu button.danger { color: var(--err); background: transparent; }
  .mocmenu hr { border: 0; border-top: 1px solid var(--line); margin: 4px 8px; }
  .mocmenu .tick { width: 1em; flex: none; }
  .mocmenu.sheet { left: 0 !important; right: 0; bottom: 0; top: auto !important; max-width: none; border-radius: 16px 16px 0 0; padding: 8px 10px max(12px, env(safe-area-inset-bottom)); }
  .mocmenu.sheet button { min-height: 48px; font-size: 1.05rem; }
  .hasmenu { -webkit-touch-callout: none; }
  .grip { cursor: grab; touch-action: none; background: transparent; color: inherit; opacity: .55; padding: 4px 8px; min-width: 32px; }
  .grip:active { cursor: grabbing; }
  .dragging { opacity: .4; }
  .dropBefore { box-shadow: inset 0 3px 0 0 var(--tint); } .dropAfter { box-shadow: inset 0 -3px 0 0 var(--tint); }
"""#

    static let ui = #"""
// MocUI — menu ngữ cảnh + kéo sắp xếp dùng chung (iOS/WebTheme.swift). Không phụ thuộc trang.
(function () {
  "use strict";
  var open = null, HOLD = 500, SLOP = 10;
  function close(back) {
    if (!open) { return; }
    var o = open;
    open = null;
    if (o.el.parentNode) { o.el.parentNode.removeChild(o.el); }
    if (back && o.from && o.from.focus) { o.from.focus(); }
  }
  // Trả tiêu điểm SAU khi thao tác xong: thao tác có thể dựng lại cả danh sách nên nút mở menu không còn. Tìm hàng cùng vị trí (hoặc vị trí mới do run() trả về).
  function anchor(from) {
    var row = from && from.closest ? from.closest("li,tr") : null, box = row && row.parentNode;
    return { el: from, box: box, at: box ? Array.prototype.indexOf.call(box.children, row) : -1 };
  }
  function refocus(a, to) {
    if (open || (document.activeElement && document.activeElement !== document.body)) { return; }        // thao tác đã tự chọn chỗ
    if (typeof to !== "number" && a.el && document.contains(a.el)) { a.el.focus(); return; }
    if (!a.box || !a.box.children.length) { return; }
    var row = a.box.children[Math.max(0, Math.min(typeof to === "number" ? to : a.at, a.box.children.length - 1))], b = row.querySelector("[aria-haspopup]") || row.querySelector("button");
    if (b) { b.focus(); }
  }
  // items: [{ label, run, disabled, danger, checked } | null (vạch ngăn)]. run() trả số = vị trí mới của hàng (để tiêu điểm đi theo).
  function show(x, y, items, from, touch) {
    close(false);
    var box = document.createElement("div"), first = null;
    box.className = "mocmenu"; box.setAttribute("role", "menu");
    items.forEach(function (it) {
      if (!it) { box.appendChild(document.createElement("hr")); return; }
      var b = document.createElement("button"), t = document.createElement("span");
      b.type = "button"; b.setAttribute("role", it.checked === undefined ? "menuitem" : "menuitemcheckbox");
      if (it.checked !== undefined) {
        b.setAttribute("aria-checked", it.checked ? "true" : "false");
        var k = document.createElement("span"); k.className = "tick"; k.textContent = it.checked ? "✓" : ""; b.appendChild(k);
      }
      t.textContent = it.label; b.appendChild(t);
      if (it.danger) { b.className = "danger"; }
      b.disabled = !!it.disabled;
      b.addEventListener("click", function () { var back = anchor(from); close(false); var to = it.run(); refocus(back, to); });
      if (!first && !b.disabled) { first = b; }
      box.appendChild(b);
    });
    if (touch && window.innerWidth < 600) { box.classList.add("sheet"); }
    box.addEventListener("contextmenu", function (e) { e.preventDefault(); });
    box.addEventListener("keydown", function (e) {
      var all = Array.prototype.filter.call(box.querySelectorAll("button"), function (b) { return !b.disabled; }), i = all.indexOf(document.activeElement);
      if (e.key === "Escape" || e.key === "Tab") { e.preventDefault(); close(true); }
      else if (e.key === "ArrowDown" || e.key === "ArrowUp") { e.preventDefault(); if (all.length) { all[(i + (e.key === "ArrowDown" ? 1 : all.length - 1)) % all.length].focus(); } }
      else if (e.key === "Home" || e.key === "End") { e.preventDefault(); if (all.length) { all[e.key === "Home" ? 0 : all.length - 1].focus(); } }
    });
    document.body.appendChild(box);
    open = { el: box, from: from || null };
    var w = box.offsetWidth, h = box.offsetHeight;
    box.style.left = Math.max(8, Math.min(x, window.innerWidth - w - 8)) + "px";
    box.style.top = Math.max(8, Math.min(y, window.innerHeight - h - 8)) + "px";
    if (first && first.focus) { first.focus(); }
    return box;
  }
  // Bấm ra ngoài / cuộn / đổi cỡ / rời trang -> đóng. Pha bắt: trang phía dưới không nhận cú bấm đóng menu.
  document.addEventListener("pointerdown", function (e) {
    if (open && !open.el.contains(e.target)) { close(false); e.preventDefault(); e.stopPropagation(); swallow = Date.now(); }
    else { swallow = 0; }                                 // cú bấm mới (không phải cú đóng menu) luôn được nhận
  }, true);
  var swallow = 0;
  document.addEventListener("click", function (e) {
    if (swallow && Date.now() - swallow < 700 && !(open && open.el.contains(e.target))) { e.preventDefault(); e.stopPropagation(); }
    swallow = 0;
  }, true);
  // Nhấc ngón sau khi chạm giữ mở menu: mốc "bỏ cú bấm" tính TỪ LÚC NHẤC, giữ bao lâu cũng không bấm nhầm hàng phía dưới.
  var held = null, sorting = 0;                            // sorting: số lần kéo sắp xếp đang giữ tay nắm
  ["pointerup", "pointercancel"].forEach(function (n) { document.addEventListener(n, function (e) { if (held !== null && e.pointerId === held) { held = null; swallow = Date.now(); } }, true); });
  window.addEventListener("resize", function () { close(false); });
  window.addEventListener("blur", function () { close(false); });

  // Gắn menu cho phần tử (hoặc vùng chứa): make(e) trả { items, from } hoặc null (không có menu tại đó).
  // Chuột phải / phím menu / Shift+F10: sự kiện contextmenu. Chạm giữ 0,5 s: tự hẹn giờ (Safari iOS không phát contextmenu).
  function menu(el, make, onHold) {
    var t = null, sx = 0, sy = 0, id = null;
    function stop() { if (t) { clearTimeout(t); t = null; } id = null; }
    if (el.classList) { el.classList.add("hasmenu"); }
    el.addEventListener("contextmenu", function (e) {
      if (open) { e.preventDefault(); return; }           // Android: contextmenu đến sau khi hẹn giờ đã mở menu
      if (sorting || (e.pointerType === "touch" && e.target.closest && e.target.closest(".grip"))) { e.preventDefault(); return; }   // đang giữ tay nắm để kéo
      var m = make(e);
      if (!m) { return; }
      e.preventDefault();
      stop();
      var x = e.clientX, y = e.clientY;
      if (!x && !y && m.from) { var r = m.from.getBoundingClientRect(); x = r.left; y = r.bottom; }   // mở bằng bàn phím
      show(x, y, m.items, m.from, e.pointerType === "touch");
    });
    el.addEventListener("pointerdown", function (e) {
      stop();
      if (e.pointerType !== "touch" || e.isPrimary === false) { return; }
      if (e.target.closest && e.target.closest(".grip")) { return; }                       // tay nắm: để kéo sắp xếp, không mở menu
      sx = e.clientX; sy = e.clientY; id = e.pointerId;
      t = setTimeout(function () {
        t = null;
        if (open) { return; }
        var m = make(e);
        if (!m) { return; }
        if (onHold) { onHold(); }
        swallow = Date.now(); held = id;                  // cú nhấc ngón sau khi giữ không được tính là chạm
        show(sx, sy, m.items, m.from, true);
      }, HOLD);
    });
    el.addEventListener("pointermove", function (e) { if (e.pointerId === id && Math.hypot(e.clientX - sx, e.clientY - sy) > SLOP) { stop(); } });
    ["pointerup", "pointercancel", "pointerleave"].forEach(function (n) { el.addEventListener(n, stop); });
  }

  // Vị trí mới (sau khi đã rút mục `from` ra) khi thả ở nửa trên/dưới của hàng `over`.
  function dropIndex(from, over, after) { var to = over + (after ? 1 : 0); return to > from ? to - 1 : to; }

  // Kéo sắp xếp: hàng = con trực tiếp của `box`; tay nắm = phần tử có class "grip" trong hàng. o.move(from, to); o.count().
  function sortable(box, o) {
    var d = null;
    function rows() { return box.children; }
    function indexOf(n) { while (n && n.parentNode !== box) { n = n.parentNode; } return n ? Array.prototype.indexOf.call(rows(), n) : -1; }
    function clear() { if (d && d.mark) { d.mark.classList.remove("dropBefore"); d.mark.classList.remove("dropAfter"); d.mark = null; } }
    function track(x, y) {
      clear();
      var r = box.getBoundingClientRect(), n = document.elementFromPoint(Math.min(r.right - 2, Math.max(r.left + 2, x)), y), i = n ? indexOf(n) : -1;
      if (i < 0) { d.to = y < r.top ? 0 : y > r.bottom ? rows().length - 1 : d.from; if (d.to === d.from) { return; } i = d.to; d.after = i > d.from; }
      else { var q = rows()[i].getBoundingClientRect(); d.after = y > q.top + q.height / 2; d.to = dropIndex(d.from, i, d.after); }
      if (d.to === d.from) { return; }
      d.mark = rows()[i]; d.mark.classList.add(d.after ? "dropAfter" : "dropBefore");
    }
    function end(ok) {
      if (!d) { return; }
      var s = d;
      clear(); clearInterval(s.timer); s.row.classList.remove("dragging"); d = null; sorting--;
      if (ok && s.moved && s.to !== s.from) { o.move(s.from, s.to); }
    }
    box.addEventListener("pointerdown", function (e) {
      var g = e.target.closest ? e.target.closest(".grip") : null;
      if (!g || d || e.button > 0 || (e.ctrlKey && e.pointerType === "mouse")) { return; }        // Ctrl-bấm trên Mac = chuột phải
      var i = indexOf(g);
      if (i < 0) { return; }
      e.preventDefault(); e.stopPropagation();
      if (g.focus) { g.focus(); }
      d = { from: i, to: i, id: e.pointerId, row: rows()[i], x: e.clientX, y: e.clientY, moved: false, mark: null, timer: 0 }; sorting++;
      try { box.setPointerCapture(e.pointerId); } catch (x) { /* window vẫn nhận */ }
      // Kéo sát mép màn hình -> tự cuộn (danh sách dài).
      d.timer = setInterval(function () {
        if (!d || !d.moved) { return; }
        var s = d.y < 56 ? -14 : d.y > window.innerHeight - 56 ? 14 : 0;
        if (s) { window.scrollBy(0, s); track(d.x, d.y); }
      }, 30);
    });
    window.addEventListener("pointermove", function (e) {
      if (!d || e.pointerId !== d.id) { return; }
      if (!d.moved && Math.abs(e.clientY - d.y) < 4) { return; }
      if (!d.moved) { d.moved = true; d.row.classList.add("dragging"); }
      d.x = e.clientX; d.y = e.clientY;
      track(d.x, d.y);
    });
    window.addEventListener("pointerup", function (e) { if (d && e.pointerId === d.id) { end(true); } });
    window.addEventListener("pointercancel", function (e) { if (d && e.pointerId === d.id) { end(false); } });
    // Mất con trỏ/cửa sổ mà không có pointerup: dừng kéo và bộ hẹn giờ cuộn, lần kéo sau vẫn bắt đầu được.
    box.addEventListener("lostpointercapture", function (e) { if (d && e.pointerId === d.id) { end(false); } });
    window.addEventListener("blur", function () { end(false); });
    document.addEventListener("visibilitychange", function () { if (document.hidden) { end(false); } });
    window.addEventListener("keydown", function (e) { if (d && e.key === "Escape") { end(false); } }, true);
    // Bàn phím: tay nắm đang có tiêu điểm + mũi tên lên/xuống.
    box.addEventListener("keydown", function (e) {
      if (!(e.key === "ArrowUp" || e.key === "ArrowDown") || !e.target.classList || !e.target.classList.contains("grip")) { return; }
      var i = indexOf(e.target), to = i + (e.key === "ArrowUp" ? -1 : 1);
      e.preventDefault();
      if (i < 0 || to < 0 || to >= rows().length) { return; }
      o.move(i, to);
      var g = rows()[to] && rows()[to].querySelector(".grip");
      if (g) { g.focus(); }
    });
  }
  // Chuyển phần tử mảng tại chỗ.
  function moveItem(a, from, to) { a.splice(to, 0, a.splice(from, 1)[0]); return a; }
  function grip(label) { var b = document.createElement("button"); b.type = "button"; b.className = "grip"; b.textContent = "⠿"; b.setAttribute("aria-label", label); return b; }

  // Điện thoại: hàng điều hướng cuộn ngang -> đưa mục hiện tại vào tầm nhìn (chỉ cuộn hàng đó, không cuộn trang).
  document.addEventListener("DOMContentLoaded", function () {
    var n = document.querySelector("nav.moc"), a = n && n.querySelector("[aria-current]");
    if (a && n.scrollWidth > n.clientWidth) { n.scrollLeft = a.offsetLeft - (n.clientWidth - a.offsetWidth) / 2; }
  });

  window.MocUI = { menu: menu, show: show, close: function () { close(false); }, isOpen: function () { return !!open; }, sortable: sortable, moveItem: moveItem, dropIndex: dropIndex, grip: grip };
})();
"""#
}
