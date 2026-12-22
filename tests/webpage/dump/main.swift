// dump <thư mục> — ghi HTML HOÀN CHỈNH (đã ghép giao diện chung) của các trang ra tệp cho bộ kiểm WebKit/gjs.
import Foundation
let out = URL(fileURLWithPath: CommandLine.arguments[1])
let pages = [("control", WebControlPage.html, "/panel.html"), ("matrix_dict", WebMatrixDictPage.html, "/matrix_dict"), ("cc", WebCentralPage.html, "/cc"), ("upgrade", WebUpgradePage.html, "/upgrade")]
for (name, html, active) in pages {
    let full = WebTheme.page(html, active: active)
    for mark in ["/*THEME*/", "<!--NAV-->", "<!--UI-->"] where !html.contains(mark) || full.contains(mark) { print("thiếu/không thay dấu \(mark) ở \(name)"); exit(1) }
    try! Data(full.utf8).write(to: out.appendingPathComponent(name + ".html"))
}
try! Data(WebTheme.ui.utf8).write(to: out.appendingPathComponent("ui.js"))
print("DUMP OK")
