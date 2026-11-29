import CryptoKit
import Foundation

enum SecurityUtil {
    static func createSalt() -> String {
        let bytes = (0..<16).map { _ in UInt8.random(in: 0...255) }
        return Data(bytes).base64EncodedString()
    }

    static func hashPassword(_ password: String, salt: String) -> String {
        let input = Data((password + "|" + salt).utf8)
        let digest = SHA256.hash(data: input)
        return Data(digest).base64EncodedString()
    }

    static func verifyPassword(_ password: String, salt: String, hash: String) -> Bool {
        hashPassword(password, salt: salt) == hash
    }
}
