// Ed25519 verification after TweetNaCl (public domain): field elements in 16 limbs of 16 bits, points in extended
// coordinates. The curve's constants are worked out from their definitions on first use rather than written in.
#include "ed25519.h"

#include <cstring>

namespace x52 {
namespace {

typedef int64_t gf[16];

void set(gf r, const gf a) { for (int i = 0; i < 16; ++i) r[i] = a[i]; }

void carry(gf o) {
    for (int i = 0; i < 16; ++i) {
        o[i] += (int64_t)1 << 16;
        const int64_t c = o[i] >> 16;
        o[(i + 1) * (i < 15)] += c - 1 + 37 * (c - 1) * (i == 15);
        o[i] -= c * 65536;
    }
}

void select(gf p, gf q, int b) {   // swaps p and q when b is 1
    const int64_t c = ~(int64_t)(b - 1);
    for (int i = 0; i < 16; ++i) {
        const int64_t t = c & (p[i] ^ q[i]);
        p[i] ^= t;
        q[i] ^= t;
    }
}

void pack(uint8_t o[32], const gf n) {
    gf m, t;
    set(t, n);
    carry(t);
    carry(t);
    carry(t);
    for (int j = 0; j < 2; ++j) {
        m[0] = t[0] - 0xffed;
        for (int i = 1; i < 15; ++i) {
            m[i] = t[i] - 0xffff - ((m[i - 1] >> 16) & 1);
            m[i - 1] &= 0xffff;
        }
        m[15] = t[15] - 0x7fff - ((m[14] >> 16) & 1);
        const int b = (int)((m[15] >> 16) & 1);
        m[14] &= 0xffff;
        select(t, m, 1 - b);
    }
    for (int i = 0; i < 16; ++i) {
        o[2 * i] = (uint8_t)(t[i] & 0xff);
        o[2 * i + 1] = (uint8_t)(t[i] >> 8);
    }
}

bool differ(const gf a, const gf b) {
    uint8_t c[32], d[32];
    pack(c, a);
    pack(d, b);
    return std::memcmp(c, d, 32) != 0;
}

int parity(const gf a) {
    uint8_t d[32];
    pack(d, a);
    return d[0] & 1;
}

void unpack(gf o, const uint8_t n[32]) {
    for (int i = 0; i < 16; ++i) o[i] = n[2 * i] + ((int64_t)n[2 * i + 1] << 8);
    o[15] &= 0x7fff;
}

void add(gf o, const gf a, const gf b) { for (int i = 0; i < 16; ++i) o[i] = a[i] + b[i]; }
void sub(gf o, const gf a, const gf b) { for (int i = 0; i < 16; ++i) o[i] = a[i] - b[i]; }

void mul(gf o, const gf a, const gf b) {
    int64_t t[31] = {0};
    for (int i = 0; i < 16; ++i)
        for (int j = 0; j < 16; ++j) t[i + j] += a[i] * b[j];
    for (int i = 0; i < 15; ++i) t[i] += 38 * t[i + 16];
    for (int i = 0; i < 16; ++i) o[i] = t[i];
    carry(o);
    carry(o);
}

void square(gf o, const gf a) { mul(o, a, a); }

// a to the power e, e as 32 little-endian bytes (square and multiply from the top bit).
void power(gf o, const gf a, const uint8_t e[32]) {
    gf c = {1};
    for (int i = 255; i >= 0; --i) {
        square(c, c);
        if ((e[i / 8] >> (i & 7)) & 1) mul(c, c, a);
    }
    set(o, c);
}

const gf zero = {0};
const gf one = {1};

struct Curve {
    gf d, d2, sqrtm1;
    gf base[4];
    bool ok = false;
};

void inverse(gf o, const gf a) {   // a^(p-2)
    uint8_t e[32];
    std::memset(e, 0xff, 32);
    e[0] = 0xeb;   // p - 2 = 2^255 - 21
    e[31] = 0x7f;
    power(o, a, e);
}

void pow2523(gf o, const gf a) {   // a^((p-5)/8) = a^(2^252 - 3)
    uint8_t e[32];
    std::memset(e, 0xff, 32);
    e[0] = 0xfd;
    e[31] = 0x0f;
    power(o, a, e);
}

const Curve& curve();

// The point whose encoding is p, negated (as TweetNaCl's unpackneg); false when p is not on the curve.
bool unpackNeg(gf r[4], const uint8_t p[32]) {
    const Curve& k = curve();
    gf t, chk, num, den, den2, den4, den6;
    set(r[2], one);
    unpack(r[1], p);
    square(num, r[1]);
    mul(den, num, k.d);
    sub(num, num, r[2]);
    add(den, r[2], den);
    square(den2, den);
    square(den4, den2);
    mul(den6, den4, den2);
    mul(t, den6, num);
    mul(t, t, den);
    pow2523(t, t);
    mul(t, t, num);
    mul(t, t, den);
    mul(t, t, den);
    mul(r[0], t, den);
    square(chk, r[0]);
    mul(chk, chk, den);
    if (differ(chk, num)) mul(r[0], r[0], k.sqrtm1);
    square(chk, r[0]);
    mul(chk, chk, den);
    if (differ(chk, num)) return false;
    if (parity(r[0]) == (p[31] >> 7)) sub(r[0], zero, r[0]);
    mul(r[3], r[0], r[1]);
    return true;
}

const Curve& curve() {
    static Curve k;
    static bool made = false;
    if (made) return k;
    made = true;
    // d = -121665 / 121666; sqrt(-1) = 2^((p-1)/4).
    const gf a = {0xdb41, 1}, b = {0xdb42, 1};
    gf inv, na;
    inverse(inv, b);
    sub(na, zero, a);
    mul(k.d, na, inv);
    add(k.d2, k.d, k.d);
    uint8_t e[32];
    std::memset(e, 0xff, 32);
    e[0] = 0xfb;   // 2^253 - 5
    e[31] = 0x1f;
    const gf two = {2};
    power(k.sqrtm1, two, e);
    // The base point: y = 4/5, x even, encoded 58 66 66 ... 66.
    uint8_t enc[32];
    std::memset(enc, 0x66, 32);
    enc[0] = 0x58;
    k.ok = unpackNeg(k.base, enc);
    sub(k.base[0], zero, k.base[0]);
    sub(k.base[3], zero, k.base[3]);
    return k;
}

void addPoint(gf p[4], gf q[4]) {
    const Curve& k = curve();
    gf a, b, c, d, t, e, f, g, h;
    sub(a, p[1], p[0]);
    sub(t, q[1], q[0]);
    mul(a, a, t);
    add(b, p[0], p[1]);
    add(t, q[0], q[1]);
    mul(b, b, t);
    mul(c, p[3], q[3]);
    mul(c, c, k.d2);
    mul(d, p[2], q[2]);
    add(d, d, d);
    sub(e, b, a);
    sub(f, d, c);
    add(g, d, c);
    add(h, b, a);
    mul(p[0], e, f);
    mul(p[1], h, g);
    mul(p[2], g, f);
    mul(p[3], e, h);
}

void swapPoints(gf p[4], gf q[4], int b) { for (int i = 0; i < 4; ++i) select(p[i], q[i], b); }

void packPoint(uint8_t r[32], gf p[4]) {
    gf tx, ty, zi;
    inverse(zi, p[2]);
    mul(tx, p[0], zi);
    mul(ty, p[1], zi);
    pack(r, ty);
    r[31] ^= (uint8_t)(parity(tx) << 7);
}

void scalarMult(gf p[4], gf q[4], const uint8_t s[32]) {
    set(p[0], zero);
    set(p[1], one);
    set(p[2], one);
    set(p[3], zero);
    for (int i = 255; i >= 0; --i) {
        const int b = (s[i / 8] >> (i & 7)) & 1;
        swapPoints(p, q, b);
        addPoint(q, p);
        addPoint(p, p);
        swapPoints(p, q, b);
    }
}

// The group order L, little endian.
const uint8_t L[32] = {0xed, 0xd3, 0xf5, 0x5c, 0x1a, 0x63, 0x12, 0x58, 0xd6, 0x9c, 0xf7, 0xa2, 0xde, 0xf9, 0xde, 0x14,
                       0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0x10};

void modL(uint8_t r[32], int64_t x[64]) {
    int64_t c;
    for (int i = 63; i >= 32; --i) {
        c = 0;
        int j;
        for (j = i - 32; j < i - 12; ++j) {
            x[j] += c - 16 * x[i] * L[j - (i - 32)];
            c = (x[j] + 128) >> 8;
            x[j] -= c * 256;
        }
        x[j] += c;
        x[i] = 0;
    }
    c = 0;
    for (int j = 0; j < 32; ++j) {
        x[j] += c - (x[31] >> 4) * L[j];
        c = x[j] >> 8;
        x[j] &= 255;
    }
    for (int j = 0; j < 32; ++j) x[j] -= c * L[j];
    for (int i = 0; i < 32; ++i) {
        x[i + 1] += x[i] >> 8;
        r[i] = (uint8_t)(x[i] & 255);
    }
}

bool belowOrder(const uint8_t s[32]) {
    for (int i = 31; i >= 0; --i) {
        if (s[i] < L[i]) return true;
        if (s[i] > L[i]) return false;
    }
    return false;   // equal
}

}  // namespace

std::string ed25519HashInput(const uint8_t sig[64], const uint8_t publicKey[32], const std::string& message) {
    std::string out(reinterpret_cast<const char*>(sig), 32);
    out.append(reinterpret_cast<const char*>(publicKey), 32);
    out += message;
    return out;
}

bool ed25519Verify(const uint8_t sig[64], const uint8_t publicKey[32], const uint8_t digest[64]) {
    if (!curve().ok || !belowOrder(sig + 32)) return false;
    gf a[4];
    if (!unpackNeg(a, publicKey)) return false;   // a = -A
    int64_t x[64];
    for (int i = 0; i < 64; ++i) x[i] = digest[i];
    uint8_t h[32];
    modL(h, x);
    gf p[4], q[4], b[4];
    scalarMult(p, a, h);   // -hA
    for (int i = 0; i < 4; ++i) set(b[i], curve().base[i]);
    scalarMult(q, b, sig + 32);   // SB
    addPoint(p, q);   // SB - hA, which is R when the signature is good
    uint8_t r[32];
    packPoint(r, p);
    return std::memcmp(r, sig, 32) == 0;
}

bool base64Decode(const std::string& text, std::string* out) {
    out->clear();
    unsigned buffer = 0;
    int bits = 0, pad = 0;
    for (char ch : text) {
        int v;
        if (ch >= 'A' && ch <= 'Z') v = ch - 'A';
        else if (ch >= 'a' && ch <= 'z') v = ch - 'a' + 26;
        else if (ch >= '0' && ch <= '9') v = ch - '0' + 52;
        else if (ch == '+') v = 62;
        else if (ch == '/') v = 63;
        else if (ch == '=') { ++pad; continue; }
        else if (ch == ' ' || ch == '\n' || ch == '\r' || ch == '\t') continue;
        else return false;
        if (pad) return false;   // nothing after the padding
        buffer = (buffer << 6) | (unsigned)v;
        bits += 6;
        if (bits >= 8) {
            bits -= 8;
            out->push_back((char)((buffer >> bits) & 0xff));
        }
    }
    return pad <= 2;
}

}  // namespace x52
