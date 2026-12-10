// Signs a release so the app can tell it really comes from this project.
//   x52sign keygen <public key file>   makes the pair once; the private key goes into the login Keychain
//   x52sign sign <file>                writes <file>.sig
//   x52sign backup                     shows the private key, for the owner's password manager
//   x52sign restore <public key file>  puts a saved private key into this Mac's Keychain (typed unseen)
//   x52sign verify <public key file> <file>   checks <file>.sig, as the app does before it installs an update.
//                                      Needs no private key: anyone can check a download with the published key.
// The private key is never written into the project. X52_SIGN_KEY_FILE=<file> uses a throwaway key kept in a file
// instead of the Keychain (for tests): keygen writes it there, sign reads it.
import CryptoKit
import Foundation
import Security

let service = "serbar.x52pro.update-signing"
let keyFile = ProcessInfo.processInfo.environment["X52_SIGN_KEY_FILE"]

func fail(_ why: String) -> Never {
    FileHandle.standardError.write(Data("x52sign: \(why)\n".utf8))
    exit(1)
}
let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
                            kSecAttrAccount as String: "private-key"]

/// What a Keychain answer means, in words.
func keychainProblem(_ status: OSStatus) -> String {
    if status == errSecUserCanceled || status == errSecAuthFailed {
        return "Keychain access was not allowed, so nothing was done. Run it again and choose Allow when macOS asks."
    }
    let words = SecCopyErrorMessageString(status, nil) as String? ?? "unknown problem"
    return "the Keychain refused: \(words) (\(status))"
}
/// Whether there is a key already. Only its label is looked at, never the key, so macOS asks for nothing.
func keyExists() -> Bool {
    if keyFile != nil { return storedKey() != nil }
    var q = query
    q[kSecReturnAttributes as String] = true
    var out: CFTypeRef?
    let status = SecItemCopyMatching(q as CFDictionary, &out)
    if status == errSecItemNotFound { return false }
    guard status == errSecSuccess else { fail(keychainProblem(status)) }
    return true
}
func storedKey() -> Data? {
    if let f = keyFile {
        return (try? String(contentsOfFile: f, encoding: .utf8))
            .flatMap { Data(base64Encoded: $0.trimmingCharacters(in: .whitespacesAndNewlines)) }
    }
    var q = query
    q[kSecReturnData as String] = true
    var out: CFTypeRef?
    let status = SecItemCopyMatching(q as CFDictionary, &out)
    if status == errSecItemNotFound { return nil }
    guard status == errSecSuccess else { fail(keychainProblem(status)) }
    return out as? Data
}
func privateKey() -> Curve25519.Signing.PrivateKey {
    guard let raw = storedKey(), let key = try? Curve25519.Signing.PrivateKey(rawRepresentation: raw) else {
        fail("no signing key. Make one with: make signing-key")
    }
    return key
}

func store(_ key: Curve25519.Signing.PrivateKey) {
    if let f = keyFile {
        guard FileManager.default.createFile(atPath: f, contents: Data(key.rawRepresentation.base64EncodedString().utf8),
                                             attributes: [.posixPermissions: 0o600]) else { fail("could not write \(f)") }
        return
    }
    var add = query
    add[kSecValueData as String] = key.rawRepresentation
    add[kSecAttrLabel as String] = "X52 Pro update signing key"
    let status = SecItemAdd(add as CFDictionary, nil)
    guard status == errSecSuccess else { fail(keychainProblem(status)) }
}
/// One line from the person, not shown as it is typed or pasted.
func askUnseen(_ prompt: String) -> String {
    if isatty(STDIN_FILENO) == 0 { return readLine() ?? "" }
    return getpass(prompt).map { String(cString: $0) } ?? ""
}

let args = Array(CommandLine.arguments.dropFirst())
switch (args.first, args.count) {
case ("keygen", 2):
    if keyExists() { fail("a signing key already exists; it is not replaced") }
    if FileManager.default.fileExists(atPath: args[1]) { fail("\(args[1]) already exists; it is not replaced") }
    let key = Curve25519.Signing.PrivateKey()
    store(key)
    let pub = key.publicKey.rawRepresentation.base64EncodedString() + "\n"
    do { try pub.write(toFile: args[1], atomically: true, encoding: .utf8) } catch { fail("\(error)") }
    print("Signing key made. The public key is in \(args[1]) (commit it). Now back the private key up: make signing-key-backup")
case ("sign", 2):
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: args[1])) else { fail("cannot read \(args[1])") }
    do {
        try (privateKey().signature(for: data).base64EncodedString() + "\n")
            .write(toFile: args[1] + ".sig", atomically: true, encoding: .utf8)
    } catch { fail("\(error)") }
    print("Signed \(args[1])")
case ("restore", 2):
    if keyExists() { fail("this Mac already has the signing key, so there is nothing to restore. It is not replaced.") }
    guard let pub = try? String(contentsOfFile: args[1], encoding: .utf8) else { fail("cannot read \(args[1])") }
    let typed = askUnseen("Paste the saved private key and press Return (it is not shown): ")
        .trimmingCharacters(in: .whitespacesAndNewlines)
    guard let raw = Data(base64Encoded: typed), let key = try? Curve25519.Signing.PrivateKey(rawRepresentation: raw) else {
        fail("that is not a signing key")
    }
    guard key.publicKey.rawRepresentation.base64EncodedString() == pub.trimmingCharacters(in: .whitespacesAndNewlines) else {
        fail("that key does not match \(args[1]), so updates signed with it would be refused")
    }
    store(key)
    print("The signing key is back. make release can sign again.")
case ("verify", 3):
    guard let pub = try? String(contentsOfFile: args[1], encoding: .utf8),
          let raw = Data(base64Encoded: pub.trimmingCharacters(in: .whitespacesAndNewlines)),
          let key = try? Curve25519.Signing.PublicKey(rawRepresentation: raw) else { fail("\(args[1]) is not a public key") }
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: args[2])) else { fail("cannot read \(args[2])") }
    guard let sigText = try? String(contentsOfFile: args[2] + ".sig", encoding: .utf8),
          let sig = Data(base64Encoded: sigText.trimmingCharacters(in: .whitespacesAndNewlines)) else {
        fail("cannot read the signature \(args[2]).sig")
    }
    guard key.isValidSignature(sig, for: data) else { fail("BAD signature: \(args[2]) was not signed with this key, or was changed") }
    print("Good signature: \(args[2]) was signed with this key")
case ("backup", 1):
    print("The private signing key. Save it in your password manager, then clear this window. Never share it.")
    print(privateKey().rawRepresentation.base64EncodedString())
default:
    fail("usage: x52sign keygen <public key file> | sign <file> | verify <public key file> <file> | backup | restore <public key file>")
}
