import CryptoKit
import XCTest
@testable import XtouchPR

private final class StateProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        guard let url = request.url,
              let response = HTTPURLResponse(url: url, statusCode: 418, httpVersion: nil, headerFields: nil)
        else { client?.urlProtocol(self, didFailWithError: URLError(.badURL)); return }
        XCTAssertEqual(url.absoluteString, "http://example.invalid:65535/api/app/state")
        XCTAssertEqual(request.httpMethod, "GET")
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

final class XtouchPRTests: XCTestCase {
    func testGCMEnvelope() {
        let script = """
        local z=string.char(0)
        local k,iv=z:rep(16),z:rep(12)
        local c=crypto.encrypt('aes-gcm',k,'',iv)
        assert(c==utils.hex_decode('58e2fccefa7e3061367f1d57a4e7455a'))
        assert(crypto.decrypt('aes-gcm',k,c,iv)=='')
        assert(not pcall(crypto.decrypt,'aes-gcm',k,z:rep(16),iv))
        for _,bits in ipairs{128,192,256} do
          local key=crypto.keygen(bits)
          assert(#key==bits/8)
          local data='abc'..z
          local blob=crypto.encrypt('aes-gcm',key,data)
          assert(#blob==#data+28 and crypto.decrypt('aes-gcm',key,blob)==data)
        end
        """
        let done = expectation(description: "Lua GCM")
        AutomationHost.shared.run(script) { ok, message in
            XCTAssertTrue(ok, message)
            done.fulfill()
        }
        wait(for: [done], timeout: 15)
    }

    /// Tệp thường nạp ở luồng nền: trong lúc nạp đã giữ chỗ (script khác bị từ chối), Dừng tới lúc đó huỷ lần chạy.
    @MainActor func testStopWhileLoadingCancelsRun() throws {
        let host = AutomationHost.shared
        let mark = FileManager.default.temporaryDirectory.appendingPathComponent("ran-\(UUID().uuidString)")
        let file = Explorer.home.appendingPathComponent("stop-while-loading.lua")
        try "io.open('\(mark.path)','w'):close()".write(to: file, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: file); try? FileManager.default.removeItem(at: mark) }
        let stopped = expectation(description: "stopped"), ran = expectation(description: "ran")
        XCTAssertEqual(host.runFile(file) { ok, message in XCTAssertFalse(ok, message); stopped.fulfill() }, .deferred)
        XCTAssertTrue(host.running)
        XCTAssertNotNil(host.runFile(file).refusal)
        XCTAssertNotNil(host.run("return 1").refusal)
        host.requestStop()
        wait(for: [stopped], timeout: 10)
        XCTAssertFalse(host.running)
        XCTAssertFalse(FileManager.default.fileExists(atPath: mark.path))
        host.runFile(file) { ok, message in XCTAssertTrue(ok, message); ran.fulfill() }
        wait(for: [ran], timeout: 10)
        XCTAssertTrue(FileManager.default.fileExists(atPath: mark.path))
    }

    @MainActor func testHostAndPortBounds() async throws {
        let parsed = try XCTUnwrap(XXTouchClient.normalize(host: " http://example.invalid:1/path "))
        XCTAssertEqual(parsed.host, "example.invalid")
        XCTAssertEqual(parsed.port, 1)
        XCTAssertNil(XXTouchClient.normalize(host: "https://example.invalid"))
        XCTAssertNil(XXTouchClient.normalize(host: "ftp://example.invalid"))
        XCTAssertEqual(XXTouchClient.normalize(host: "HTTP://example.invalid")?.host, "example.invalid")
        XCTAssertEqual(XXTouchClient.normalize(host: "[::1]")?.host, "[::1]")
        XCTAssertEqual(XXTouchClient.normalize(host: "[::1]:65535")?.port, 65535)
        for port in ["0", "65536", "", "abc", "+80", "9999999999999999999999", "80:90"] {
            XCTAssertNil(XXTouchClient.normalize(host: "host:\(port)"))
        }
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StateProtocol.self]
        let session = URLSession(configuration: config)
        defer { session.invalidateAndCancel() }
        let client = XXTouchClient(session: session)
        client.host = " example.invalid "
        client.port = 65535
        await client.refreshState()
        XCTAssertFalse(client.connected)
        XCTAssertEqual(client.lastError, XXTError.http(418).errorDescription)
    }

    func testAppResources() throws {
        let path = try XCTUnwrap(Bundle.main.path(forResource: "en", ofType: "lproj"))
        let english = try XCTUnwrap(Bundle(path: path))
        XCTAssertEqual(tr("Tệp", bundle: english), "Files")
        XCTAssertEqual(tr("__missing__", bundle: english), "__missing__")
        XCTAssertEqual(AppDetails.version(), "0.3")
    }
}

#if os(iOS) && !targetEnvironment(simulator)
import UIKit

