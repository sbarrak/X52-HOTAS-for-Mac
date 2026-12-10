// Checking an Ed25519 signature: the Windows app's updater checks the installer it downloaded with the project's
// public key, as the Mac app does with CryptoKit (src/app/signature.swift). Verify only; nothing here signs.
// The SHA-512 comes from the caller (Qt's on Windows), so this file holds only the curve arithmetic.
#pragma once
#include <cstdint>
#include <string>

namespace x52 {

// The bytes whose SHA-512 the check needs: the signature's first half (R), the public key, then the message.
std::string ed25519HashInput(const uint8_t sig[64], const uint8_t publicKey[32], const std::string& message);

// True when `sig` is a valid signature by `publicKey` of the message whose ed25519HashInput hashed to `digest`.
// A signature whose second half is not below the group order is refused (as CryptoKit does).
bool ed25519Verify(const uint8_t sig[64], const uint8_t publicKey[32], const uint8_t digest[64]);

// Base64 (standard alphabet, padding optional, spaces and line ends ignored) to bytes; false on anything else.
bool base64Decode(const std::string& text, std::string* out);

}  // namespace x52
