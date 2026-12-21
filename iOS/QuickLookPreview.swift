#if os(iOS)
import SwiftUI
import QuickLook

/// Xem trước tệp không phải văn bản/ảnh PNG/ZIP bằng QuickLook công khai (ảnh, video, âm thanh, PDF, HTML, Office…)
/// — thay cho Media player / Web viewer riêng của bản gốc (XXTEMediaPlayerController, XXTEWebViewerController).
/// Chỉ xem (không sửa); loại QuickLook không hỗ trợ: hiện màn "không xem trước được" của hệ thống.
struct QuickLookPreview: UIViewControllerRepresentable {
    let url: URL

    func makeCoordinator() -> Coordinator { Coordinator(url) }

    func makeUIViewController(context: Context) -> QLPreviewController {
        let controller = QLPreviewController()
        controller.dataSource = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: QLPreviewController, context: Context) {
        guard context.coordinator.url != url else { return }
        context.coordinator.url = url
        controller.reloadData()
    }

    final class Coordinator: NSObject, QLPreviewControllerDataSource {
        var url: URL
        init(_ url: URL) { self.url = url }
        func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }
        func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem {
            url as NSURL
        }
    }
}
#endif
