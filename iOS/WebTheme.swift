import Foundation

/// Giao diện DÙNG CHUNG cho các trang viết riêng (/panel.html, /cc, /matrix_dict, /upgrade): cùng khung với console (iOS/WebConsolePage.swift):
/// thanh trên có trạng thái và Chạy / Tạm dừng / Dừng, menu bên trái (màn hẹp: sau nút Danh mục), menu ngữ cảnh (chuột phải, chạm giữ, bàn phím)
/// và kéo sắp xếp. Tự viết, không tải tài nguyên ngoài. Trang gốc đặt ba dấu chỗ: /*THEME*/ (cuối <style>), <!--NAV-->, <!--UI-->.
enum WebTheme {
    struct Link { let href: String, title: String, icon: String }
    /// The menu of the console (iOS/WebConsolePage.swift), for the pages that are written apart from it. `icon`: path in a 24 x 24 box.
    static let groups: [(title: String, links: [Link])] = [
        ("Điều khiển", [
            Link(href: "/script_choose.html", title: "Script", icon: "M4 5h16v14H4zM7 9l3 3-3 3m6 0h4"),
            Link(href: "/script_edit.html", title: "Soạn mã", icon: "M4 20h4L19 9l-4-4L4 16z"),
            Link(href: "/screen.html", title: "Màn hình", icon: "M7 2h10v20H7zM11 19h2"),
            Link(href: "/log.html", title: "Nhật ký", icon: "M5 4h14v16H5zM8 9h8M8 13h8M8 17h5"),
        ]),
        ("Công cụ", [
            Link(href: "/picker.html", title: "Lấy màu, toạ độ", icon: "M12 3s6 6.5 6 11a6 6 0 0 1-12 0c0-4.500 6-11 6-11z"),
            Link(href: "/matrix_dict", title: "Từ điển chữ", icon: "M5 5h14M12 5v14M8 19h8"),
            Link(href: "/cc", title: "Nhiều thiết bị", icon: "M3 5h12v9H3zM15 9h6v11h-6zM6 18h6"),
        ]),
        ("Thiết bị", [
            Link(href: "/applist.html", title: "Ứng dụng", icon: "M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 14h6v6h-6z"),
            Link(href: "/xxtouch_service.html", title: "Thiết bị", icon: "M12 3v8M6.5 7a8 8 0 1 0 11 0"),
            Link(href: "/user_conf.html", title: "Cài đặt", icon: "M4 7h10M18 7h2M4 17h2M10 17h10M16 5v4M8 15v4"),
            Link(href: "/upgrade", title: "Cập nhật", icon: "M12 16V4M7 9l5-5 5 5M4 20h16"),
        ]),
    ]

    /// As the app shows them; the pages offer them in this order.
    static let languages: [(code: String, name: String)] = [("vi", "Tiếng Việt"), ("en", "English"), ("zh-Hans", "简体中文"), ("zh-Hant", "繁體中文"), ("ja", "日本語"), ("ko", "한국어"),
                                                       ("es", "Español"), ("pt-BR", "Português (Brasil)"), ("ru", "Русский"), ("fr", "Français"), ("de", "Deutsch")]
    /// The chosen language (localStorage moc_lang), else the first language of the browser that is offered, else English: window.MOC_LANG; the names: window.MOC_LANGS. Its table is
    /// read here, so the script that follows finds window.MOC_T. The console carries a copy of this text (the check compares them).
    static let langBoot = #"""
(function(){var S=[["vi","Tiếng Việt"],["en","English"],["zh-Hans","简体中文"],["zh-Hant","繁體中文"],["ja","日本語"],["ko","한국어"],["es","Español"],["pt-BR","Português (Brasil)"],["ru","Русский"],["fr","Français"],["de","Deutsch"]],l="",i,j;
function has(c){return S.some(function(s){return s[0]===c})}
try{l=localStorage.getItem("moc_lang")||""}catch(e){}
if(!has(l)){l="";var want=navigator.languages&&navigator.languages.length?navigator.languages:[navigator.language||"en"];
for(i=0;i<want.length&&!l;i++){var w=String(want[i]).toLowerCase(),p=w.split("-")[0];
if(p==="zh")l=/hant|-tw|-hk|-mo/.test(w)?"zh-Hant":"zh-Hans";else if(p==="pt")l="pt-BR";else for(j=0;j<S.length;j++)if(S[j][0]===p)l=p}
if(!l)l="en"}
window.MOC_LANG=l;window.MOC_LANGS=S;document.documentElement.lang=l;
if(l!=="vi"&&l!=="en")document.write('<script src="/moc_lang/'+l+'.js"><\/script>')})();
"""#
    /// The chosen look (the menu of the console stores it), else the one of the system; set before the page is painted.
    private static let theme = "<script>(function(){var t='';try{t=localStorage.getItem('moc_theme')||''}catch(e){}var m=matchMedia('(prefers-color-scheme:dark)');function set(){document.documentElement.dataset.theme=t||(m.matches?'dark':'light')}set();if(m.addEventListener)m.addEventListener('change',set)})()</script>"
    /// docs/brand/icon.svg
    private static let icon = ##"<svg xmlns="http://www.w3.org/2000/svg" aria-hidden="true" viewBox="0 0 1024 1024"><radialGradient id="b" cx=".32" cy=".12" r=".95"><stop offset="0.0" stop-color="#138894"/><stop offset="0.5" stop-color="#064e62"/><stop offset="1.0" stop-color="#03192e"/></radialGradient><linearGradient id="f" x1="0" y1="0" x2=".18" y2="1"><stop offset="0.0" stop-color="#ffffe4"/><stop offset="0.5" stop-color="#75ffda"/><stop offset="1.0" stop-color="#14bbbf"/></linearGradient><rect width="1024" height="1024" fill="url(#b)"/><filter id="s" x="-40%" y="-40%" width="180%" height="180%"><feGaussianBlur stdDeviation="17"/></filter><g opacity=".34" transform="translate(0 21)" filter="url(#s)"><g transform="translate(61 0) skewX(-7)"><path fill="#100329" fill-rule="evenodd" d="M140 787V355Q140 235 260 235H310C450 235 510 366 450 499H530V235H685C910 235 935 530 772 594L906 787H768L648 610H644V685Q644 787 530 787V610H254V685Q254 787 140 787ZM254 499H302C410 499 410 345 302 345H254ZM644 499H685C800 499 800 345 685 345H644Z"/></g></g><g opacity=".38" transform="translate(0 9)"><g transform="translate(61 0) skewX(-7)"><path fill="#190943" fill-rule="evenodd" d="M140 787V355Q140 235 260 235H310C450 235 510 366 450 499H530V235H685C910 235 935 530 772 594L906 787H768L648 610H644V685Q644 787 530 787V610H254V685Q254 787 140 787ZM254 499H302C410 499 410 345 302 345H254ZM644 499H685C800 499 800 345 685 345H644Z"/></g></g><g transform="translate(0 -3)"><g transform="translate(61 0) skewX(-7)"><path fill="white" fill-rule="evenodd" d="M140 787V355Q140 235 260 235H310C450 235 510 366 450 499H530V235H685C910 235 935 530 772 594L906 787H768L648 610H644V685Q644 787 530 787V610H254V685Q254 787 140 787ZM254 499H302C410 499 410 345 302 345H254ZM644 499H685C800 499 800 345 685 345H644Z"/></g></g><g transform="translate(61 0) skewX(-7)"><path fill="url(#f)" fill-rule="evenodd" d="M140 787V355Q140 235 260 235H310C450 235 510 366 450 499H530V235H685C910 235 935 530 772 594L906 787H768L648 610H644V685Q644 787 530 787V610H254V685Q254 787 140 787ZM254 499H302C410 499 410 345 302 345H254ZM644 499H685C800 499 800 345 685 345H644Z"/></g></svg>"##

    private static func drawn(_ path: String) -> String { "<svg viewBox=\"0 0 24 24\" aria-hidden=\"true\"><path d=\"\(path)\"/></svg>" }
    /// The head and the menu of the console; what the buttons do: `frame`.
    static func nav(active: String) -> String {
        let title = groups.flatMap(\.links).first { $0.href == active }?.title ?? "Bảng tổng hợp"
        func button(_ id: String, _ name: String, _ path: String) -> String { "<button type=\"button\" id=\"\(id)\" aria-label=\"\(name)\" title=\"\(name)\">\(drawn(path))<span>\(name)</span></button>" }
        return theme + "<header class=\"moc\">" + button("mocMenu", "Danh mục", "M3 6h18M3 12h18M3 18h18") + "<b>" + icon + "XtouchPR</b><span class=\"t\"><span>\(title)</span><small></small></span><span class=\"sp\"></span>"
            + "<span class=\"chip\" role=\"status\"><i></i><span></span></span>" + button("mocRun", "Chạy", "M6 3l14 9-14 9z") + button("mocPause", "Tạm dừng", "M8 5v14M16 5v14") + button("mocStop", "Dừng", "M5 5h14v14H5z")
            + "</header><nav class=\"moc\" aria-label=\"Điều hướng\">" + groups.map { g in
            "<h4>\(g.title)</h4>" + g.links.map { l in "<a href=\"\(l.href)\"\(l.href == active ? " aria-current=\"page\"" : "")>\(drawn(l.icon))\(l.title)</a>" }.joined()
        }.joined() + "</nav>"
    }
    /// The device may let the local network in without a password: sign in before the script of the page looks for its session. The page gives its script to MocStart, which runs it at once when there is a
    /// session, else when the device has answered (with one, or that it wants a password); a device that does not answer is said so, with the button that asks again. The browser is never held up meanwhile.
    private static let enter = #"""
    <script>
    (function () {
      var ready = false, waiting = [], box = null;
      window.MocStart = function (f) { if (ready) { f(); } else { waiting.push(f); } };
      try { ready = !!sessionStorage.getItem("moc_token"); } catch (e) { /* no storage: the page says that it needs a session */ }
      if (ready) { return; }
      function go() { ready = true; waiting.splice(0).forEach(function (f) { f(); }); }
      function shown(f) { if (document.readyState === "loading") { document.addEventListener("DOMContentLoaded", f, { once: true }); } else { f(); } }
      function lost() {
        box = document.createElement("p"); box.className = "err"; box.id = "noAnswer"; box.setAttribute("role", "alert"); box.textContent = "Không kết nối được với máy. ";
        var b = document.createElement("button"); b.type = "button"; b.className = "secondary"; b.textContent = "Thử lại"; b.addEventListener("click", function () { box.remove(); ask(); }); box.appendChild(b);
        shown(function () { var at = document.querySelector("section"); at.parentNode.insertBefore(box, at); });
      }
      function ask() {
        var over = false, stop = window.AbortController ? new AbortController() : null, timer = setTimeout(function () { end(lost); if (stop) { stop.abort(); } }, 8000);
        function end(f) { if (over) { return; } over = true; clearTimeout(timer); f(); }
        fetch("/api/login", { method: "POST", headers: { "Content-Type": "application/json" }, body: '{"password":""}', signal: stop ? stop.signal : undefined }).then(function (r) {
          if (r.status >= 500) { throw new Error("HTTP " + r.status); }
          return r.ok ? r.json() : null;
        }).then(function (j) {
          if (over) { return; }
          if (j && j.token) { try { sessionStorage.setItem("moc_token", j.token); sessionStorage.setItem("moc_role", j.role || ""); } catch (e) { /* not stored */ } }
          end(go);
        }).catch(function () { end(lost); });
      }
      ask();
    })();
    </script>

