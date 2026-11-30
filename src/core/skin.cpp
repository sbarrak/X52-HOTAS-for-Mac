#include "skin.h"

#include <dirent.h>

#include <algorithm>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <sstream>

namespace x52 {

namespace {

std::string trimmed(const std::string& s) {
    size_t a = s.find_first_not_of(" \t\r"), b = s.find_last_not_of(" \t\r");
    return a == std::string::npos ? "" : s.substr(a, b - a + 1);
}

bool isColour(const std::string& s) {
    return s.size() == 7 && s[0] == '#' && s.find_first_not_of("0123456789abcdefABCDEF", 1) == std::string::npos;
}

// A name goes into a list the app splits at tabs, and into menus: keep it one short line.
std::string clean(std::string s) {
    for (char& c : s)
        if ((unsigned char)c < ' ') c = ' ';
    return s;
}

}  // namespace

bool knownLayout(const std::string& layout) {
    static const char* const known[] = {"classic", "glass", "sidebar", "workbench", "home", "deck", "menu"};
    return std::any_of(std::begin(known), std::end(known), [&](const char* k) { return layout == k; });
}

Skin parseSkin(const std::string& folder, const std::string& text) {
    Skin s;
    s.folder = clean(folder);
    s.name = s.folder;
    std::istringstream in(text);
    std::string line;
    if (!std::getline(in, line) || trimmed(line) != "x52pro-skin 1") {
        s.error = "skin.txt does not start with \"x52pro-skin 1\"";
        return s;
    }
    std::string name, layout;
    while (std::getline(in, line)) {
        line = trimmed(line);
        size_t eq = line.find('=');
        if (line.empty() || line[0] == '#' || eq == std::string::npos) continue;
        std::string key = trimmed(line.substr(0, eq)), value = trimmed(line.substr(eq + 1));
        // A comment after a value starts with a space and "#"; a colour's own "#" does not.
        size_t comment = value.find(" #", 1);
        if (comment != std::string::npos) value = trimmed(value.substr(0, comment));
        if (key == "name") name = clean(value).substr(0, 40);
        if (key == "layout") layout = value;
        if (key == "appearance" && (value == "auto" || value == "light" || value == "dark")) s.appearance = value;
        if (key == "accent" && isColour(value)) s.accent = value;
        if (key == "order" && !value.empty()) s.order = std::max(0, std::min(9999, std::atoi(value.c_str())));
    }
    if (name.empty())
        s.error = "no name";
    else
        s.name = name;
    if (s.error.empty() && !knownLayout(layout))
        s.error = layout.empty() ? "no layout" : "this version has no layout \"" + clean(layout) + "\"";
    if (s.error.empty()) s.layout = layout;
    return s;
}

std::vector<Skin> listSkins(const std::string& dir) {
    std::vector<Skin> out;
    if (DIR* d = opendir(dir.c_str())) {
        while (dirent* e = readdir(d)) {
            if (e->d_name[0] == '.') continue;
            std::ifstream f(dir + "/" + e->d_name + "/skin.txt", std::ios::binary);
            if (!f) continue;
            std::string text(4096, '\0');   // far more than a skin needs; a huge file is not read whole
            f.read(&text[0], (std::streamsize)text.size());
            text.resize((size_t)f.gcount());
            out.push_back(parseSkin(e->d_name, text));
        }
        closedir(d);
    }
    auto classic = std::find_if(out.begin(), out.end(), [](const Skin& s) { return s.folder == "Classic"; });
    if (classic == out.end() || !classic->error.empty() || classic->layout != "classic") {
        if (classic != out.end()) out.erase(classic);
        Skin s;
        s.folder = s.name = "Classic";
        s.order = 1;
        out.push_back(s);
    }
    std::sort(out.begin(), out.end(), [](const Skin& a, const Skin& b) {
        const bool ac = a.folder == "Classic", bc = b.folder == "Classic";
        if (ac != bc) return ac;   // Classic is the default and leads the list
        return a.order != b.order ? a.order < b.order : a.name < b.name;
    });
    return out;
}

}  // namespace x52