final class OCRPerformanceTests: XCTestCase {
    func testEnglishHost() throws {
        guard ProcessInfo.processInfo.environment["MOC_BENCH"] == "1" else {
            throw XCTSkip("Set MOC_BENCH=1 for device benchmarks")
        }
        let w = 1080, h = 1920
        var pixels = [UInt8](repeating: 255, count: w * h * 4)
        try pixels.withUnsafeMutableBytes { (buffer: UnsafeMutableRawBufferPointer) in
            let context = try XCTUnwrap(CGContext(data: buffer.baseAddress, width: w, height: h,
                bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            context.translateBy(x: 0, y: CGFloat(h))
            context.scaleBy(x: 1, y: -1)
            UIGraphicsPushContext(context)
            defer { UIGraphicsPopContext() }
            ("Morning light" as NSString).draw(at: CGPoint(x: 80, y: 200),
                withAttributes: [.font: UIFont.systemFont(ofSize: 80), .foregroundColor: UIColor.black])
        }
        var output = [CChar](repeating: 0, count: 16384)
        func recognize() -> Int32 {
            moc_host_ocr(pixels, Int32(w), Int32(h), &output, output.count)
        }
        XCTAssertEqual(recognize(), 0)
        XCTAssertTrue(String(cString: output).contains("Morning light"))
        XCTAssertEqual(moc_host_ocr_detail(pixels, Int32(w), Int32(h), 1, &output, 16384, nil), 0)
        let data = Data(String(cString: output).utf8)
        let rows = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [[String: Any]])
        let row = try XCTUnwrap(rows.first { ($0["text"] as? String)?.contains("Morning light") == true })
        XCTAssertNotNil(row["language"] as? String)
        XCTAssertNotNil(row["normalized"] as? [String: Double])
        XCTAssertGreaterThan(try XCTUnwrap(row["w"] as? Int), 0)
        XCTAssertTrue((0...1).contains(try XCTUnwrap(row["confidence"] as? Double)))
        measure(metrics: [XCTClockMetric(), XCTCPUMetric(), XCTMemoryMetric()]) {
            autoreleasepool { XCTAssertEqual(recognize(), 0) }
        }
    }
}
#endif

/// With the CryptoKit of the system; every rule is in tests/licenselease, which runs on Linux.
final class LicenseLeaseTests: XCTestCase {
    private let root = Curve25519.Signing.PrivateKey(), signer = Curve25519.Signing.PrivateKey()
    private func token(_ purpose: String, _ fields: [String: Any], _ by: Curve25519.Signing.PrivateKey) throws -> String {
        let text = LicenseText.toURL(try JSONSerialization.data(withJSONObject: fields))
        return text + "." + LicenseText.toURL(try by.signature(for: Data((purpose + "\n" + text).utf8)))
    }
    private func answer(_ kid: String, _ by: Curve25519.Signing.PrivateKey, iat: Int, until: Int) throws -> String {
        try token("XTPR2-ANS", ["v": 2, "aud": LicenseTrust.audience, "act": "check", "kid": kid, "ok": true, "reason": "ok", "key": LicenseText.hex("K"), "dev": LicenseText.hex("D"), "dk": LicenseText.hex("P"),
                                "nonce": "n", "iat": iat, "until": until], by)
    }
    private func base64(_ k: Curve25519.Signing.PrivateKey) -> String { k.publicKey.rawRepresentation.base64EncodedString() }

    func testSignedAnswer() throws {
        let trust = LicenseTrust(root: base64(root), pinned: ["one": base64(signer)]), now = LicenseTime.now, iat = Int(now.wall), who = (key: "K", device: "D", deviceKey: "P")
        func state(_ s: SealedAnswer, _ who: (key: String, device: String, deviceKey: String)) -> LicenseState { LicenseRules.state(LicenseRecord(lease: s, mark: .server(iat, now)), who: who, trust: trust, time: now) }
        let good = try answer("one", signer, iat: iat, until: iat + 3600)
        XCTAssertNotNil(state(.init(answer: good), who).until)
        XCTAssertEqual(state(.init(answer: good), (key: "K", device: "other", deviceKey: "P")), .none)
        XCTAssertEqual(state(.init(answer: String(good.split(separator: ".")[0])), who), .none)
        XCTAssertEqual(state(.init(answer: try answer("one", root, iat: iat, until: iat + 3600)), who), .none)
        let next = Curve25519.Signing.PrivateKey(), other = try answer("two", next, iat: iat, until: iat + 3600)
        let fields: [String: Any] = ["v": 1, "kid": "two", "pub": base64(next), "serial": 1, "nbf": iat - 60, "exp": iat + 60]
        XCTAssertEqual(state(.init(answer: other), who), .none)
        XCTAssertNotNil(state(.init(answer: other, cert: try token("XTPR2-KEY", fields, root)), who).until)
        XCTAssertEqual(state(.init(answer: other, cert: try token("XTPR2-KEY", fields, next)), who), .none)
    }
    func testClock() {
        let now = LicenseTime.now
        XCTAssertFalse(now.boot.isEmpty)
        XCTAssertGreaterThanOrEqual(LicenseTime.now.mono, now.mono)
        XCTAssertNil(LicenseMark(time: now.wall + 86400, mono: 0, boot: "earlier start").now(now))
    }
    func testDeviceKey() throws {
        let k = PlainSigner(key: P256.Signing.PrivateKey()), d = Data("x".utf8)
        XCTAssertEqual(Data(base64Encoded: k.publicText)?.count, 65)
        XCTAssertEqual(try k.sign(d).count, 64)
    }
}
