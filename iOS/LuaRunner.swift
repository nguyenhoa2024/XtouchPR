import Foundation

struct LuaResult {
    let output: String
    let failed: Bool
}

enum LuaRunner {
    static func run(_ code: String, _ input: String, bundle: Bundle = .main) -> LuaResult {
        guard !code.utf8.contains(0), !input.utf8.contains(0) else {
            return LuaResult(output: tr("Không hỗ trợ byte 0", bundle: bundle), failed: true)
        }
        var buffer = [CChar](repeating: 0, count: 65537)
        let status = buffer.withUnsafeMutableBufferPointer { ptr in
            moc_run(code, input, ptr.baseAddress, ptr.count)
        }
        guard let output = buffer.withUnsafeBufferPointer({ $0.baseAddress.flatMap { String(validatingUTF8: $0) } }) else {
            return LuaResult(output: tr("Kết quả không phải UTF-8", bundle: bundle), failed: true)
        }
        guard status != 0 else { return LuaResult(output: output, failed: false) }
        // Translate only known bridge diagnostics. Preserve the script's own messages.
        let detail: String
        switch output {
        case "Thiếu bộ nhớ": detail = tr("Thiếu bộ nhớ", bundle: bundle)
        case "Vượt giới hạn lệnh": detail = tr("Vượt giới hạn lệnh", bundle: bundle)
        case "Dữ liệu quá dài": detail = tr("Dữ liệu quá dài", bundle: bundle)
        case "Cần trả về chuỗi bằng return": detail = tr("Cần trả về chuỗi bằng return", bundle: bundle)
        case "Kết quả quá dài hoặc chứa byte 0":
            detail = tr("Kết quả quá dài hoặc chứa byte 0", bundle: bundle)
        default: detail = output
        }
        return LuaResult(output: tr("Lỗi Lua — ", bundle: bundle) + detail, failed: true)
    }
}

extension LuaRunner {
    static func syntaxError(_ source: String) -> String? {
        guard source.utf8.count <= TextDocument.textLimit else { return tr("Tệp vượt 2 MiB") }
        guard !source.utf8.contains(0) else { return tr("Không hỗ trợ byte 0") }
        var buffer = [CChar](repeating: 0, count: 2048)
        let code = buffer.withUnsafeMutableBufferPointer {
            moc_check_syntax(source, $0.baseAddress, $0.count)
        }
        guard code != 0 else { return nil }
        return buffer[0] == 0 ? tr("Lỗi Lua") : String(cString: buffer)
    }
    /// A whole script as bytes: any length and encoding, zero bytes, chunks of Lua. A mark in front and the "#!" line do not count.
    static func syntaxError(data: Data) -> String? {
        let body = ScriptSource.body(data)
        var buffer = [CChar](repeating: 0, count: 2048)
        let code = body.withUnsafeBytes { p in p.baseAddress.map { s in buffer.withUnsafeMutableBufferPointer { moc_check_syntax_n(s.assumingMemoryBound(to: CChar.self), p.count, $0.baseAddress, $0.count) } } ?? 0 }
        guard code != 0 else { return nil }
        return buffer[0] == 0 ? tr("Lỗi Lua") : String(decoding: buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
    }
}
