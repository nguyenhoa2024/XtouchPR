#if os(iOS)
import SwiftUI
import WebKit

/// Xem trang HTML trên máy bằng WebKit, có JavaScript (Web Viewer của bản gốc). Trang chỉ đọc được các tệp trong CÙNG thư mục; liên kết http(s) mở bằng Safari,
/// không điều hướng ngay trong khung. Không tải được (tệp vừa bị xoá, không đọc được, tiến trình WebKit chết) thì nói rõ và cho thử lại.
struct HtmlViewer: View {
    let url: URL
    private struct Load: Equatable { let url: URL, round: Int }
    @State private var round = 0
    @State private var ready: Load?              // đã kiểm đọc được, giao cho WebKit
    @State private var failure: String?

    var body: some View {
        ZStack {
            if let ready { HtmlPage(url: ready.url, round: ready.round) { failure = $0 } }
            if let failure {
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle").font(.largeTitle).foregroundColor(.orange)
                    Text(tr("Không mở được trang.")).font(.headline)
                    Text(verbatim: failure).font(.footnote).foregroundColor(.secondary).multilineTextAlignment(.center).textSelection(.enabled)
                    Button(tr("Thử lại")) { round += 1 }.buttonStyle(.borderedProminent)
                }
                .padding(24).frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(UIColor.systemBackground))
            } else if ready == nil { ProgressView() }
        }
        .task(id: Load(url: url, round: round)) {
            let want = Load(url: url, round: round), file = url
            guard ready != want else { return }                    // quay lại màn hình: giữ trang đang xem
            failure = nil; ready = nil
            // loadFileURL với tệp không đọc được có khi chỉ ra trang trắng -> mở thử trước.
            do { try await OffMain.run { try FileHandle(forReadingFrom: file).close() }; ready = want }
            catch { if !Task.isCancelled { failure = error.localizedDescription } }
        }
    }
}

private struct HtmlPage: UIViewRepresentable {
    let url: URL
    let round: Int
    let failed: (String) -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()                  // trang thử không để lại cookie/bộ nhớ cho lần sau
        let view = WKWebView(frame: .zero, configuration: config)
        view.navigationDelegate = context.coordinator
        load(view, context.coordinator)
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {
        context.coordinator.failed = failed
        if context.coordinator.shown != url || context.coordinator.round != round { load(view, context.coordinator) }
    }

    static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) { coordinator.failed = nil; view.navigationDelegate = nil; view.stopLoading() }

    private func load(_ view: WKWebView, _ c: Coordinator) {
        c.shown = url; c.round = round; c.failed = failed
        view.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var shown: URL?, round = 0, failed: ((String) -> Void)?
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            // Khung chính chỉ hiện tệp trên máy: mọi điều hướng ra ngoài (kể cả do JavaScript hay thẻ meta refresh) bị chặn; chỉ khi người dùng bấm liên kết mới mở bằng
            // ứng dụng ngoài. Khung con (iframe) được tải như trang thường.
            guard let target = action.request.url, action.targetFrame?.isMainFrame ?? true, let scheme = target.scheme?.lowercased(), !["file", "about", "data", "blob"].contains(scheme) else {
                decisionHandler(.allow); return
            }
            decisionHandler(.cancel)
            if action.navigationType == .linkActivated, ["http", "https", "mailto", "tel"].contains(scheme) { UIApplication.shared.open(target) }
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { report(error) }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { report(error) }
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { failed?(tr("Trang dùng quá nhiều bộ nhớ hoặc bị lỗi nên đã dừng.")) }

        /// Điều hướng bị chính ứng dụng chặn (liên kết ra ngoài) hoặc bị trang khác thay thế không phải lỗi tải trang.
        private func report(_ error: Error) {
            let e = error as NSError
            if e.domain == NSURLErrorDomain && e.code == NSURLErrorCancelled || e.domain == "WebKitErrorDomain" && e.code == 102 { return }
            failed?(e.localizedDescription)
        }
    }
}
#endif
