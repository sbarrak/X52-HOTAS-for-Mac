// The update's signature check, with keys made here (never the real one).
import CryptoKit
import Foundation

@main struct SignatureTest {
    static func main() {
        var failed = 0
        func check(_ ok: Bool, _ what: String) {
            if !ok { failed += 1; print("    FAIL \(what)") }
        }
        let key = Curve25519.Signing.PrivateKey(), other = Curve25519.Signing.PrivateKey()
        let pub = key.publicKey.rawRepresentation.base64EncodedString()
        let data = Data("a disk image".utf8)
        let sig = try! key.signature(for: data).base64EncodedString()
        check(updateSignatureValid(data, signature: sig, publicKey: pub), "a good signature is accepted")
        check(updateSignatureValid(data, signature: sig + "\n", publicKey: pub + "\n"), "line ends in the files do not matter")
        check(!updateSignatureValid(Data("a disk imagf".utf8), signature: sig, publicKey: pub), "changed data is refused")
        check(!updateSignatureValid(data, signature: sig, publicKey: other.publicKey.rawRepresentation.base64EncodedString()), "another key is refused")
        check(!updateSignatureValid(data, signature: try! other.signature(for: data).base64EncodedString(), publicKey: pub), "another signer is refused")
        check(!updateSignatureValid(data, signature: "", publicKey: pub), "no signature is refused")
        check(!updateSignatureValid(data, signature: "not base64!", publicKey: pub), "junk is refused")
        check(!updateSignatureValid(data, signature: sig, publicKey: ""), "no key refuses everything")
        print(failed == 0 ? "signature: all passed" : "signature: \(failed) failed")
        exit(failed == 0 ? 0 : 1)
    }
}
