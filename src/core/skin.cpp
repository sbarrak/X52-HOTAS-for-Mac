#include "skin.h"

#include "paths.h"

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
    static const char* const known[] = {"classic", "glass", "sidebar", "workbench", "home"};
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
    std::string name, layout, through, theme;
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
        if (key == "see-through") through = value;
        if (key == "theme") theme = value;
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
    if (s.error.empty() && !through.empty() && through != "glass" && through != "frost")
        s.error = "this version has no see-through \"" + clean(through) + "\"";
    if (s.error.empty() && !theme.empty() && theme != "military")
        s.error = "this version has no theme \"" + clean(theme) + "\"";
    if (s.error.empty()) s.layout = layout;
    if (s.error.empty() && layout == "glass") {
        s.theme = theme;
        if (theme.empty()) s.seeThrough = through;   // camouflage covers the desktop
    }
    return s;
}

std::vector<Skin> listSkins(const std::string& dir) {
    std::vector<Skin> out;
    std::vector<std::string> names;
    if (listDir(dir, names)) {
        for (const std::string& name : names) {
            if (name[0] == '.') continue;
            std::ifstream f(fsPath(dir + "/" + name + "/skin.txt"), std::ios::binary);
            if (!f) continue;
            std::string text(4096, '\0');   // far more than a skin needs; a huge file is not read whole
            f.read(&text[0], (std::streamsize)text.size());
            text.resize((size_t)f.gcount());
            out.push_back(parseSkin(name, text));
        }
    }
    auto classic = std::find_if(out.begin(), out.end(), [](const Skin& s) { return s.folder == "Classic"; });
    if (classic == out.end() || !classic->error.empty() || classic->layout != "classic") {
        if (classic != out.end()) out.erase(classic);
        Skin s;
        s.folder = s.name = "Classic";
        out.push_back(s);
    }
    std::sort(out.begin(), out.end(), [](const Skin& a, const Skin& b) {
        const bool ac = a.folder == "Classic", bc = b.folder == "Classic";
        if (ac != bc) return bc;   // Classic, the way back, closes the list whatever the others ask for
        return a.order != b.order ? a.order < b.order : a.name < b.name;
    });
    return out;
}

std::vector<Skin> offeredSkins(std::vector<Skin> all, bool glassAvailable) {
    if (!glassAvailable)
        all.erase(std::remove_if(all.begin(), all.end(), [](const Skin& s) { return s.seeThrough == "glass"; }), all.end());
    return all;
}

int seeThroughPercent(int saved) { return saved < 0 ? 30 : std::min(saved, 70); }

std::string firstSkin(const std::string& saved, bool usedBefore) {
    return !saved.empty() ? saved : usedBefore ? "Classic" : "Glass Cockpit";
}

}  // namespace x52