    """#

    /// Trang hoàn chỉnh từ khuôn của trang.
    static func page(_ html: String, active: String) -> String {
        html.replacingOccurrences(of: "/*THEME*/", with: css).replacingOccurrences(of: "<!--NAV-->", with: nav(active: active))
            .replacingOccurrences(of: "<!--UI-->", with: "<script>\n" + langBoot + "</script>\n<script>\n" + english + "</script>\n" + (active == "/panel.html" ? "" : enter) + "<script>\n" + ui + frame + "</script>")
    }
    /// English, when it was chosen in the console (moc_lang). These pages are written in Vietnamese; whatever they show is looked up here, whole or, where a page puts words and values together,
    /// piece by piece. Texts of the user (script, log, code, file names in lists) are left alone.
    private static let english = #"""
  (function () {
    var lang = window.MOC_LANG || "vi";
    if (lang === "vi") { return; }
    var T = {"Thử lại":"Retry","Script được chọn vừa đổi, chưa chạy gì. Hãy bấm Chạy lại.":"The chosen script has changed, nothing was run. Press Run again.","Không kết nối được với máy.":"Cannot reach the device.","Đã đăng xuất ở trang này, nhưng máy chưa xác nhận.":"Signed out on this page, but the device has not confirmed it.","Đang xử lý một gói khác. Chờ xong rồi thử lại.":"Another package is being handled. Wait until that is done, then try again.","Chưa xoá được bản tạm trên máy này.":"The temporary copy on this device could not be deleted.","đã có trên máy. Ghi đè?":"is already on the device. Overwrite?","Ngôn ngữ":"Language","Lật ngang":"Mirror left–right","Lật dọc":"Mirror top–bottom","Chép UDID":"Copy UDIDs","Chép số sê-ri":"Copy serial numbers","Danh sách đã chép":"The copied list","Không máy nào trả lời — xem cột Kết quả":"No device answered — see the Result column","Đã chép:":"Copied:","Chép bằng tay danh sách bên dưới:":"Copy the list below by hand:","Màn hình":"Screen","Sẵn sàng":"Ready","Mất kết nối":"Not connected","Danh mục":"Menu","Giao diện":"Theme","Tự động":"Auto","Sáng":"Light","Tối":"Dark","Không làm được":"Failed","sys.log('xin chào từ web')":"sys.log('hello from the web')","sys.log('xin chào từ ' .. device.name())":"sys.log('hello from ' .. device.name())","\" về mặc định?":"\" back to its default?","\"): từ điển giữ cả hai, nhận dạng có thể trả một trong hai":"\"): the dictionary keeps both, reading may give either of them","$word $matrix $matrixList $colorRange · $shiftRect.left/top/right/bottom (vùng chọn) · $metaRect.left/top/right/bottom (vùng tìm; chưa đặt = 0)":"$word $matrix $matrixList $colorRange · $shiftRect.left/top/right/bottom (region) · $metaRect.left/top/right/bottom (search region; not set = 0)","(cùng thẻ trình duyệt).":"(same browser tab).","(khớp màu)":"(matching colour)","(số nguyên)":"(whole numbers)","(trống)":"(empty)","(ô tên đã đổi — mã PNG bên dưới theo tên mới)":"(the name has changed — the PNG code below uses the new one)",") — tối đa 16 triệu điểm":") — at most 16 million points",", bỏ":", skipped",", chọn":", select",". Trang này không tự cài.":". This page does not install it.","1. Ảnh":"1. Picture","2. Màu chữ và vùng chọn":"2. Text colour and region","3. Mẫu chữ":"3. Glyph","4. Danh sách (":"4. List (","5. Mã mẫu (sinh mã Lua)":"5. Templates (Lua code)",": khung soạn đã đóng hoặc đổi script":": the editor was closed or shows another script",": lỗi mạng":": network error",": quá 256 KiB":": more than 256 KiB",": từ điển vượt trần 64 MiB điểm giải mã (như matrix_dict) — chưa nhập gì":": the dictionary is above the limit of 64 MiB of decoded points (as matrix_dict) — nothing imported",": đang có thao tác khác trên tệp này":": another action is going on for this file","? (tệp vừa được tạo ở nơi khác)":"? (the file was just created somewhere else)","? Không hoàn tác được.":"? This cannot be undone.","BITS không phải hex":"BITS is not hexadecimal","BITS quá dài":"BITS is too long","Bản đang chạy":"Running version","Bảng tổng hợp":"All-in-one panel","Bỏ":"Drop","Bỏ bản nháp mã quá dài (chưa lưu) của mẫu \"":"Drop the draft that is too long (not saved) of the template \"","Bỏ chọn tất cả":"Select none","Bỏ dấu \"XtouchPR\" khi thêm máy chạy dịch vụ gốc (cổng 46952, không mật khẩu). Chuột phải hoặc chạm giữ một máy để mở menu.":"Untick \"XtouchPR\" when you add a device that runs the original service (port 46952, no password). Right-click or hold a device to open its menu.","Bỏ khỏi danh sách":"Remove from the list","Bỏ vùng chọn":"Drop the region","Bỏ vùng tìm":"Remove the search region","Cho phép truy cập khác nguồn (CORS) tới giao diện điều khiển":"Allow other web pages (CORS) to use the control interface","Chưa chọn máy nào":"No device selected","Chưa chọn tệp.":"No file chosen.","Chưa chọn vùng":"No region selected","Chưa có dải màu — chọn chế độ Lấy màu rồi chạm vào chữ":"No colour range yet — choose Pick colours and touch the text","Chưa có gói nào.":"No packages yet.","Chưa có mã để chạy":"There is no code to run","Chưa có mẫu":"No glyph yet","Chưa có ảnh":"No picture yet","Chưa có ảnh.":"No picture yet.","Chưa lưu được danh sách vào bộ nhớ trình duyệt (đầy hoặc bị chặn) — tải lại trang sẽ mất thay đổi gần nhất; hãy Tải tệp .txt hoặc Lưu vào máy":"The list could not be stored in the browser (full or blocked) — loading the page again loses the last changes; please download it as .txt or save it on the device","Chưa đăng nhập — đăng nhập ở trang Web Control (cùng thẻ trình duyệt) rồi quay lại":"Not signed in — sign in on the Web Control page (same browser tab) and come back","Chạm một ô để đảo điểm.":"Touch a cell to flip the point.","Chạy":"Run","Chạy script":"Run a script","Chạy script Lua":"Run a Lua script","Chạy script nền trong thư mục daemons khi dịch vụ khởi động":"Run the scripts of the daemons folder when the service starts","Chạy script đang soạn":"Run the script being written","Chạy script đã chọn":"Run the chosen script","Chạy trên máy đã chọn":"Run on the selected devices","Chặn hộp thoại kết nối iTunes qua thông báo đẩy":"Block the “Connect to iTunes” dialog of push notifications","Chặn hộp thoại “Không có SIM”":"Block the “No SIM” dialog","Chặn âm báo và hộp thoại pin yếu":"Block the low battery sound and dialog","Chỉ nhận tệp .lua / .xxt / .xpp":"Only .lua / .xxt / .xpp files","Chỉ xem (vai trò viewer)":"Read only (role viewer)","Chọn":"Select","Chọn cả ảnh":"Select the whole picture","Chọn gói…":"Choose a package…","Chọn script":"Choose a script","Chọn tất cả":"Select all","Chọn tệp…":"Choose a file…","Chọn vùng":"Select a region","Chữ":"Text","Chữ không được chứa xuống dòng":"The text must not contain a line break","Chữ quá dài (> 1024 byte)":"The text is too long (> 1024 bytes)","Cuộn":"Scroll","Cài đặt":"Settings","Còn":"There are","Công cụ":"Tools","Cùng phiên bản đang chạy":"Same as the running version","Cú pháp hợp lệ":"The syntax is valid","Cũ hơn bản đang chạy":"Older than the running version","Cần gói .tipa hoặc .ipa.":"A .tipa or .ipa package is needed.","Cần quyền admin để lưu":"Only an administrator can save","Cần đăng nhập":"Sign-in needed","Cần đăng nhập quyền admin ở":"Sign in as administrator on","Cập nhật":"Update","Cập nhật mục":"Update entry","Cập nhật ứng dụng":"Update the application","Cắt sát":"Trim","Cắt sát vùng chọn":"Trim the region","Cổng cho công cụ phát triển Touch Sprite":"Port for the Touch Sprite development tools","Cỡ":"Size","Danh sách rỗng":"The list is empty","Danh sách thư mục chưa tải xong — thử lại sau":"The list is not loaded yet — try again later","Danh sách vượt trần 64 MiB điểm giải mã (như matrix_dict)":"The list is above the limit of 64 MiB of decoded points (as matrix_dict)","Danh sách vượt trần 64 MiB điểm giải mã (như matrix_dict) — chưa nhập gì":"The list is above the limit of 64 MiB of decoded points (as matrix_dict) — nothing imported","Danh sách đã đủ 65536 mẫu":"The list has reached 65536 glyphs","Dung sai mặc định":"Default tolerance","Dung sai mặc định phải là 6 chữ số hex (vd. 101010)":"The default tolerance must be 6 hexadecimal digits (e.g. 101010)","Dán các dòng BITS$chữ$trái.phải.điểm$cao[.rộng] hoặc BITS$chữ$điểm$cao$rộng":"Paste lines BITS$text$left.right.points$height[.width] or BITS$text$points$height$width","Dán ảnh từ bộ nhớ tạm cũng được. Địa chỉ có sẵn là màn hình của máy này; ảnh từ máy khác: máy đó phải cho phép CORS.":"You can also paste a picture. The address given is the screen of this device; for a picture of another device, that device must allow CORS.","Dòng":"Line","Dùng làm vùng tìm":"Use as search region","Dải màu":"Colour range","Dải màu RRGGBB-TTTTTT":"Colour range RRGGBB-TTTTTT","Dừng":"Stop","Dừng engine":"Stop the engine","Dựng từ điển chữ (matrix_dict)":"Build a glyph dictionary (matrix_dict)","Ghi đè":"Overwrite","Giấy phép":"License","Giống hệt mục":"Identical to entry","Giới thiệu":"About","Giờ kế tiếp":"Next time","Giữ màn hình sáng (chỉ khi XtouchPR mở ở foreground)":"Keep the screen on (only while XtouchPR is in front)","Gói .deb chỉ cài được trên máy jailbreak; cần gói .tipa hoặc .ipa.":"A .deb package can only be installed on a jailbroken device; a .tipa or .ipa package is needed.","Gói cập nhật":"Update package","Gói trên máy (Tệp → updates)":"Packages on the device (Files → updates)","Gửi gói từ máy tính":"Send a package from the computer","Gửi thất bại (HTTP":"Sending failed (HTTP","Gửi tệp":"Send a file","Gửi tới máy đã chọn":"Send to the selected devices","Hiện điểm chạm của script (trong cửa sổ XtouchPR)":"Show the touches of scripts (in the XtouchPR window)","Hoàn tác màu":"Undo colour","Huỷ":"Cancel","Hãy chọn một tệp script (không phải thư mục)":"Please choose a script file (not a folder)","Hộp thoại điều khiển kiểu cổ điển":"Classic control dialog","Khoanh vùng tìm":"Mark the search region","Không còn tệp nguồn":"The source file is gone","Không có dòng nào":"No lines","Không có gì để sao chép":"Nothing to copy","Không có luồng trực tiếp":"No live stream","Không lưu được mẫu PNG vào bộ nhớ trình duyệt (đầy hoặc bị chặn)":"The PNG template could not be stored in the browser (full or blocked)","Không lưu được mẫu vào bộ nhớ trình duyệt (đầy hoặc bị chặn)":"The template could not be stored in the browser (full or blocked)","Không lưu được:":"Cannot save:","Không mở được:":"Cannot open:","Không thấy máy nào — máy kia cần mở XtouchPR và bật Web Control":"No device found — the other device must have XtouchPR open with Web Control on","Không tìm thấy ký tự nào":"No characters found","Không tạo được PNG":"Cannot make the PNG","Không tải được danh sách (":"Cannot load the list (","Không tải được nhật ký":"Cannot load the log","Không tải được trạng thái":"Cannot load the state","Không tải được ảnh (sai địa chỉ, không phải ảnh, hoặc máy nguồn không cho phép CORS)":"Cannot load the picture (wrong address, no picture, or the other device does not allow CORS)","Không xoá được (HTTP":"Cannot delete (HTTP","Không đọc được tuỳ chọn":"Cannot read the preferences","Không đọc được tệp":"Cannot read the file","Không đọc được điểm ảnh (máy nguồn không cho phép CORS)":"The points cannot be read (the other device does not allow CORS)","Kiểm cú pháp":"Check syntax","Kéo thả gói .tipa / .ipa vào đây":"Drop a .tipa / .ipa package here","Kéo thả tệp vào đây (≤ 32 MiB)":"Drop a file here (≤ 32 MiB)","Kéo trên ảnh để":"Dragging on the picture","Kéo ⠿ để sắp xếp. Chuột phải (hoặc chạm giữ) một mục để mở menu.":"Drag ⠿ to sort. Right-click (or hold) an entry to open its menu.","Kính lúp":"Magnifier","Kế tiếp":"Next","Kết nối trong mạng nội bộ. Truyền tải HTTP thường — chỉ dùng trên mạng tin cậy.":"Connection in the local network. Plain HTTP — only use it in a network you trust.","Kết quả":"Result","Loại gói":"Package type","Làm mới":"Refresh","Lên":"Up","Lên đầu":"To the top","Lưu":"Save","Lưu PNG vào máy (res/)":"Save the PNG on the device (res/)","Lưu lỗi (":"Saving failed (","Lưu lỗi:":"Saving failed:","Lưu vào máy (trong thư mục XtouchPR)":"Save on the device (in the XtouchPR folder)","Lấy màu":"Pick colours","Lấy màu tại":"Pick the colour at","Lấy màu, toạ độ":"Colour picker","Lấy trạng thái":"Get state","Lần chạy gần nhất":"Last run","Lần lưu trước vào bộ nhớ trình duyệt đã thất bại — danh sách khôi phục có thể CŨ hơn lần sửa cuối":"Storing in the browser failed last time — the restored list may be OLDER than your last change","Lỗi":"Error","Lỗi cú pháp:":"Syntax error:","Lỗi mạng":"Network error","Màn hình trực tiếp":"Live screen","Máy không phản hồi sau 15 giây — kiểm tra kết nối rồi thử lại":"The device did not answer within 15 seconds — check the connection and try again","Máy đang mở quá nhiều luồng":"The device has too many streams open","Mã Lua":"Lua code","Mã sinh ra vượt 128 Mi ký tự — chưa sinh (mẫu lặp biến danh sách quá nhiều lần?)":"The code would have more than 128 Mi characters — not made (does the template repeat the list variable too often?)","Mất kết nối khi gửi. Xem danh sách bên dưới để biết gói trên máy.":"Connection lost while sending. The list below shows what is on the device.","Mất luồng nhật ký — thử lại sau 2 giây":"The log stream was lost — trying again in 2 seconds","Mẫu":"Glyph","Mẫu mới":"New glyph","Mẫu quá dài":"The template is too long","Mẫu quá dài (> 65536 ký tự) — chưa lưu":"The template is too long (> 65536 characters) — not saved","Mật khẩu":"Password","Mật khẩu admin của các máy XtouchPR":"Administrator password of the XtouchPR devices","Mật khẩu chỉ gửi tới các máy đã chọn để lấy phiên, không lưu trên đĩa hay trong trình duyệt.":"The password is only sent to the selected devices to open a session; it is not stored on disk or in the browser.","Mỗi dòng một dải màu RRGGBB-TTTTTT (màu gốc - dung sai từng kênh). Dòng bắt đầu bằng # là tạm tắt.":"One colour range per line, RRGGBB-TTTTTT (colour - tolerance per channel). A line that starts with # is switched off.","Mới hơn bản đang chạy — sẵn sàng cài bằng tay":"Newer than the running version — ready to be installed by hand","Mới…":"New…","Mở":"Open","Mở Web Control của máy":"Open the device's web control","Nhiều thiết bị":"Many devices","Nhân đôi":"Duplicate","Như trang user_conf gốc. Mục bị mờ cần jailbreak (tiêm plugin) hoặc dịch vụ nền — không áp dụng trên iOS thường; chỉ quản trị viên được đổi.":"As the page user_conf of the original. Greyed entries need a jailbreak (plugins) or a background service and do not apply to plain iOS; only an administrator can change them.","Nhận dạng chữ (Ocr)":"Read text (Ocr)","Nhập":"Import","Nhập từ điển":"Import a dictionary","Nhập đủ 4 số nguyên: X, Y, Rộng, Cao":"Enter 4 whole numbers: X, Y, width, height","Nhật ký":"Log","Nhật ký engine":"Engine log","Nạp từ điển (LoadDict)":"Load a dictionary (LoadDict)","Nền":"Background","Nội dung chưa lưu của":"The unsaved text of","Nội dung quá lớn (> 64 MiB) — chưa nhập gì":"Too large (> 64 MiB) — nothing imported","Nội dung script":"Text of the script","Nội dung đã đổi sau khi gửi kiểm — bấm Kiểm cú pháp lại":"The text has changed since the check — press Check syntax again","OpenCV 4.10.0 — Apache-2.0 (chỉ trong bản dựng có nhúng OpenCV)":"OpenCV 4.10.0 — Apache-2.0 (only in builds that contain OpenCV)","Phiên bản":"Version","Phiên hết hạn — đăng nhập lại":"The session has ended — sign in again","Phiên đã hết hạn, hãy đăng nhập lại.":"The session has ended, please sign in again.","Phiên đăng nhập hết hạn — đăng nhập lại ở trang Web Control":"The session has ended — sign in again on the Web Control page","Phím âm lượng":"Volume buttons","Phóng to":"Larger","Phóng to (×1,1)":"Larger (×1.1)","Phản hồi không hợp lệ":"Invalid answer","Phản hồi không hợp lệ (HTTP":"Invalid answer (HTTP","Phản hồi tuỳ chọn không hợp lệ":"Invalid answer about the preferences","Quá 65536 dòng mẫu (trần matrix_dict) — chưa nhập gì":"More than 65536 lines (limit of matrix_dict) — nothing imported","Quét mạng":"Scan the network","Rảnh":"Idle","Sai định dạng (bỏ qua):":"Wrong format (ignored):","Sai định dạng RRGGBB-TTTTTT — chưa đổi":"Not in the format RRGGBB-TTTTTT — not changed","Sao chép":"Copy","Sao chép dòng":"Copy the line","Sao chép mã":"Copy the code","Sao chép toạ độ vùng chọn":"Copy the coordinates of the region","Sao chép toạ độ vùng tìm":"Copy the coordinates of the search region","Sao chép tất cả":"Copy all","Script khởi động":"Start-up script","Script quá lớn (tối đa 256 KiB)":"The script is too large (at most 256 KiB)","Script trong":"Scripts in","Script trống":"The script is empty","Sinh mã":"Make the code","Soạn mã":"Editor","Sắp xếp dải":"Sort range","Sắp xếp mục":"Sort entry","Sửa mục":"Edit entry","Sửa…":"Edit…","Tham số":"Arguments","Tham số (JSON, tuỳ chọn) — vd. {\"nhom\":1}; đọc bằng utils.launch_args()":"Arguments (JSON, optional), e.g. {\"group\":1}; read them with utils.launch_args()","Tham số phải là đối tượng hoặc mảng JSON":"The arguments must be a JSON object or array","Thao tác":"Actions for","Thao tác dải":"Actions for range","Thao tác mục":"Actions for entry","Thao tác vùng chọn":"Actions for the region","Thao tác vùng tìm":"Actions for the search region","Thay ảnh hiện tại bằng ảnh vừa dán?":"Replace the picture with the pasted one?","Thiết bị":"Device","Thiết bị & dịch vụ":"Device & services","Thiết bị (":"Devices (","Thiếu chữ":"The text is missing","Thu nhỏ":"Smaller","Thu nhỏ (×0,9)":"Smaller (×0.9)","Thu phóng":"Zoom","Thêm":"Add","Thêm bằng tay: 192.168.1.20 hoặc 192.168.1.20:46980":"Add by hand: 192.168.1.20 or 192.168.1.20:46980","Thêm vào danh sách":"Add to the list","Thông báo khi script kết thúc":"Notice when a script ends","Thư mục có hơn":"The folder has more than","Thư mục lua/scripts trống":"The folder lua/scripts is empty","Thư mục mới…":"New folder…","Thư mục trống":"The folder is empty","Thư mục đích":"Target folder","Thư mục:":"Folder:","Thư viện mã nguồn mở nhúng trong ứng dụng:":"Open source libraries in the application:","Thất bại":"Failed","Tiến độ tải lên":"Upload progress","Tiếp tục":"Continue","Toàn văn giấy phép: trong ứng dụng, Cài đặt → Giấy phép thư viện.":"Full licence texts: in the application, Settings → Library licences.","Toạ độ vùng chọn":"Coordinates of the region","Trên thiết bị: mở Tệp → updates → giữ vào gói → Chia sẻ → TrollStore (hoặc cài lại bằng công cụ ký đã dùng). iOS không cho XtouchPR tự cài.":"On the device: open Files → updates → hold the package → Share → TrollStore (or install it again with the signing tool you used). iOS does not let XtouchPR install itself.","Trình duyệt chặn bộ nhớ phiên (sessionStorage) — không đọc được đăng nhập; tắt chặn lưu trữ cho trang rồi đăng nhập lại":"The browser blocks the session storage — the sign-in cannot be read; allow storage for this page and sign in again","Trình duyệt không cho lưu cục bộ — danh sách sẽ mất khi tải lại trang; hãy Tải tệp .txt hoặc Lưu vào máy":"The browser does not allow local storage — the list is lost when the page is loaded again; please download it as .txt or save it on the device","Trình duyệt không cho sao chép — chọn và sao chép thủ công":"The browser does not allow copying — select and copy by hand","Trình duyệt không tạo được PNG":"The browser cannot make a PNG","Trạng thái":"State","Trắng (chữ = điểm không khớp)":"White (glyph = points that do not match)","Trực tiếp":"Live","Tuỳ chọn":"Preferences","Tác vụ bật":"Tasks on","Tách ký tự vào danh sách":"Split the characters into the list","Tên":"Name","Tên không hợp lệ (không chứa / hoặc \\, không bắt đầu bằng dấu chấm)":"Invalid name (no / or \\, no dot at the start)","Tên không được có khoảng trắng/xuống dòng ở đầu hoặc cuối":"A name must not start or end with a space or line break","Tên mẫu 1..40 ký tự":"A template name has 1..40 characters","Tên mới cho":"New name for","Tên quá dài":"The name is too long","Tên script mới (thêm .lua nếu thiếu đuôi)":"Name of the new script (.lua is added when missing)","Tên thư mục mới":"Name of the new folder","Tên trống":"The name is empty","Tên tệp không hợp lệ (không chứa / \\ \" hoặc ký tự điều khiển, ≤ 100 ký tự)":"Invalid file name (no / \\ \" or control characters, ≤ 100 characters)","Tên “":"The name “","Tìm chữ (FindStr)":"Find text (FindStr)","Tìm ma trận (FindMatrix)":"Find a matrix (FindMatrix)","Tìm thấy":"Found","Tô màu cú pháp, khớp ngoặc, từ trùng":"Syntax colours, matching brackets, same words","Tạm dừng":"Pause","Tạo dòng từ điển cho":"Makes dictionary lines for","Tải PNG":"Download PNG","Tải danh sách":"Load the list","Tải lên…":"Upload…","Tải lại tuỳ chọn":"Load the preferences again","Tải tệp .txt":"Download as .txt","Tải ảnh từ địa chỉ":"Load the picture from the address","Tệp":"The file","Tệp .xxt/.xpp không mở được dạng văn bản":".xxt/.xpp files cannot be opened as text","Tệp quá lớn (> 64 MiB) — chưa nhập gì":"The file is too large (> 64 MiB) — nothing imported","Tệp script để tải lên":"Script files to upload","Tệp vừa bị thay bằng bản tải lên — nội dung trong khung là bản cũ của bạn":"The file was just replaced by an upload — the text here is your old version","Tệp đã bị xoá trên máy — nội dung chưa lưu vẫn giữ trong khung; Lưu sẽ tạo lại tệp, Đóng để bỏ":"The file was deleted on the device — the unsaved text stays here; Save creates the file again, Close drops the text","Tệp để gửi":"File to send","Từ điển chữ":"Glyph dictionary","Tự chạy lại script cuối khi dịch vụ gặp sự cố":"Run the last script again when the service fails","Tự nhận":"Automatic","Tự soạn":"Own template","Vai trò:":"Role:","Vùng":"Region","Vùng chọn không có điểm chữ":"The region has no glyph points","Vùng nằm ngoài ảnh":"The region is outside of the picture","Vùng tìm = cả ảnh":"Search region = whole picture","Vùng tìm = vùng chọn":"Search region = region","Vùng tìm nằm ngoài ảnh":"The search region is outside of the picture","Vùng tìm:":"Search region:","Vùng tìm: chưa đặt (mã mẫu dùng 0, 0, 0, 0 = toàn màn hình)":"Search region: not set (the code uses 0, 0, 0, 0 = whole screen)","Vượt 65536 mẫu — chưa nhập gì":"More than 65536 glyphs — nothing imported","Về mẫu mặc định":"Back to the default template","Vừa khung":"Fit","Xem nhị phân":"Binary view","Xoay phải":"Turn right","Xoay trái":"Turn left","Xong trên":"Done on","Xoá":"Delete","Xoá gói":"Delete package","Xoá hết":"Delete all","Xoá nhật ký":"Clear the log","Xoá script":"Delete the script","Xoá thư mục":"Delete the folder","Xoá toàn bộ":"Delete all","Xoá toàn bộ nhật ký engine?":"Clear the whole engine log?","XtouchPR — giao diện Web Control":"XtouchPR — Web Control","XtouchPR • Cập nhật":"XtouchPR • Update","XtouchPR • Dựng từ điển chữ":"XtouchPR • Glyph dictionary","XtouchPR • Điều khiển tập trung":"XtouchPR • Many devices","Xuống":"Down","Xuống cuối":"To the end","cao":"height","chiều cao ngoài 1..512":"height outside of 1..512","chiều rộng ngoài 1..512":"width outside of 1..512","chữ":"text","chữ quá dài":"text too long","cần dạng BITS$chữ$trái.phải.điểm$cao[.rộng]":"must look like BITS$text$left.right.points$height[.width]","Khe ≥":"Gap ≥","cột trống":"empty columns","danh sách mẫu":"the list of glyphs","dòng giống hệt":"identical lines","dòng mẫu đang soạn":"the line being written","dòng quá dài":"line too long","dòng rỗng":"empty line","dòng)":"lines)","dải màu hợp lệ":"valid colour ranges","dải màu đang dùng":"colour ranges in use","dữ liệu không hợp lệ":"invalid data","gói cũ hơn không hiện — xoá bớt để thấy.":"older packages that are not shown — delete some to see them.","http://IP:cổng/snapshot?ext=png":"http://IP:port/snapshot?ext=png","không cập nhật":"not updated","không thêm":"not added","khỏi máy?":"from the device?","là liên kết (symlink) — không ghi xuyên liên kết":"is a link (symlink) — nothing is written through it","là thư mục":"is a folder","lỗi mạng":"network error","matrix_<thời_gian>":"matrix_<time>","máy":"devices","máy thành công — xem cột Kết quả":"devices succeeded — see the Result column","máy…":"devices…","mẫu chữ \"?\"":"glyphs \"?\"","mẫu cùng hình với mẫu khác chữ (giữ cả hai)":"glyphs with the shape of another text (both are kept)","mẫu hỏng trong bộ nhớ trình duyệt (dùng mẫu mặc định)":"damaged templates in the browser (the default ones are used)","mẫu trong danh sách?":"glyphs in the list?","mẫu vào":"glyphs to","mẫu vượt 512":"glyphs above 512","mẫu đã có":"glyphs already there","mục hỏng":"damaged entries","mục vượt trần matrix_dict":"entries above the limits of matrix_dict","mục đầu theo tên":"by name are shown","mục — chỉ hiện":"entries — only the first","nền trắng":"white background","nền đen":"black background","phải":"right","phần cao[.rộng] sai":"wrong part height[.width]","phần trái.phải.điểm sai":"wrong part left.right.points","quá 32 MiB — chưa chọn tệp nào":"is larger than 32 MiB — no file chosen","quá nhiều dấu $":"too many $ signs","rộng":"width","thiếu":"missing:","thiếu chữ":"text missing","thất bại":"failed","trong bộ nhớ trình duyệt":"in the browser","trái":"left","trái/phải phải là số nguyên (tối đa 9 chữ số)":"left/right must be whole numbers (at most 9 digits)","trên máy?":"on the device?","tên tệp (không .png)":"file name (without .png)","tệp":"files","từ ảnh: chọn màu chữ, khoanh vùng, đặt chữ, xuất tệp. Ảnh chỉ xử lý trong trình duyệt.":"from a picture: choose the text colour, mark a region, name the glyph, export the file. The picture stays in the browser.","và TOÀN BỘ nội dung bên trong? Không hoàn tác được.":"and EVERYTHING inside it? This cannot be undone.","và thư mục con (như trang script_choose / script_edit gốc). Quản trị viên có thể kéo thả tệp .lua vào khung này để tải lên thư mục đang mở.":"and its folders (as the pages script_choose / script_edit of the original). An administrator can drop .lua files here to upload them to the open folder.","vì đầy danh sách":"because the list is full","vượt 512 điểm mỗi chiều":"is larger than 512 points in one direction","vẫn được giữ trong trang này.":"is kept in this page.","vừa bị xoá — không mở":"was just deleted — not opened","· dịch vụ gốc":"· original service","· Đọc lại lỗi:":"· Reading again failed:","Đang bận…":"Busy…","Đang chạy":"Running","Đang chọn:":"Chosen:","Đang có thao tác khác trên":"Another action is going on for","Đang dùng":"In use","Đang gửi":"Sending","Đang gửi tới":"Sending to","Đang gửi…":"Sending…","Đang kiểm tra…":"Checking…","Đang kiểm…":"Checking…","Đang kết nối lại…":"Connecting again…","Đang kết nối…":"Connecting…","Đang lưu…":"Saving…","Đang mở…":"Opening…","Đang nhận trực tiếp":"Receiving live","Đang quét mạng nội bộ…":"Scanning the local network…","Đang so với tệp trên máy — thử lại sau giây lát":"Comparing with the file on the device — try again in a moment","Đang sửa mục":"Editing entry","Đang tải lên":"Uploading","Đang tải lên máy này…":"Uploading to this device…","Đang tải ảnh…":"Loading the picture…","Đang tải…":"Loading…","Đang đọc tệp…":"Reading the file…","Đen (chữ = điểm khớp màu)":"Black (glyph = matching points)","Điều hướng":"Navigation","Điều khiển":"Control","Điều khiển tập trung":"Many devices","Đã bật dải":"Switched on range","Đã bắt đầu":"Started","Đã bỏ":"Removed","Đã bỏ vùng chọn":"Region dropped","Đã chuyển dải":"Moved range","Đã chuyển mục":"Moved entry","Đã chọn":"Chosen","Đã có":"Already there:","Đã có mục tên":"There is already an entry called","Đã có script tên":"There is already a script called","Đã có tệp trùng tên":"A file of this name exists","Đã cập nhật mục":"Updated entry","Đã cắt sát (":"Trimmed (","Đã dừng chạy":"Not run:","Đã huỷ":"Cancelled","Đã huỷ nhập tệp đang đọc":"Reading the file was cancelled","Đã huỷ. Xem danh sách bên dưới để biết gói trên máy.":"Cancelled. The list below shows what is on the device.","Đã khôi phục nội dung chưa lưu":"Unsaved text restored","Đã khôi phục nội dung chưa lưu — đang so với tệp trên máy…":"Unsaved text restored — comparing it with the file on the device…","Đã lưu":"Saved","Đã nhân đôi dải":"Duplicated range","Đã nhận":"Received","Đã nhập: thêm":"Imported: added","Đã sao chép":"Copied","Đã sao chép —":"Copied —","Đã sinh mã từ mẫu":"Code made from the template","Đã sửa dải":"Changed range","Đã thêm":"Added","Đã thêm mục":"Added entry","Đã tạm tắt dải":"Switched off range","Đã tạo":"Created","Đã tạo thư mục":"Created the folder","Đã tải":"Downloaded","Đã tải lên":"Uploaded","Đã xoá":"Deleted","Đã xoá danh sách":"The list was deleted","Đã xoá dải":"Deleted range","Đã xoá mục":"Deleted entry","Đã yêu cầu dừng":"Asked to stop","Đã đưa về mặc định nhưng KHÔNG lưu được vào bộ nhớ trình duyệt (đầy hoặc bị chặn) — tải lại trang sẽ về mẫu cũ":"Set back to the default, but this could NOT be stored in the browser (full or blocked) — loading the page again brings the old template back","Đã đổi tên thành":"Renamed to","Đóng":"Close","Đóng và bỏ thay đổi chưa lưu của":"Close and drop the unsaved changes of","Đăng nhập":"Sign in","Đăng nhập thất bại":"Sign-in failed","Đăng xuất":"Sign out","Đăng xuất và bỏ thay đổi chưa lưu của":"Sign out and drop the unsaved changes of","Đưa mẫu \"":"Set the template \"","Đường dẫn chứa ký tự không hợp lệ":"The path contains characters that are not allowed","Đường dẫn lưu không hợp lệ":"Invalid path","Đặt vùng":"Set the region","Đặt vùng tìm":"Set the search region","Địa chỉ":"Address","Địa chỉ phải bắt đầu bằng http:// hoặc https://":"The address must start with http:// or https://","Địa chỉ thiết bị":"Device address","Đổi tên…":"Rename…","điểm":"points","đuôi @ chỉ gồm 0/1":"only 0/1 after @","đuôi @ phải 1..3 bit":"the end after @ must have 1..3 bits","đã bị thay trên máy sau khi mở. Ghi đè bằng nội dung đang soạn?":"was replaced on the device after it was opened. Overwrite it with the text shown here?","đã bị xoá. Lưu sẽ TẠO LẠI tệp với nội dung đang soạn — tiếp tục?":"was deleted. Save will CREATE it AGAIN with the text shown here — go on?","Ảnh":"Picture","Ảnh bit PNG":"Bit picture PNG","Ảnh quá lớn (":"The picture is too large (","Ảnh rỗng":"The picture is empty","Ẩn chữ “Không có SIM” trên thanh trạng thái":"Hide “No SIM” in the status bar","Ứng dụng":"Apps","— chưa nhập gì":"— nothing imported","— chọn từng mục để đặt chữ":"— select each entry to name it","— cùng hình với mục":"— same shape as entry","— hỏi lại mỗi 2 giây":"— asking again every 2 seconds","— không so được với tệp trên máy, Lưu sẽ hỏi trước khi ghi đè":"— cannot be compared with the file on the device, Save asks before it overwrites","— mã sẽ lỗi khi chạy":"— the code will fail when it runs","— phiên bản":"— version","— quá 512, không vẽ xem trước (dùng Cắt sát / Tách ký tự)":"— above 512, no preview (use Trim / Split the characters)","— thử lại sau":"— try again later","— tệp trên máy đã bị thay trong lúc đó":"— the file on the device was replaced meanwhile","— tệp trên máy đã bị xoá, Lưu sẽ tạo lại":"— the file on the device was deleted, Save creates it again","” có khoảng trắng ở đầu/cuối — API web không trỏ đúng mục này":"” has a space at the start or end — the web interface cannot address this entry","… (bỏ qua":"… (skipped","⚠ khoảng trắng đầu/cuối":"⚠ space at the start or end"};
    // Another language: its table by the same Vietnamese texts (iOS/WebLang.swift); what it lacks stays English.
    if (lang !== "en") { var own = (window.MOC_T || {}).p || {}; Object.keys(T).forEach(function (k) { if (typeof own[k] === "string") { T[k] = own[k]; } }); Object.keys(own).forEach(function (k) { if (!(k in T)) { T[k] = own[k]; } }); }
    var all = Object.keys(T).filter(function (k) { return k.length > 1; }).sort(function (a, b) { return b.length - a.length; });
    var any = new RegExp(all.map(function (k) { return k.replace(/[.*+?^${}()|[\]\\]/g, "\\$&"); }).join("|"), "g"), letter = /[A-Za-z\u00c0-\u024f\u1e00-\u1eff]/, mark = /[\u00c0-\u024f\u1e00-\u1eff]/;
    function say(s) {
      var t = s.replace(/\s+/g, " ").trim(); if (!t) { return s; }
      var lead = /^\s/.test(s) ? " " : "", tail = /\s$/.test(s) ? " " : "";
      if (Object.prototype.hasOwnProperty.call(T, t)) { return lead + T[t] + tail; }        // also words without a mark: "cao"
      if (!mark.test(t)) { return s; }
      return s.replace(any, function (w, at) {
        var a = s.charAt(at - 1), b = s.charAt(at + w.length);
        return (letter.test(a) && letter.test(w.charAt(0))) || (letter.test(b) && letter.test(w.charAt(w.length - 1))) ? w : T[w];
      });
    }
    var OWN = "pre,textarea,code,script,style,[translate=no]", ATTR = ["placeholder", "title", "aria-label"];
    function text(n) { var p = n.parentElement; if (!p || p.closest(OWN)) { return; } var v = n.nodeValue, w = p.tagName === "OPTION" && !Object.prototype.hasOwnProperty.call(T, v.trim()) && !/^(\(|\d+\. )/.test(v) ? v : say(v); if (w !== v) { n.nodeValue = w; } }
    function one(e) { ATTR.forEach(function (a) { var v = e.getAttribute(a); if (v) { var w = say(v); if (w !== v) { e.setAttribute(a, w); } } }); }
    function walk(n) {
      if (n.nodeType === 3) { text(n); return; }
      if (n.nodeType !== 1) { return; }
      one(n); if (n.matches(OWN)) { return; }
      for (var c = n.firstChild; c; c = c.nextSibling) { walk(c); }
    }
    document.title = say(document.title);
    if (document.body) { walk(document.body); }
    new MutationObserver(function (list) { list.forEach(function (m) { if (m.type === "characterData") { text(m.target); } else if (m.type === "attributes") { one(m.target); } else { m.addedNodes.forEach(walk); } }); })
      .observe(document.documentElement, { subtree: true, childList: true, characterData: true, attributes: true, attributeFilter: ATTR });
    ["alert", "confirm", "prompt"].forEach(function (k) { var f = window[k]; window[k] = function (t, d) { return arguments.length > 1 ? f.call(window, say(String(t)), d) : f.call(window, say(String(t))); }; });
  })();

"""#

    static let css = #"""
  /* ===== Giao diện chung ===== */
  :root { color-scheme: light; --tint: #00757f; --onTint: #fff; --line: #dde8e8; --fill: #eaf3f3; --side: #fff; --card: #fff; --page: #f4f8f8; --text: #14282c; --mute: #546b70; --on: #e0f4f2; --err: #bb3046; --ok: #0a7d4f; }
  :root[data-theme=dark] { color-scheme: dark; --tint: #5fe0cc; --onTint: #04211f; --line: #263539; --fill: #1b2a2f; --side: #131d21; --card: #131d21; --page: #0c1417; --text: #e8f3f3; --mute: #9fb6ba; --on: #12383c; --err: #ff96a2; --ok: #63dc93; }
  html { -webkit-text-size-adjust: 100%; scroll-padding-top: 64px; background: var(--page); }
  body { font: 13px/1.45 -apple-system, system-ui, "Segoe UI", Roboto, sans-serif; background: var(--page); color: var(--text); max-width: none; margin: 0;
    padding: 68px max(14px, env(safe-area-inset-right)) max(14px, env(safe-area-inset-bottom)) max(14px, env(safe-area-inset-left)); }
  body > h1 { position: absolute; width: 1px; height: 1px; overflow: hidden; clip-path: inset(50%); }      /* the head of the page says it */
  section { background: var(--card); border-color: var(--line); border-radius: 14px; box-shadow: 0 2px 5px #14282c08; padding: 12px 14px; margin: 0 0 12px; } .err { color: var(--err); } .ok { color: var(--ok); } h2 { font-size: 13.5px; margin: 0 0 8px; }
  button, input, select, textarea { border-radius: 8px; font-size: 13px; } button { background: var(--tint); color: var(--onTint); padding: 6px 12px; min-height: 34px; font-weight: 550; }
  button:focus-visible, a:focus-visible, input:focus-visible, select:focus-visible, textarea:focus-visible { outline: 2px solid var(--tint); outline-offset: 1px; }
  button.danger { background: #c22e46; color: #fff; } button:focus-visible { box-shadow: none; }
  a { color: var(--tint); }
  button.secondary { background: var(--card); color: var(--text); box-shadow: inset 0 0 0 1px var(--line); } input[type=checkbox], input[type=radio] { accent-color: var(--tint); }
  img, table, input, select, label { max-width: 100%; } input[type=file] { min-width: 0; }
  .muted { opacity: 1; color: var(--mute); font-size: 12.5px; }
  svg { stroke-width: 1.8; stroke-linecap: round; stroke-linejoin: round; } header.moc button svg, nav.moc a svg { width: 18px; height: 18px; flex: none; stroke: currentColor; fill: none; }
  header.moc { position: fixed; inset: 0 0 auto 0; height: 54px; box-sizing: border-box; display: flex; align-items: center; gap: 8px; padding: 0 16px; background: var(--card); border-bottom: 1px solid var(--line); z-index: 30; }
  header.moc b { display: flex; align-items: center; gap: 10px; width: 168px; font-size: 16.5px; letter-spacing: -.5px; } header.moc b svg { width: 28px; height: 28px; border-radius: 7px; flex: none; }
  header.moc .t { font-size: 16px; font-weight: 650; border-left: 1px solid var(--line); padding-left: 16px; white-space: nowrap; min-width: 0; } header.moc small { display: none; } header.moc .sp { flex: 1; }
  header.moc .chip { display: inline-flex; align-items: center; gap: 9px; max-width: 260px; padding: 6px 12px; margin-right: 4px; border-radius: 99px; background: var(--page); color: var(--mute); font-size: 12px; white-space: nowrap; }
  header.moc .chip span { overflow: hidden; text-overflow: ellipsis; } header.moc .chip i { width: 8px; height: 8px; border-radius: 50%; background: #9fb2c8; flex: none; } header.moc .chip.on { background: var(--on); color: var(--ok); } header.moc .chip.on i { background: var(--ok); }
  header.moc button { display: inline-flex; align-items: center; gap: 6px; min-height: 34px; padding: 6px 12px; background: var(--card); color: var(--text); border: 1px solid var(--line); box-shadow: none; flex: none; }
  header.moc button:disabled { opacity: 1; color: var(--mute); background: var(--page); } header.moc #mocRun:enabled { background: #0a7d4f; border-color: #0a7d4f; color: #fff; } header.moc #mocStop:enabled { background: #c22e46; border-color: #c22e46; color: #fff; } header.moc #mocMenu { display: none; }
  nav.moc { position: fixed; top: 54px; left: 0; bottom: 0; width: 200px; box-sizing: border-box; overflow-y: auto; padding: 4px 10px 10px; background: var(--side); border-right: 1px solid var(--line); z-index: 25; }
  nav.moc h4 { margin: 14px 10px 5px; font-size: 10px; letter-spacing: 1.1px; text-transform: uppercase; color: var(--mute); font-weight: 600; }
  nav.moc a { display: flex; align-items: center; gap: 11px; padding: 7px 10px; border-radius: 8px; color: inherit; text-decoration: none; font-weight: 500; letter-spacing: -.15px; } nav.moc a svg { stroke: var(--mute); }
  nav.moc a[aria-current] { background: var(--on); color: var(--tint); font-weight: 600; box-shadow: inset 3px 0 var(--tint); } nav.moc a[aria-current] svg { stroke: var(--tint); }
  nav.moc .themes { display: flex; gap: 4px; margin: 14px 4px 6px; padding: 3px; background: var(--page); border-radius: 10px; } nav.moc .themes button { flex: auto; background: none; color: var(--mute); padding: 4px 2px; min-height: 30px; font-size: 11.5px; white-space: nowrap; }
  nav.moc select.lang { display: block; box-sizing: border-box; min-width: 0; flex: none; max-width: calc(100% - 8px); width: calc(100% - 8px); margin: 6px 4px; min-height: 32px; font-size: 12.5px; }
  nav.moc .themes button[aria-pressed=true] { background: var(--card); color: var(--text); box-shadow: 0 1px 3px #0002; }
  @media (max-width: 960px) { nav.moc { transform: translateX(-102%); width: 232px; transition: transform .16s; } nav.moc.open { transform: none; box-shadow: 0 0 0 100vmax #0006; } header.moc #mocMenu { display: inline-flex; } header.moc b { width: auto; } header.moc .t { display: none; } }
  @media (max-width: 760px) { header.moc { padding: 0 9px; gap: 6px; } header.moc b, header.moc .chip, header.moc .sp, header.moc button span { display: none; } header.moc button { width: 35px; padding: 0; justify-content: center; }
    header.moc .t { display: grid; flex: 1 1 40px; border: 0; padding: 0; font-size: 14px; line-height: 1.25; } header.moc .t span, header.moc .t small { display: block; overflow: hidden; text-overflow: ellipsis; } header.moc small { font-size: 11px; font-weight: 500; color: var(--mute); } header.moc small.on { color: var(--ok); }
    body { padding: 64px 10px 10px; } }
  @media (hover: hover) { nav.moc a:hover { background: var(--fill); } button:not(:disabled):hover { filter: brightness(1.08); } }
  /* Ngón tay: vùng chạm ≥ 44 điểm như iOS; ô nhập ≥ 16px để Safari không tự phóng to. */
  @media (pointer: coarse) { button:not(header.moc *):not(nav.moc *), select, input:not([type=checkbox]):not([type=radio]) { min-height: 44px; } input, select, textarea { font-size: max(16px, 1rem); }
    input[type=checkbox], input[type=radio] { width: 22px; height: 22px; vertical-align: middle; } }
  @media (max-width: 599px) { .row > button { flex: 1 1 auto; } section { padding: 11px; margin: 0 0 10px; } }
  @media (min-width: 961px) { body { padding-left: 214px; } body > section { max-width: 1452px; box-sizing: border-box; } }
  @media (min-width: 1240px) {
    body.cols { display: grid; grid-template-columns: minmax(0,1fr) minmax(0,1fr); column-gap: 14px; align-items: start; align-content: start; }
    body.cols > *:not(.half) { grid-column: 1 / -1; } body.cols > .tall { grid-row: span 2; }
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

  window.MocUI = { menu: menu, show: show, close: function () { close(false); }, isOpen: function () { return !!open; }, sortable: sortable, moveItem: moveItem, dropIndex: dropIndex, grip: grip };
})();
"""#

    /// What the head and the menu do, as in the console: state every 2.5 seconds, run / pause / stop of the chosen script, theme and language.
    static let frame = #"""
(function () {
  "use strict";
  var head = document.querySelector("header.moc"); if (head) { start(); } else { document.addEventListener("DOMContentLoaded", start); }
  function start() {
    head = document.querySelector("header.moc"); if (!head) { return; }
    var nav = document.querySelector("nav.moc"), chip = head.querySelector(".chip"), say = chip.lastChild, small = head.querySelector("small"), $ = function (i) { return document.getElementById(i); };
    var running = false, paused = false, out = false, chosen = "", picked = "", note = kept("sessionStorage", "moc_token") ? "" : "Đang kết nối…", asked = 0, polling = 0, which = 0, rounds = 0, acting = {}, PATH = { run: "M6 3l14 9-14 9z", pause: "M8 5v14M16 5v14" };
    function kept(where, key, value) { try { if (value === undefined) { return window[where].getItem(key) || ""; } if (value) { window[where].setItem(key, value); } else { window[where].removeItem(key); } } catch (e) { /* not stored */ } return ""; }
    function call(path, body, signal) {
      var token = kept("sessionStorage", "moc_token"); if (!token) { return Promise.reject(new Error("no session")); }
      return fetch(path, { method: body === undefined ? "GET" : "POST", headers: { "Authorization": "Bearer " + token, "Content-Type": "application/json" }, body: body === undefined ? undefined : JSON.stringify(body), signal: signal })
        .then(function (r) { return r.json().catch(function () { return null; }).then(function (j) { if (!r.ok || (j && j.code)) { throw new Error(r.status === 401 ? "no session" : j && j.detail === "selection changed" ? "Script được chọn vừa đổi, chưa chạy gì. Hãy bấm Chạy lại." : (j && (j.message || j.error)) || "HTTP " + r.status); } return j; }); });
    }
    function show() {
      var word = note || (running ? (paused ? "Tạm dừng" : "Đang chạy") : chosen ? "" : "Sẵn sàng");
      [say, small].forEach(function (n) {
        n.textContent = ""; if (word) { n.appendChild(document.createTextNode(word)); }
        if (chosen && !note) { var f = document.createElement("span"); f.setAttribute("translate", "no"); f.textContent = (word ? " · " : "") + chosen; n.appendChild(f); }
      });
      chip.className = "chip" + (running ? " on" : ""); small.className = running ? "on" : ""; chip.title = chosen;
      $("mocRun").disabled = running || out || !!acting.mocRun; $("mocStop").disabled = !running; $("mocPause").disabled = !running || !!acting.mocPause;
      $("mocPause").querySelector("path").setAttribute("d", paused ? PATH.run : PATH.pause);
      var name = paused ? "Tiếp tục" : "Tạm dừng"; if ($("mocPause").dataset.name !== name) { $("mocPause").dataset.name = name; $("mocPause").lastChild.textContent = name; $("mocPause").title = name; $("mocPause").setAttribute("aria-label", name); }
    }
    // Only the newest question counts, whatever order the answers come in; the page itself (poll) asks no second time while one is on its way.
    function state(poll) {
      if (poll && polling) { return Promise.resolve(); }
      var me = ++asked, stop = window.AbortController ? new AbortController() : null, timer = setTimeout(function () { if (stop) { stop.abort(); } if (polling === me) { polling = 0; } }, 8000); polling = me;
      return call("/api/status", undefined, stop ? stop.signal : undefined).then(function (j) { if (me === asked) { note = ""; out = false; running = !!(j && j.running); paused = !!(j && j.paused); show(); } },
        function (e) { if (me === asked) { out = e.message === "no session"; if (out) { running = false; } note = out ? "Cần đăng nhập" : "Mất kết nối"; show(); } }).then(function () { clearTimeout(timer); if (polling === me) { polling = 0; } });
    }
    function file() { var me = ++which; return call("/get_selected_script_file", { path: true }).then(function (j) { if (me !== which) { return; } var f = j && j.data && (j.data.filename || j.data); picked = (j && j.data && j.data.path) || ""; chosen = (typeof f === "string" ? f : "").split("/").pop(); show(); }).catch(function () {}); }
    // The button waits until the device has answered and said how it stands. The script is named in the request: when another one is chosen by now, the device refuses.
    function order(id, path, body) {
      $(id).addEventListener("click", function () {
        if (acting[id]) { return; }
        acting[id] = true; show();
        call(path(), body ? body() : {}).catch(function (e) { file(); note = e.message === "no session" ? "Cần đăng nhập" : e.message || "Không làm được"; show(); return new Promise(function (r) { setTimeout(r, 3500); }); })
          .then(function () { return new Promise(function (r) { setTimeout(r, 250); }); }).then(function () { return state(); }).then(function () { acting[id] = false; show(); });
      });
    }
    order("mocRun", function () { return "/launch_script_file"; }, function () { return { filename: picked, reported: true }; }); order("mocStop", function () { return "/stop_script"; });
    order("mocPause", function () { return paused ? "/resume_script" : "/pause_script"; });
    $("mocMenu").addEventListener("click", function (e) { nav.classList.toggle("open"); e.stopPropagation(); });
    document.addEventListener("click", function (e) { if (!nav.contains(e.target)) { nav.classList.remove("open"); } }); document.addEventListener("keydown", function (e) { if (e.key === "Escape") { nav.classList.remove("open"); } });
    function group(label, key, now, items) {
      var g = document.createElement("div"); g.className = "themes"; g.setAttribute("role", "group"); g.setAttribute("aria-label", label);
      items.forEach(function (t) { var b = document.createElement("button"); b.type = "button"; b.textContent = t[1]; b.setAttribute("aria-pressed", String(t[0] === now)); b.addEventListener("click", function () { kept("localStorage", key, t[0]); location.reload(); }); g.appendChild(b); });
      nav.appendChild(g);
    }
    group("Giao diện", "moc_theme", kept("localStorage", "moc_theme"), [["", "Tự động"], ["light", "Sáng"], ["dark", "Tối"]]);
    // The language: what was chosen, or the one of the browser ("Tự động").
    var pick = document.createElement("select"), mine = kept("localStorage", "moc_lang"); pick.className = "lang"; pick.setAttribute("aria-label", "Ngôn ngữ");
    [["", "Tự động"]].concat(window.MOC_LANGS || []).forEach(function (t) { var o = document.createElement("option"); o.value = t[0]; o.textContent = t[1]; if (t[0]) { o.setAttribute("translate", "no"); } pick.appendChild(o); });
    pick.value = (window.MOC_LANGS || []).some(function (t) { return t[0] === mine; }) ? mine : "";
    pick.addEventListener("change", function () { kept("localStorage", "moc_lang", pick.value); location.reload(); }); nav.appendChild(pick);
    show(); (window.MocStart || function (f) { f(); })(function () {
      state().then(file); setInterval(function () { if (document.hidden) { return; } state(true); if (++rounds % 2 === 0) { file(); } }, 2500);
      document.addEventListener("visibilitychange", function () { if (!document.hidden) { polling = 0; state(true); file(); } });
    });
  }
})();
"""#
}
