import SwiftUI

struct ArchivePanel: View {
    let url: URL
    @EnvironmentObject private var journal: Journal
    @Environment(\.dismiss) private var dismiss
    @State private var extracting = false
    @State private var failure = ""

    var body: some View {
        Form {
            Text(tr("Giải nén vào thư mục mới bên cạnh tệp ZIP. Không ghi đè tệp có sẵn."))
            Text(tr("Hỗ trợ tối đa 256 mục, tổng 32 MiB. Chỉ nhận thư mục, ảnh PNG và tài liệu văn bản được hỗ trợ."))
            Button(tr("Giải nén ZIP")) {
                failure = ""
                extracting = true
                Task {
                    defer { extracting = false }
                    do {
                        try await Task.detached { try DocumentArchive.extract(url) }.value
                        journal.record(tr("Đã giải nén ZIP"))
                        dismiss()
                    } catch { failure = error.localizedDescription }
                }
            }.disabled(extracting)
            if extracting { ProgressView() }
            if !failure.isEmpty { Text(failure).foregroundColor(.red) }
        }
        .navigationBarBackButtonHidden(extracting)
        .navigationTitle(url.lastPathComponent)
    }
}
