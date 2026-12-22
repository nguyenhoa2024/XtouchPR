#if os(iOS)
import SwiftUI
import WebKit

/// Xem trang HTML trên máy bằng WebKit, có JavaScript (Web Viewer của bản gốc). Trang chỉ đọc được các tệp trong CÙNG thư mục; liên kết http(s) mở bằng Safari,
/// không điều hướng ngay trong khung.
struct HtmlViewer: UIViewRepresentable {
    let url: URL

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()                  // trang thử không để lại cookie/bộ nhớ cho lần sau
        let view = WKWebView(frame: .zero, configuration: config)
        view.navigationDelegate = context.coordinator
        load(view, context.coordinator)
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) { if context.coordinator.shown != url { load(view, context.coordinator) } }

    private func load(_ view: WKWebView, _ c: Coordinator) {
        c.shown = url
        view.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var shown: URL?
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            // Khung chính chỉ hiện tệp trên máy: mọi điều hướng ra ngoài (kể cả do JavaScript hay thẻ meta refresh) bị chặn; chỉ khi người dùng bấm liên kết mới mở bằng
            // ứng dụng ngoài. Khung con (iframe) được tải như trang thường.
            guard let target = action.request.url, action.targetFrame?.isMainFrame ?? true, let scheme = target.scheme?.lowercased(), !["file", "about", "data", "blob"].contains(scheme) else {
                decisionHandler(.allow); return
            }
            decisionHandler(.cancel)
            if action.navigationType == .linkActivated, ["http", "https", "mailto", "tel"].contains(scheme) { UIApplication.shared.open(target) }
        }
    }
}
#endif
