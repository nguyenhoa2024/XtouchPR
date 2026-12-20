import CoreFoundation
import XCTest
import CryptoKit
@testable import XtouchPR

final class CryptoHostTests: XCTestCase {
    func testCFVersion() {
        XCTAssertEqual(moc_host_cfversion(), kCFCoreFoundationVersionNumber)
        XCTAssertGreaterThan(moc_host_cfversion(), 0)
    }
    func testCBC() {
        let iv = [UInt8](repeating: 0, count: 16)
        for k in [16,24,32] {
            let key = [UInt8](repeating: 0, count: k)
            for n in [0,15,16,17] {
                let message = [UInt8](repeating: 42, count: n)
                let size = (n / 16 + 2) * 16
                var envelope = [UInt8](repeating: 0, count: size)
                var plain = [UInt8](repeating: 0, count: size)
                var written = 0
                XCTAssertNotEqual(moc_host_cbc(1,key,k,message,n,iv,15,&envelope,size,&written),0)
                XCTAssertNotEqual(moc_host_cbc(1,key,k,message,n,iv,16,&envelope,size-1,&written),0)
                XCTAssertEqual(written,0)
                XCTAssertEqual(moc_host_cbc(1,key,k,message,n,iv,16,&envelope,size,&written),0)
                XCTAssertEqual(written,size)
                XCTAssertEqual(Array(envelope.prefix(16)),iv)
                if k == 16 && n == 0 {
                    XCTAssertEqual(Array(envelope.suffix(16)),[0x01,0x43,0xdb,0x63,0xee,0x66,0xb0,0xcd,
                                                             0xff,0x9f,0x69,0x91,0x76,0x80,0x15,0x1e])
                }
                XCTAssertEqual(moc_host_cbc(2,key,k,envelope,size,nil,0,&plain,size,&written),0)
                XCTAssertEqual(written,n)
                XCTAssertEqual(Array(plain.prefix(written)),message)
                envelope[size-17] ^= 1
                XCTAssertNotEqual(moc_host_cbc(2,key,k,envelope,size,nil,0,&plain,size,&written),0)
                XCTAssertEqual(written,0)
            }
        }
    }

    func testP256() {
        let pair = P256.Signing.PrivateKey()
        let secret = Array(pair.rawRepresentation)
        let pub = Array(pair.publicKey.x963Representation)
        var message: [UInt8] = [1,0,3]
        var signature = [UInt8](repeating: 0, count: 64)
        var verified: UInt8 = 0
        XCTAssertNotEqual(moc_host_p256(1,secret,32,message,3,nil,0,&signature,63),0)
        XCTAssertEqual(moc_host_p256(1,secret,32,message,3,nil,0,&signature,64),0)
        XCTAssertNotEqual(moc_host_p256(2,pub,65,message,3,signature,63,&verified,1),0)
        XCTAssertEqual(moc_host_p256(2,pub,65,message,3,signature,64,&verified,1),0)
        XCTAssertEqual(verified,1)
        message[0] = 2
        XCTAssertEqual(moc_host_p256(2,pub,65,message,3,signature,64,&verified,1),0)
        XCTAssertEqual(verified,0)
    }
}
