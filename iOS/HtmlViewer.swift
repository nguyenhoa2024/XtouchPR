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
                    Button(tr("Thử lại")) { round += 1 }.filledButton()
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
        view.uiDelegate = context.coordinator.dialogs
        load(view, context.coordinator)
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {
        context.coordinator.failed = failed
        if context.coordinator.shown != url || context.coordinator.round != round { load(view, context.coordinator) }
    }

    static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) { coordinator.failed = nil; view.navigationDelegate = nil; view.uiDelegate = nil; coordinator.dialogs.close(); view.stopLoading() }

    private func load(_ view: WKWebView, _ c: Coordinator) {
        c.shown = url; c.round = round; c.failed = failed; c.dialogs.muted = false
        view.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var shown: URL?, round = 0, failed: ((String) -> Void)?
        let dialogs = PageDialogs()
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            // Khung chính chỉ hiện tệp trên máy: mọi điều hướng ra ngoài (kể cả do JavaScript hay thẻ meta refresh) bị chặn; chỉ khi người dùng bấm liên kết mới mở bằng
            // ứng dụng ngoài. Khung con (iframe) được tải như trang thường.
            guard let target = action.request.url, action.targetFrame?.isMainFrame ?? true, let scheme = target.scheme?.lowercased(), !["file", "about", "data", "blob"].contains(scheme) else {
                decisionHandler(.allow); return
            }
            decisionHandler(.cancel)
            if action.navigationType == .linkActivated, ["http", "https", "mailto", "tel"].contains(scheme) { UIApplication.shared.open(target) { ok in if !ok { Task { @MainActor in AppNotices.shared.fail(String(format: tr("Không mở được %@."), target.absoluteString)) } } } }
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

/// alert(), confirm(), prompt() and links that open a new window. Without this WebKit silently ignores them.
final class PageDialogs: NSObject, WKUIDelegate {
    /// WebKit requires exactly ONE answer: if the box is dismissed without a button, deinit answers "cancel".
    private final class Answer<Value> {
        private var reply: ((Value) -> Void)?
        private let none: Value
        init(_ none: Value, _ reply: @escaping (Value) -> Void) { self.none = none; self.reply = reply }
        func send(_ value: Value) { let r = reply; reply = nil; r?(value) }
        deinit { reply?(none) }
    }
    /// The user chose to block: a page that keeps opening dialogs can still be left.
    var muted = false
    private var count = 0
    private weak var alert: UIAlertController?

    func close() { muted = true; alert?.dismiss(animated: false) }

    private func ask(_ webView: WKWebView, _ message: String, build: (UIAlertController) -> Void) {
        // A script page layered above dialogs (level > 0) would hide the box: do not show it.
        guard !muted, webView.window != nil, webView.layer.zPosition <= 0, let host = topViewController(), host.viewIfLoaded?.window != nil, !host.isBeingDismissed else { return }
        let title = webView.title ?? "", box = UIAlertController(title: title.isEmpty ? tr("Trang web") : String(title.prefix(80)), message: String(message.prefix(4000)), preferredStyle: .alert)
        build(box)
        count += 1
        if count > 2 { box.addAction(UIAlertAction(title: tr("Chặn hộp thoại của trang"), style: .destructive) { [weak self] _ in self?.muted = true }) }
        alert = box
        host.present(box, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let answer = Answer(()) { _ in completionHandler() }
        ask(webView, message) { $0.addAction(UIAlertAction(title: "OK", style: .default) { _ in answer.send(()) }) }
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let answer = Answer(false, completionHandler)
        ask(webView, message) {
            $0.addAction(UIAlertAction(title: tr("Huỷ"), style: .cancel) { _ in answer.send(false) })
            $0.addAction(UIAlertAction(title: "OK", style: .default) { _ in answer.send(true) })
        }
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (String?) -> Void) {
        let answer = Answer(nil, completionHandler)
        ask(webView, prompt) { box in
            box.addTextField { $0.text = defaultText }
            box.addAction(UIAlertAction(title: tr("Huỷ"), style: .cancel) { _ in answer.send(nil) })
            box.addAction(UIAlertAction(title: "OK", style: .default) { [weak box] _ in answer.send(box?.textFields?.first?.text ?? "") })
        }
    }

    /// target="_blank", window.open: open in the same view (decidePolicyFor already blocks external addresses in the file viewer).
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil { webView.load(navigationAction.request) }
        return nil
    }
}
#endif
