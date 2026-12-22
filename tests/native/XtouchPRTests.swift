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

final class LicenseVerifierTests: XCTestCase {
    private func check(_ fields: [String: Any], device: String = "abc",
                       keys: LicenseVerifier.Keys = [:]) throws -> Double? {
        let data = try JSONSerialization.data(withJSONObject: fields)
        let reply = try JSONDecoder().decode(LicenseReply.self, from: data)
        return LicenseVerifier.expiry(reply, device: device, keys: keys, now: 100)
    }

    func testSignedLicense() throws {
        let signer = Curve25519.Signing.PrivateKey()
        let pem = "-----BEGIN PUBLIC KEY-----\nMCowBQYDK2VwAyEA" +
            signer.publicKey.rawRepresentation.base64EncodedString() + "\n-----END PUBLIC KEY-----"
        let keys = ["one": try XCTUnwrap(LicenseKeys.parse(pem))]
        let json = #"{"deviceHash":"ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad","expiresAt":null,"issuedAt":"2026-01-01T00:00:00Z","licenseId":"a/\"b","valid":true}"#
        let signature = try signer.signature(for: Data(json.utf8))
        var fields: [String: Any] = [
            "valid": true, "expires": 4_859_740_800, "perpetual": true, "expiresAt": NSNull(),
            "issuedAt": "2026-01-01T00:00:00Z", "licenseId": "a/\"b",
            "kid": "one", "signature": signature.base64EncodedString()
        ]
        XCTAssertEqual(try check(fields, keys: keys), 4_859_740_800)
        XCTAssertEqual(try check(fields), 4_859_740_800)
        XCTAssertNil(try check(fields, device: "other", keys: keys))
        fields["expires"] = 4_859_740_801
        XCTAssertNil(try check(fields, keys: keys))
        fields["expires"] = 4_859_740_800
        fields["expiresAt"] = "2027-01-01T00:00:00Z"
        XCTAssertNil(try check(fields, keys: keys))
        fields["expiresAt"] = NSNull()
        fields["signature"] = Data(repeating: 0, count: 64).base64EncodedString()
        XCTAssertNil(try check(fields, keys: keys))

        let timestamp = "2027-01-01T00:00:00.999Z"
        let finite = json.replacingOccurrences(of: "null", with: "\"" + timestamp + "\"")
        fields["signature"] = try signer.signature(for: Data(finite.utf8)).base64EncodedString()
        fields["expiresAt"] = timestamp
        fields["perpetual"] = false
        fields["expires"] = 1_798_761_600
        XCTAssertEqual(try check(fields, keys: keys), 1_798_761_600)
        fields["expires"] = 1_798_761_601
        XCTAssertNil(try check(fields, keys: keys))
    }

    func testLegacyGate() throws {
        XCTAssertEqual(try check(["valid": true, "expires": 101]), 101)
        XCTAssertNil(try check(["valid": false, "expires": 101]))
        XCTAssertNil(try check(["valid": true, "expires": 100]))
        XCTAssertNil(try check(["valid": true, "perpetual": true]))
    }

    func testDenials() throws {
        for (reason, message) in [
            "invalid": "Mã giấy phép không hợp lệ.", "expired": "Giấy phép đã hết hạn.",
            "revoked": "Giấy phép đã bị thu hồi.", "locked": "Giấy phép đã bị khóa.",
            "device_limit": "Đã đạt giới hạn thiết bị."
        ] {
            XCTAssertEqual(LicenseVerifier.message(for: reason), message)
            XCTAssertNil(try check(["valid": true, "expires": 101, "reason": reason]))
        }
    }

    func testServerUnavailable() {
        let now = Date(timeIntervalSince1970: 100)
        for delta in [-1.0, 0, 1] {
            XCTAssertEqual(LicensePolicy.preserveView(after: LicenseServiceError.unavailable,
                activating: false, active: true, expiry: now.addingTimeInterval(delta), now: now), delta > 0)
        }
    }
}
