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
    @MainActor func testHostAndPortBounds() async throws {
        let parsed = try XCTUnwrap(XXTouchClient.normalize(host: " http://example.invalid:1/path "))
        XCTAssertEqual(parsed.host, "example.invalid")
        XCTAssertEqual(parsed.port, 1)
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
