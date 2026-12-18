#include "update.h"
#include "clocktime.h"

#include <cstdio>
#include <cctype>

namespace x52 {

bool parseVersion(const std::string& text, int out[3]) {
    out[0] = out[1] = out[2] = 0;
    size_t i = 0;
    if (i < text.size() && (text[i] == 'v' || text[i] == 'V')) ++i;
    int part = 0;
    bool any = false;
    while (part < 3) {
        if (i >= text.size() || !isdigit((unsigned char)text[i])) break;
        long n = 0;
        while (i < text.size() && isdigit((unsigned char)text[i])) {
            n = n * 10 + (text[i] - '0');
            if (n > 1000000) n = 1000000;
            ++i;
        }
        out[part++] = (int)n;
        any = true;
        if (i < text.size() && text[i] == '.') ++i;
        else break;
    }
    return any;
}

bool isNewerVersion(const std::string& current, const std::string& latest) {
    int a[3], b[3];
    if (!parseVersion(current, a) || !parseVersion(latest, b)) return false;
    // Every number counts: any newer release, small or big, is an update.
    for (int i = 0; i < 3; ++i)
        if (a[i] != b[i]) return b[i] > a[i];
    return false;
}

bool acceptableUpdate(const std::string& current, const std::string& tag, const std::string& myId,
                      const std::string& bundleId, const std::string& bundleVersion) {
    int a[3], b[3];
    if (myId.empty() || bundleId != myId || !parseVersion(tag, a) || !parseVersion(bundleVersion, b)) return false;
    for (int i = 0; i < 3; ++i)
        if (a[i] != b[i]) return false;
    return isNewerVersion(current, bundleVersion);
}

bool onNewDay(std::time_t last, std::time_t now) {
    if (last == 0) return true;
    std::tm a{}, b{};
    if (!localTime(last, a) || !localTime(now, b)) return true;
    return a.tm_year != b.tm_year || a.tm_yday != b.tm_yday;
}

std::string releaseSummary(const std::string& notes, size_t maxChars) {
    std::string line;
    size_t i = 0;
    while (i <= notes.size()) {   // the first line with words in it
        size_t e = notes.find('\n', i);
        if (e == std::string::npos) e = notes.size();
        std::string t = notes.substr(i, e - i);
        i = e + 1;
        while (!t.empty() && (t.back() == '\r' || t.back() == ' ' || t.back() == '\t')) t.pop_back();
        size_t a = t.find_first_not_of(" \t");
        if (a == std::string::npos) continue;
        t = t.substr(a);
        if (t[0] == '#' || t[0] == '>' || t.compare(0, 3, "---") == 0 || t.compare(0, 3, "```") == 0) continue;
        if ((t[0] == '-' || t[0] == '*') && t.size() > 1 && t[1] == ' ') t = t.substr(2);
        line = t;
        break;
    }
    std::string out;   // links [text](address) keep their text; ** * _ ` are dropped
    for (size_t k = 0; k < line.size(); ++k) {
        char c = line[k];
        if (c == '[') {
            size_t close = line.find("](", k);
            size_t end = close == std::string::npos ? close : line.find(')', close);
            if (end != std::string::npos) {
                out += line.substr(k + 1, close - k - 1);
                k = end;
                continue;
            }
        }
        if (c == '*' || c == '`' || (c == '_' && (k == 0 || line[k - 1] == ' ' || k + 1 == line.size() || line[k + 1] == ' '))) continue;
        out += c;
    }
    size_t dot = out.find(". ");   // the first sentence
    if (dot != std::string::npos) out.resize(dot + 1);
    if (out.size() > maxChars) {
        out.resize(maxChars);
        size_t sp = out.find_last_of(' ');
        if (sp != std::string::npos && sp > maxChars / 2) out.resize(sp);
        while (!out.empty() && (out.back() == ' ' || out.back() == ',' || out.back() == ';' || out.back() == ':')) out.pop_back();
        out += "...";
    }
    return out;
}

std::string feedbackUrl(const std::string& app, const std::string& macos) {
    const std::string body = "What happened, or what would you like to see?\n\n\n\n"
                             "(This page is public: leave out personal information.)\n\n"
                             "X52 Pro " + app + " on " + (macos.rfind("Windows", 0) == 0 ? "" : "macOS ") + macos + "\n";
    std::string out = "https://github.com/sbarrak/X52-HOTAS-for-Mac/issues/new?body=";
    for (unsigned char c : body) {
        if (std::isalnum(c) || c == '-' || c == '.' || c == '_' || c == '~') {
            out += (char)c;
        } else {
            char hex[4];
            std::snprintf(hex, sizeof hex, "%%%02X", c);
            out += hex;
        }
    }
    return out;
}

}  // namespace x52
