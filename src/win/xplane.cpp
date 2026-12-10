// Finding X-Plane 12 on Windows and putting the plugin into it (the Mac's is src/mac/xplane.cpp). Paths are UTF-8
// with forward slashes, which Windows accepts; backslashes read from X-Plane's or Steam's lists are turned round.
#include "../platform/xplane.h"

#include <algorithm>
#include <cctype>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <sstream>

#include "../core/paths.h"
#include "../platform/files.h"

namespace x52 {

namespace {

bool isDir(const std::string& p) {
    std::error_code ec;
    return std::filesystem::is_directory(fsPath(p), ec);
}

std::string forward(std::string s) {
    std::replace(s.begin(), s.end(), '\\', '/');
    return s;
}

std::string trimmed(std::string s) {
    while (!s.empty() && (s.back() == '\r' || s.back() == ' ' || s.back() == '\t')) s.pop_back();
    size_t a = 0;
    while (a < s.size() && (s[a] == ' ' || s[a] == '\t')) ++a;
    s = forward(s.substr(a));
    // "D:/X-Plane 12/" -> "D:/X-Plane 12", but a drive's root keeps its slash ("D:/").
    while (s.size() > 1 && s.back() == '/' && !(s.size() == 3 && s[1] == ':')) s.pop_back();
    return s;
}

std::string lower(std::string s) {
    for (char& c : s) c = (char)std::tolower((unsigned char)c);
    return s;
}

std::vector<std::string> subdirs(const std::string& dir) {
    std::vector<std::string> names, out;
    listDir(dir, names);
    std::sort(names.begin(), names.end());
    for (const std::string& n : names)
        if (n[0] != '.') out.push_back(dir + "/" + n);
    return out;
}

// The drives there are now: "C:", "D:" ...
std::vector<std::string> drives() {
    std::vector<std::string> out;
    const DWORD mask = GetLogicalDrives();
    for (int i = 0; i < 26; ++i)
        if (mask & (1u << i)) out.push_back(std::string(1, (char)('A' + i)) + ":");
    return out;
}

bool readFile(const std::string& path, std::string& out) {
    std::ifstream f(fsPath(path), std::ios::binary);
    if (!f) return false;
    out.assign(std::istreambuf_iterator<char>(f), std::istreambuf_iterator<char>());
    return true;
}

std::string pluginDir(const std::string& xplane) { return xplane + "/Resources/plugins/X52Pro/" + kPluginArch; }

bool makeDirs(const std::string& path) {
    for (size_t i = 1; i <= path.size(); ++i)
        if (i == path.size() || path[i] == '/') {
            std::string part = path.substr(0, i);
            if (part.size() == 2 && part[1] == ':') continue;
            if (!isDir(part) && !makeDir(part)) return false;
        }
    return true;
}

// Steam writes "path"  "D:\\SteamLibrary": the backslashes come doubled.
std::string steamPath(const std::string& quoted) {
    std::string out;
    for (size_t i = 0; i < quoted.size(); ++i) {
        if (quoted[i] == '\\' && i + 1 < quoted.size() && quoted[i + 1] == '\\') ++i;
        out += quoted[i];
    }
    return forward(out);
}

}  // namespace

bool isXPlaneDir(const std::string& dir) { return !dir.empty() && isDir(dir + "/Resources/plugins"); }

std::vector<std::string> findXPlane(const SearchRoots& r) {
    std::vector<std::string> candidates;

    // 1. The list X-Plane keeps of its own installs, one folder per line.
    std::string list;
    if (readFile(r.home + "/AppData/Local/x-plane_install_12.txt", list)) {
        std::istringstream in(list);
        for (std::string line; std::getline(in, line);)
            if (!trimmed(line).empty()) candidates.push_back(trimmed(line));
    }

    // 2. Steam: every library folder it knows may hold X-Plane 12. Steam itself sits in Program Files (x86).
    std::vector<std::string> steamRoots = {r.applications + " (x86)/Steam", r.applications + "/Steam"};
    for (size_t i = 0, n = steamRoots.size(); i < n; ++i) {
        std::string vdf;
        if (!readFile(steamRoots[i] + "/steamapps/libraryfolders.vdf", vdf)) continue;
        std::istringstream in(vdf);
        for (std::string line; std::getline(in, line);) {
            size_t k = line.find("\"path\"");
            if (k == std::string::npos) continue;
            size_t a = line.find('"', k + 6), b = a == std::string::npos ? a : line.find('"', a + 1);
            if (b != std::string::npos) steamRoots.push_back(steamPath(line.substr(a + 1, b - a - 1)));
        }
    }
    for (const std::string& s : steamRoots) candidates.push_back(s + "/steamapps/common/X-Plane 12");

    // 3. The usual places: the top of each drive, Program Files, and the user's own folders.
    const std::string name = "X-Plane 12";
    for (const std::string& base : {r.applications, r.home, r.home + "/Desktop", r.home + "/Documents", r.home + "/Games"})
        candidates.push_back(base + "/" + name);
    for (const std::string& drive : r.volumes.empty() ? drives() : subdirs(r.volumes)) {
        candidates.push_back(drive + "/" + name);
        candidates.push_back(drive + "/SteamLibrary/steamapps/common/" + name);
        candidates.push_back(drive + "/Steam/steamapps/common/" + name);
        candidates.push_back(drive + "/Games/" + name);
        candidates.push_back(drive + "/Program Files (x86)/Steam/steamapps/common/" + name);
    }

    // Windows does not care about case: "d:/x-plane 12" and "D:/X-Plane 12" are one install.
    std::vector<std::string> found, seen;
    for (const std::string& c : candidates) {
        std::string d = trimmed(c);
        if (isXPlaneDir(d) && std::find(seen.begin(), seen.end(), lower(d)) == seen.end()) {
            found.push_back(d);
            seen.push_back(lower(d));
        }
    }
    return found;
}

PluginState pluginState(const std::string& xplaneDir, const std::string& bundledXpl) {
    // The window asks every few seconds; the files are compared only when one of them changed (#194).
    struct Stamp {
        bool found = false;
        long long ns = 0, size = 0, ino = 0;
        bool operator==(const Stamp& o) const { return found == o.found && ns == o.ns && size == o.size && ino == o.ino; }
    };
    auto stampOf = [](const std::string& path) {
        Stamp s;
        s.found = fileTimes(path, s.ns, s.size, s.ino);
        return s;
    };
    static std::string lastInstalledPath, lastBundledPath;
    static Stamp lastInstalled, lastBundled;
    static PluginState last = PluginState::NotInstalled;
    static bool known = false;
    const std::string installedPath = pluginDir(xplaneDir) + "/X52Pro.xpl";
    const Stamp a = stampOf(installedPath), b = stampOf(bundledXpl);
    if (known && installedPath == lastInstalledPath && bundledXpl == lastBundledPath && a == lastInstalled &&
        b == lastBundled)
        return last;
    std::string installed, bundled;
    PluginState now;
    if (!readFile(installedPath, installed)) now = PluginState::NotInstalled;
    else if (!readFile(bundledXpl, bundled)) now = PluginState::UpToDate;   // nothing to compare with
    else now = installed == bundled ? PluginState::UpToDate : PluginState::Outdated;
    lastInstalledPath = installedPath;
    lastBundledPath = bundledXpl;
    lastInstalled = a;
    lastBundled = b;
    last = now;
    known = true;
    return now;
}

bool installPlugin(const std::string& xplaneDir, const std::string& bundledXpl, std::string* error) {
    auto fail = [&](const std::string& why) {
        if (error) *error = why;
        return false;
    };
    if (!isXPlaneDir(xplaneDir)) return fail("That folder is not an X-Plane 12 install.");
    std::string bytes;
    if (!readFile(bundledXpl, bytes)) return fail("The plugin file is missing from the app.");
    const std::string dir = pluginDir(xplaneDir);
    if (!makeDirs(dir)) return fail("Could not create " + dir + ": " + lastErrorText());
    const std::string tmp = dir + "/X52Pro.xpl.new", target = dir + "/X52Pro.xpl", old = dir + "/X52Pro.xpl.old";
    {
        std::ofstream o(fsPath(tmp), std::ios::binary | std::ios::trunc);
        o.write(bytes.data(), (std::streamsize)bytes.size());
        if (!o) return fail("Could not write " + tmp);
    }
    removeFile(old);   // left by an earlier install while X-Plane was running; free now unless it still is
    if (replaceFile(tmp, target)) return true;
    // A running X-Plane holds the plugin open, and Windows will not overwrite it, but it lets it be renamed: the
    // loaded copy moves aside and the new one takes its name, for X-Plane's next start.
    if (replaceFile(target, old)) {
        if (replaceFile(tmp, target)) return true;
        const std::string why = lastErrorText();
        replaceFile(old, target);   // put the one that was there back
        removeFile(tmp);
        return fail("Could not replace the plugin: " + why);
    }
    const std::string why = lastErrorText();
    removeFile(tmp);
    return fail("Could not replace the plugin (is X-Plane running?): " + why);
}

}  // namespace x52
