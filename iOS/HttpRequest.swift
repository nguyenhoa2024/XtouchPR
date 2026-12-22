import Foundation

/// Một yêu cầu HTTP trọn vẹn của Web Control (một yêu cầu mỗi kết nối, thân nhỏ giữ trong bộ nhớ; thân lớn đi đường UploadStream). Test: tests/webapi.
struct HTTPRequest {
    let method: String
    let path: String
    let headers: [String: String]   // khoá viết thường
    let body: Data
    var rawQuery = ""               // phần sau "?" (route /api/* gốc dùng ?path=, ?last=, ?md5, ?directory)
    var query: [String: String] { WebApiCompat.parseQuery(rawQuery) }

    var jsonBody: [String: Any]? {
        guard !body.isEmpty,
              let obj = try? JSONSerialization.jsonObject(with: body) as? [String: Any] else { return nil }
        return obj
    }

    enum Parsed {
        case more                   // chưa đủ tiêu đề hoặc thân
        case bad(Int)               // mã HTTP phải trả rồi đóng: không bao giờ chạy route với thân đọc sai
        case done(HTTPRequest)
    }
    static let bodyLimit: Int64 = 256 * 1024

    static func parse(_ data: Data) -> Parsed {
        guard let range = data.range(of: Data([13, 10, 13, 10])) else { return .more }
        guard let headerText = String(data: data.subdata(in: data.startIndex ..< range.lowerBound), encoding: .utf8) else { return .bad(400) }
        var lines = headerText.components(separatedBy: "\r\n")
        let reqParts = lines.removeFirst().split(separator: " ")
        guard reqParts.count >= 2 else { return .bad(400) }
        var path = String(reqParts[1]), rawQuery = ""
        if let q = path.firstIndex(of: "?") {                 // bỏ query string khỏi path
            rawQuery = String(path[path.index(after: q)...])
            path = String(path[path.startIndex..<q])
        }
        var headers: [String: String] = [:]
        for line in lines where !line.isEmpty {
            if let c = line.firstIndex(of: ":") {
                headers[line[line.startIndex..<c].trimmingCharacters(in: .whitespaces).lowercased()] = line[line.index(after: c)...].trimmingCharacters(in: .whitespaces)
            }
        }
        guard headers["content-length"] == nil || headers["transfer-encoding"] == nil else { return .bad(400) }
        // Content-Length hoặc chunked; mô tả thân sai -> từ chối (trước đây coi như thân rỗng, PUT chunked làm tệp thành 0 byte).
        guard var decoder = HttpBody(HttpHead(method: "", target: "", headers: headers), limit: bodyLimit) else { return .bad(headers["transfer-encoding"] == nil ? 400 : 501) }
        do {
            let body = try decoder.feed(data.subdata(in: range.upperBound ..< data.endIndex))
            guard decoder.isDone else { return .more }
            return .done(HTTPRequest(method: String(reqParts[0]), path: path, headers: headers, body: body, rawQuery: rawQuery))
        } catch { return .bad(error as? HttpBody.Failure == .tooLarge ? 413 : 400) }
    }
}
