import CryptoKit
import Foundation
import Security

nonisolated enum IDTokenError: Error { case malformed, unknownKey, badSignature, badClaims }

/// Verifies OpenAI's ID token (RS256) and reads the account from it.
nonisolated struct IDToken {
    let subject: String
    let email: String?

    static let issuer = "https://auth.openai.com"

    init(_ token: String, keySet: Data, audience: String, nonce: String?, now: Date = .now) throws {
        let parts = token.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 3,
              let header = Data(base64URL: parts[0]).flatMap(Self.object),
              let claims = Data(base64URL: parts[1]).flatMap(Self.object),
              let signature = Data(base64URL: parts[2])
        else { throw IDTokenError.malformed }

        guard header["alg"] as? String == "RS256", let keyID = header["kid"] as? String,
              let keys = Self.object(keySet)?["keys"] as? [[String: Any]],
              let jwk = keys.first(where: { $0["kid"] as? String == keyID && $0["kty"] as? String == "RSA" }),
              let modulus = (jwk["n"] as? String).flatMap(Data.init(base64URL:)),
              let exponent = (jwk["e"] as? String).flatMap(Data.init(base64URL:)),
              let key = Self.rsaKey(modulus: modulus, exponent: exponent)
        else { throw IDTokenError.unknownKey }

        guard SecKeyVerifySignature(key, .rsaSignatureMessagePKCS1v15SHA256,
                                    Data("\(parts[0]).\(parts[1])".utf8) as CFData, signature as CFData, nil)
        else { throw IDTokenError.badSignature }

        let audiences = (claims["aud"] as? [String]) ?? (claims["aud"] as? String).map { [$0] } ?? []
        guard claims["iss"] as? String == Self.issuer, audiences.contains(audience),
              let expires = claims["exp"] as? Double, expires > now.timeIntervalSince1970 - 60,
              nonce == nil || claims["nonce"] as? String == nonce,
              let subject = claims["sub"] as? String, !subject.isEmpty
        else { throw IDTokenError.badClaims }
        self.subject = subject
        self.email = claims["email"] as? String
    }

    private static func object(_ data: Data) -> [String: Any]? {
        (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    }

    /// SecKey wants PKCS#1: SEQUENCE { INTEGER modulus, INTEGER exponent }.
    private static func rsaKey(modulus: Data, exponent: Data) -> SecKey? {
        func der(_ tag: UInt8, _ body: Data) -> Data {
            var length = Data()
            if body.count < 128 {
                length.append(UInt8(body.count))
            } else {
                var bytes = Data()
                var count = body.count
                while count > 0 { bytes.insert(UInt8(count & 0xFF), at: 0); count >>= 8 }
                length.append(0x80 | UInt8(bytes.count))
                length.append(bytes)
            }
            return Data([tag]) + length + body
        }
        func integer(_ value: Data) -> Data {
            let trimmed = Data(value.drop { $0 == 0 })
            return der(0x02, (trimmed.first ?? 0) & 0x80 != 0 ? Data([0]) + trimmed : trimmed)
        }
        let attributes = [kSecAttrKeyType: kSecAttrKeyTypeRSA, kSecAttrKeyClass: kSecAttrKeyClassPublic] as CFDictionary
        return SecKeyCreateWithData(der(0x30, integer(modulus) + integer(exponent)) as CFData, attributes, nil)
    }
}

nonisolated extension Data {
    init?(base64URL text: String) {
        var base64 = text.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        base64 += String(repeating: "=", count: (4 - base64.count % 4) % 4)
        self.init(base64Encoded: base64)
    }

    var base64URL: String {
        base64EncodedString().replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }
}

nonisolated enum OAuthRandom {
    static func token() -> String {
        SymmetricKey(size: .bits256).withUnsafeBytes { Data($0) }.base64URL
    }

    static func challenge(for verifier: String) -> String {
        Data(SHA256.hash(data: Data(verifier.utf8))).base64URL
    }
}
