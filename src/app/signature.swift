// An update is only installed when its disk image is signed with the project's own key (tools/x52sign.swift).
import CryptoKit
import Foundation

/// Whether `signature` (base64, Ed25519) signs `data` under `publicKey` (base64). Anything unreadable is refused.
func updateSignatureValid(_ data: Data, signature: String, publicKey: String) -> Bool {
    func bytes(_ text: String) -> Data? { Data(base64Encoded: text.trimmingCharacters(in: .whitespacesAndNewlines)) }
    guard let sig = bytes(signature), let raw = bytes(publicKey),
          let key = try? Curve25519.Signing.PublicKey(rawRepresentation: raw) else { return false }
    return key.isValidSignature(sig, for: data)
}
