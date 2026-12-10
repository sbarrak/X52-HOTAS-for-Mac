// The Windows updater's Ed25519 check (src/platform/ed25519.cpp) against signatures made by Apple's CryptoKit, the
// same library the signing tool uses, and RFC 8032's first test. With three arguments (public key file, file,
// signature file) it checks that file instead, for tests/test_x52sign.sh: exit 0 when the signature is good.
#include <CommonCrypto/CommonDigest.h>

#include <fstream>
#include <iterator>
#include <string>

#include "../src/platform/ed25519.h"
#include "check.h"

using namespace x52;

static std::string bytes(const std::string& hex) {
    std::string out;
    for (size_t i = 0; i + 1 < hex.size(); i += 2) out.push_back((char)std::stoi(hex.substr(i, 2), nullptr, 16));
    return out;
}

static bool verify(const std::string& pk, const std::string& msg, const std::string& sig) {
    if (pk.size() != 32 || sig.size() != 64) return false;
    const auto* s = reinterpret_cast<const uint8_t*>(sig.data());
    const auto* k = reinterpret_cast<const uint8_t*>(pk.data());
    const std::string input = ed25519HashInput(s, k, msg);
    uint8_t digest[64];
    CC_SHA512(input.data(), (CC_LONG)input.size(), digest);
    return ed25519Verify(s, k, digest);
}

static std::string message(int length) {   // as made in the vector script: "" / "abc" / "X52 Pro update " repeated
    if (length == 0) return "";
    if (length == 3) return "abc";
    std::string m;
    while ((int)m.size() < length) m += "X52 Pro update ";
    return m;
}

struct Vector { const char* pk; int length; const char* sig; };
static const Vector cryptoKit[] = {
    {"4f6703cc8e1dc5a7e46ec91ac184c21ecb4e3a2007321b230bc13cda55364a4f", 0, "3df1415cf23a94f1f1b0bf66764cbb6cc6eaab514647b3ddba44b89f5ba496023a86011f8f8b72c8c48bd60310080b52deef9bdb4afeb44543fcf2f8d798b207"},
    {"692573ba83a6bb47a4d54fe5b5c6e83e6eb336f7efef36001677a423ae807fbf", 3, "d6745735052e9c7ed9973b56a756955b5d8600933f3b123a8e6df27755d7f42895118930bbc9b8a7462c491ee43814e51d787654a41da9d66bc8254726e1a90b"},
    {"bc1a2598b086fb4f1237fcab7d551c61bb9cf526d3500de85f249bcc6655c86d", 4500, "822246137176daa28234327f3e3eb8bed08a8b202f371e843558f5ab4a2f267785c6fabe0f6c67735398d839e6d4d4a2798c00897221700666f2856d8b86d803"},
};

TEST(signatures_made_by_cryptokit_are_accepted) {
    for (const Vector& v : cryptoKit) CHECK(verify(bytes(v.pk), message(v.length), bytes(v.sig)));
}

TEST(rfc_8032_test_1_is_accepted) {
    CHECK(verify(bytes("d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a"), "",
                 bytes("e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b")));
}

TEST(any_change_is_refused) {
    const Vector& v = cryptoKit[2];
    const std::string pk = bytes(v.pk), msg = message(v.length), sig = bytes(v.sig);
    std::string m = msg;
    m[100] ^= 1;
    CHECK(!verify(pk, m, sig));                                  // the file
    CHECK(!verify(pk, msg + "x", sig));                          // a byte added
    for (int at : {0, 31, 32, 63}) {
        std::string s = sig;
        s[at] ^= 0x10;
        CHECK(!verify(pk, msg, s));                              // the signature, either half
    }
    CHECK(!verify(bytes(cryptoKit[0].pk), msg, sig));            // another key
    std::string k = pk;
    k[5] ^= 1;
    CHECK(!verify(k, msg, sig));
}

TEST(a_second_half_not_below_the_order_is_refused) {
    // S + L signs the same thing in the arithmetic, but is not a signature CryptoKit makes or takes.
    const Vector& v = cryptoKit[1];
    std::string sig = bytes(v.sig);
    const uint8_t L[32] = {0xed, 0xd3, 0xf5, 0x5c, 0x1a, 0x63, 0x12, 0x58, 0xd6, 0x9c, 0xf7, 0xa2, 0xde, 0xf9, 0xde, 0x14,
                           0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0x10};
    int carry = 0;
    for (int i = 0; i < 32; ++i) {
        const int s = (uint8_t)sig[32 + i] + L[i] + carry;
        sig[32 + i] = (char)(s & 0xff);
        carry = s >> 8;
    }
    CHECK(carry == 0);
    CHECK(!verify(bytes(v.pk), message(v.length), sig));
}

TEST(base64_is_read_as_the_key_file_holds_it) {
    std::string out;
    CHECK(base64Decode("NN10VdJU+80obrSE1Dei+sxucrG2V28OtRXX5Fynpvw=\n", &out));
    CHECK_EQ(out.size(), (size_t)32);
    CHECK(base64Decode("YWJj", &out) && out == "abc");
    CHECK(base64Decode("YQ==", &out) && out == "a");
    CHECK(!base64Decode("YQ==YQ", &out));   // nothing after the padding
    CHECK(!base64Decode("Y*Q", &out));
}

static std::string readFile(const char* path) {
    std::ifstream f(path, std::ios::binary);
    return std::string(std::istreambuf_iterator<char>(f), std::istreambuf_iterator<char>());
}

int main(int argc, char** argv) {
    if (argc == 4) {
        std::string pk, sig;
        if (!base64Decode(readFile(argv[1]), &pk) || !base64Decode(readFile(argv[3]), &sig)) return 2;
        return verify(pk, readFile(argv[2]), sig) ? 0 : 1;
    }
    return runAllTests();
}
