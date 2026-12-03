#include "squeeze.h"

#include <cctype>
#include <cstdlib>
#include <map>
#include <memory>

namespace x52 {
namespace {

// Just enough JSON for the values file: objects, numbers and strings. Anything else is read and left out.
struct Json {
    enum Kind { None, Number, Text, Object } kind = None;
    double number = 0;
    std::string text;
    std::map<std::string, Json> members;
};

struct Reader {
    const std::string& s;
    size_t i = 0;
    bool ok = true;
    explicit Reader(const std::string& text) : s(text) {}

    void space() { while (i < s.size() && std::isspace((unsigned char)s[i])) ++i; }
    bool eat(char c) { space(); if (i < s.size() && s[i] == c) { ++i; return true; } return false; }

    std::string string() {
        std::string out;
        if (!eat('"')) { ok = false; return out; }
        while (i < s.size() && s[i] != '"') {
            if (s[i] == '\\' && i + 1 < s.size()) ++i;   // an escape: keep the character after it
            out += s[i++];
        }
        if (i >= s.size()) ok = false; else ++i;
        return out;
    }

    Json value(int depth = 0) {
        Json j;
        space();
        if (i >= s.size() || depth > 8) { ok = false; return j; }
        char c = s[i];
        if (c == '{') {
            ++i;
            j.kind = Json::Object;
            if (eat('}')) return j;
            while (ok) {
                std::string name = string();
                if (!eat(':')) { ok = false; break; }
                j.members[name] = value(depth + 1);
                if (eat(',')) continue;
                if (!eat('}')) ok = false;
                break;
            }
        } else if (c == '"') {
            j.kind = Json::Text;
            j.text = string();
        } else if (c == '-' || std::isdigit((unsigned char)c)) {
            char* end = nullptr;
            j.number = std::strtod(s.c_str() + i, &end);
            if (end == s.c_str() + i) { ok = false; return j; }
            i = (size_t)(end - s.c_str());
            j.kind = Json::Number;
        } else if (c == '[') {   // not used: skip to the matching bracket
            int level = 0;
            for (; i < s.size(); ++i) {
                if (s[i] == '[') ++level;
                if (s[i] == ']' && --level == 0) { ++i; break; }
            }
        } else {                 // true, false, null
            while (i < s.size() && std::isalpha((unsigned char)s[i])) ++i;
        }
        return j;
    }
};

// The file's top-level object, or null when the text is not one.
std::unique_ptr<Json> read(const std::string& text) {
    Reader r(text);
    Json top = r.value();
    r.space();
    if (!r.ok || top.kind != Json::Object || r.i != text.size()) return nullptr;
    return std::unique_ptr<Json>(new Json(std::move(top)));
}

void number(const Json& from, const char* name, double lo, double hi, double& into) {
    auto it = from.members.find(name);
    if (it == from.members.end() || it->second.kind != Json::Number) return;
    double v = it->second.number;
    if (v >= lo && v <= hi) into = v;
}

void apply(const Json& from, SqueezeValues& v) {
    number(from, "thinness", 0, 0.95, v.thinness);
    number(from, "area", 0.05, 1.5, v.area);
    number(from, "fade", 0.05, 1.5, v.fade);
    number(from, "duration", 0.15, 3, v.duration);
    number(from, "tint", 0, 1, v.tint);
    number(from, "border", 0, 6, v.border);
    number(from, "borderOpacity", 0, 1, v.borderOpacity);
    number(from, "distortion", 0, 1, v.distortion);
    auto f = from.members.find("frost");
    if (f != from.members.end() && f->second.kind == Json::Text) {
        const std::string& w = f->second.text;
        if (w == "off" || w == "clear" || w == "regular" || w == "material") v.frost = w;
    }
}

}  // namespace

std::string squeezeKey(const std::string& layout) {
    if (layout == "glass") return "Glass Cockpit";
    if (layout == "home") return "Home Base";
    if (layout == "controls") return "Controls";   // the clicked segmented controls
    return "";
}

SqueezeValues squeezeValues(const std::string& builtIn, const std::string& local, const std::string& key) {
    SqueezeValues v;
    std::unique_ptr<Json> file = read(local);
    if (!file) file = read(builtIn);
    if (!file) return v;
    auto standard = file->members.find("standard");
    if (standard != file->members.end() && standard->second.kind == Json::Object) apply(standard->second, v);
    auto skins = file->members.find("skins");
    if (skins != file->members.end() && skins->second.kind == Json::Object) {
        auto mine = skins->second.members.find(key);
        if (mine != skins->second.members.end() && mine->second.kind == Json::Object) apply(mine->second, v);
    }
    return v;
}

}  // namespace x52
