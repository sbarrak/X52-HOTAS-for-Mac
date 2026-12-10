// Installing and taking out what the app carries. The same on the Mac and Windows: the few file calls that differ
// go through paths.h and files.h, and only the folders' names depend on the system (supportDir, the caches).
#include "../platform/setup.h"

#ifndef _WIN32
#include <unistd.h>
#endif

#include <algorithm>
#include <cerrno>
#include <cstdio>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <set>

#include "../core/paths.h"
#include "../core/sha256.h"
#include "../plugin/store.h"
#include "../platform/files.h"
#include "../platform/xplane.h"

namespace x52 {

namespace {

std::string withoutSlash(std::string s) {
    while (s.size() > 1 && s.back() == '/') s.pop_back();
    return s;
}

bool endsWith(const std::string& s, const std::string& end) {
    return s.size() >= end.size() && s.compare(s.size() - end.size(), end.size(), end) == 0;
}

// The names in a folder, sorted, without "." and "..". `opened` says whether the folder could be listed.
std::vector<std::string> namesIn(const std::string& dir, bool* opened = nullptr) {
    std::vector<std::string> out;
    const bool ok = listDir(dir, out);
    if (opened) *opened = ok;
    std::sort(out.begin(), out.end());
    return out;
}

bool isFile(const std::string& path) {
    std::error_code ec;
    return std::filesystem::is_regular_file(fsPath(path), ec);
}

bool readFile(const std::string& path, std::string& out) {
    std::ifstream f(fsPath(path), std::ios::binary);
    if (!f) return false;
    out.assign(std::istreambuf_iterator<char>(f), std::istreambuf_iterator<char>());
    return true;
}

bool makeDirs(const std::string& path, std::string* why) {
    for (size_t i = 1; i <= path.size(); ++i)
        if (i == path.size() || path[i] == '/') {
            std::string part = path.substr(0, i);
            if (part.size() == 2 && part[1] == ':') continue;   // a Windows drive ("C:") is there already
            if (!fileExists(part) && !makeDir(part) && !fileExists(part)) {
                *why = lastErrorText();
                return false;
            }
        }
    return true;
}

// Writes next to the target and swaps it in, so a half-written file is never left under its name.
bool writeFile(const std::string& path, const std::string& bytes, std::string* error) {
    std::string dir = path.substr(0, path.rfind('/')), tmp = path + ".new", why;
    auto fail = [&](const std::string& reason) {
        if (error) *error = path + ": " + reason;
        removeFile(tmp);
        return false;
    };
    if (!makeDirs(dir, &why)) return fail(why);
    {
        std::ofstream o(fsPath(tmp), std::ios::binary | std::ios::trunc);
        o.write(bytes.data(), (std::streamsize)bytes.size());
        o.flush();
        if (!o) return fail(strerror(errno));
    }
    if (!replaceFile(tmp, path)) return fail(lastErrorText());
    return true;
}

std::vector<std::string> bundledProfiles(const SetupPaths& p) {
    std::vector<std::string> out;
    for (const std::string& n : namesIn(p.resources + "/profiles"))
        if (endsWith(n, ".x52") && isReadyMadeFile(p.resources + "/profiles/" + n)) out.push_back(n);
    return out;
}

// The X-Plane joystick profile with nothing assigned: where it is in the app, and where X-Plane looks for profiles.
std::vector<std::string> bundledXPlaneProfiles(const SetupPaths& p) {
    std::vector<std::string> out;
    for (const std::string& n : namesIn(p.resources + "/xplane-profile"))
        if (endsWith(n, ".prf")) out.push_back(n);
    return out;
}
std::string controlProfilesDir(const std::string& xp) { return withoutSlash(xp) + "/Output/preferences/control profiles"; }

// What the app puts in Documents/X52 Pro: where each file comes from and where it goes.
struct Doc {
    std::string from, to;
};
std::vector<Doc> bundledDocs(const SetupPaths& p) {
    std::vector<Doc> out;
    const std::string root = guidesDir(p);
    for (const std::string& n : namesIn(p.resources + "/guides"))
        if (n[0] != '.' && isFile(p.resources + "/guides/" + n))
            out.push_back({p.resources + "/guides/" + n,
                           root + (endsWith(n, " map.pdf") ? "/Aircraft Guides/" : "/Manual/") + n});
    for (const std::string& skin : namesIn(p.resources + "/skins"))
        for (const std::string& n : namesIn(p.resources + "/skins/" + skin))
            if (n[0] != '.' && isFile(p.resources + "/skins/" + skin + "/" + n))
                out.push_back({p.resources + "/skins/" + skin + "/" + n, root + "/Skins/" + skin + "/" + n});
    return out;
}

enum class Kind { Missing, File, Folder, Other };
// What is at `path` itself: a symbolic link is Other, whatever it points to.
Kind kindOf(const std::string& path) {
    namespace fs = std::filesystem;
    std::error_code ec;
    const fs::file_status s = fs::symlink_status(fsPath(path), ec);
    if (ec || !fs::exists(s)) return Kind::Missing;
    return fs::is_regular_file(s) ? Kind::File : fs::is_directory(s) ? Kind::Folder : Kind::Other;
}

// ---- telling a file the user edited from one the app shipped

std::string sumOfFile(const std::string& path) {   // SHA-256 in hex; "" when it cannot be read
    std::string bytes;
    if (!readFile(path, bytes)) return "";
    return sha256Hex(bytes);
}

// What releases up to 2.0.3 shipped into Documents (they noted no fingerprints). See tools/shipped_hashes.py.
std::set<std::string> shippedBefore(const SetupPaths& p) {
    std::set<std::string> out;
    std::ifstream f(fsPath(p.resources + "/shipped-files.txt"));
    for (std::string line; std::getline(f, line);) {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        if (line.size() == 64) out.insert(line);
    }
    return out;
}

// True when the file at `path` is exactly something the app put there. A link or anything odd is the user's.
bool asShipped(const std::string& path, const InstallRecord& rec, const std::set<std::string>& before) {
    if (kindOf(path) != Kind::File) return false;
    // Made anew at every build, so it never matches by content: the app's own.
    if (endsWith(path, "/Uninstall by hand.pdf")) return true;
    const std::string sum = sumOfFile(path);
    if (sum.empty()) return false;
    auto noted = rec.sums.find(path);
    return (noted != rec.sums.end() && noted->second == sum) || before.count(sum) != 0;
}

// "Manual.docx" -> "Manual (2.1.0).docx"
std::string besideName(const std::string& path) {
    const size_t slash = path.rfind('/'), dot = path.rfind('.');
    const size_t cut = dot != std::string::npos && dot > slash + 1 ? dot : path.size();
    return path.substr(0, cut) + " (" X52_VERSION ")" + path.substr(cut);
}

// A copy this or an earlier version saved beside one of the files it ships.
bool isBesideCopy(const std::string& path, const std::vector<Doc>& docs) {
    for (const Doc& d : docs) {
        const size_t slash = d.to.rfind('/'), dot = d.to.rfind('.');
        const size_t cut = dot != std::string::npos && dot > slash + 1 ? dot : d.to.size();
        const std::string head = d.to.substr(0, cut) + " (", tail = ")" + d.to.substr(cut);
        if (path.size() > head.size() + tail.size() && path.compare(0, head.size(), head) == 0 && endsWith(path, tail))
            return true;
    }
    return false;
}

std::string recordPath(const SetupPaths& p) { return supportDir(p) + "/install-record.txt"; }

void addOnce(std::vector<std::string>& v, const std::string& s) {
    if (std::find(v.begin(), v.end(), s) == v.end()) v.push_back(s);
}

// Copies one bundled file to `to` and notes how it went.
void copyInto(const std::string& from, const std::string& to, Report& r) {
    std::string bytes, error;
    if (!readFile(from, bytes))
        r.failed.push_back(from + ": missing from the app");
    else if (!writeFile(to, bytes, &error))
        r.failed.push_back(error);
    else
        r.done.push_back(to);
}

bool sameBytes(const std::string& a, const std::string& b) {
    std::string x, y;
    return readFile(a, x) && readFile(b, y) && x == y;
}

// The names in one of our folders. A folder that is not there, is a link, or cannot be read gives nothing
// (the last two are noted in the plan). A folder that can be looked into is pruned afterwards.
std::vector<std::string> openOurFolder(const std::string& dir, UninstallPlan& plan) {
    Kind kind = kindOf(dir);
    if (kind == Kind::Missing) return {};
    if (kind != Kind::Folder) {
        addOnce(plan.unknown, dir);
        return {};
    }
    // Opening it is the only sure test: macOS can refuse (Documents) a folder whose permissions allow it.
    bool opened = false;
    std::vector<std::string> names = namesIn(dir, &opened);
#ifdef _WIN32
    const bool enterable = true;
#else
    const bool enterable = access(dir.c_str(), X_OK) == 0;
#endif
    if (!opened || !enterable) {
        addOnce(plan.unreadable, dir);
        return {};
    }
    addOnce(plan.folders, dir);
    return names;
}

void planPlugin(const std::string& xp, UninstallPlan& plan) {
    const std::string dir = xp + "/Resources/plugins/X52Pro";
    for (const std::string& n : openOurFolder(dir, plan)) {
        const std::string path = dir + "/" + n;
        if (n == kPluginArch && kindOf(path) == Kind::Folder) {
            for (const std::string& m : openOurFolder(path, plan)) {
                // .old: the copy a running X-Plane still had loaded when Windows's installer swapped in a new one.
                bool ours = (m == "X52Pro.xpl" || m == "X52Pro.xpl.new" || m == "X52Pro.xpl.old" || m == ".DS_Store") &&
                            kindOf(path + "/" + m) == Kind::File;
                addOnce(ours ? plan.remove : plan.unknown, path + "/" + m);
            }
        } else {
            addOnce(n == ".DS_Store" ? plan.remove : plan.unknown, path);
        }
    }
}

void planProfiles(const std::string& dir, UninstallPlan& plan) {
    static const char* const generated[] = {".DS_Store", ".plugin-active", "plugin-off", "xplane-aircraft.txt",
                                            "xplane-map.txt", "in-use.txt", "install-record.txt.new"};
    for (const std::string& n : openOurFolder(dir, plan)) {
        const std::string path = dir + "/" + n;
        std::vector<std::string>* list = &plan.unknown;
        if (kindOf(path) != Kind::File) {
        } else if (n == "install-record.txt") {
            list = &plan.record;
        } else if (std::find(std::begin(generated), std::end(generated), n) != std::end(generated) || endsWith(n, ".tmp") ||
                   endsWith(n, ".x52.new")) {
            list = &plan.remove;
        } else if (endsWith(n, ".x52") || endsWith(n, ".x52.deleted")) {
            list = isReadyMadeFile(path) ? &plan.remove : &plan.custom;
        } else if (n == "profile-choices.txt" || n == "stick-calibration.txt") {
            list = &plan.custom;
        }
        addOnce(*list, path);
    }
}

// `ours`: every file the app ships or has written. A folder holding one of them is ours to look into; any other
// folder or file is the user's and is left alone.
void planDocs(const std::string& dir, const std::vector<std::string>& ours, const InstallRecord& rec,
              const std::set<std::string>& before, const std::vector<Doc>& docs, UninstallPlan& plan) {
    for (const std::string& n : openOurFolder(dir, plan)) {
        const std::string path = dir + "/" + n;
        const bool holdsOurs = std::any_of(ours.begin(), ours.end(), [&](const std::string& f) {
            return f.compare(0, path.size() + 1, path + "/") == 0;
        });
        const Kind kind = kindOf(path);
        if (holdsOurs && kind == Kind::Folder) {
            planDocs(path, ours, rec, before, docs, plan);
            continue;
        }
        bool mine = kind == Kind::File && (n == ".DS_Store" || std::find(ours.begin(), ours.end(), path) != ours.end());
        std::vector<std::string>* list = mine ? &plan.remove : &plan.unknown;
        // One of ours that the user edited is part of their setup now.
        if (mine && n != ".DS_Store" && !asShipped(path, rec, before) &&
            std::none_of(docs.begin(), docs.end(), [&](const Doc& d) { return d.to == path && sameBytes(d.from, d.to); }))
            list = &plan.custom;
        addOnce(*list, path);
    }
}

void planGuides(const SetupPaths& p, const InstallRecord& rec, UninstallPlan& plan) {
    std::vector<std::string> ours = rec.files;
    const std::vector<Doc> docs = bundledDocs(p);
    for (const Doc& d : docs) ours.push_back(d.to);
    planDocs(guidesDir(p), ours, rec, shippedBefore(p), docs, plan);
}

// The app's own caches: everything in them goes (a link is removed itself, never followed).
void planCache(const std::string& path, UninstallPlan& plan) {
    Kind kind = kindOf(path);
    if (kind == Kind::Missing) return;
    if (kind != Kind::Folder) {
        addOnce(plan.remove, path);
        return;
    }
    for (const std::string& n : openOurFolder(path, plan)) planCache(path + "/" + n, plan);
}

// The same folder under another name (a link, an alias, another spelling of an accent) counts once.
void addFolderOnce(std::vector<std::string>& v, const std::string& dir) {
    for (const std::string& other : v) {
        std::error_code ec;
        if (std::filesystem::equivalent(fsPath(dir), fsPath(other), ec) && !ec) return;
    }
    addOnce(v, dir);
}

}  // namespace

#ifdef _WIN32
std::string supportDir(const SetupPaths& p) { return p.home + "/AppData/Roaming/X52Pro"; }
#else
std::string supportDir(const SetupPaths& p) { return p.home + "/Library/Application Support/X52Pro"; }
#endif
std::string guidesDir(const SetupPaths& p) { return p.home + "/Documents/X52 Pro"; }
std::string profilesDir(const SetupPaths& p, const std::string& xplaneDir) {
    return xplaneDir.empty() ? supportDir(p) : withoutSlash(xplaneDir) + "/Output/preferences/X52Pro";
}

int bundledProfileCount(const SetupPaths& p) { return (int)bundledProfiles(p).size(); }

bool readRecord(const SetupPaths& p, InstallRecord& out) {
    std::ifstream f(fsPath(recordPath(p)));
    if (!f) return false;
    out = InstallRecord{};
    for (std::string line; std::getline(f, line);) {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        size_t tab = line.find('\t');
        if (tab == std::string::npos) continue;
        std::string key = line.substr(0, tab), value = line.substr(tab + 1);
        if (key == "item" && value == "plugin") out.chosen.plugin = true;
        if (key == "item" && value == "profiles") out.chosen.profiles = true;
        if (key == "item" && value == "guides") out.chosen.guides = true;
        if (key == "xplane") addOnce(out.xplanes, value);
        if (key == "file") addOnce(out.files, value);
        if (key == "sum") {
            const size_t t = value.find('\t');
            if (t != std::string::npos) out.sums[value.substr(t + 1)] = value.substr(0, t);
        }
    }
    return true;
}

Report install(const SetupPaths& p, const std::string& xplaneDir, const InstallChoice& choice) {
    Report r;
    const std::string xp = withoutSlash(xplaneDir);
    const bool haveXPlane = isXPlaneDir(xp);

    if (choice.plugin) {
        std::string error;
        if (!haveXPlane)
            r.failed.push_back("Plugin: no X-Plane 12 folder.");
        else if (installPlugin(xp, p.resources + "/X52Pro.xpl", &error))
            r.done.push_back(xp + "/Resources/plugins/X52Pro/" + kPluginArch + "/X52Pro.xpl");
        else
            r.failed.push_back("Plugin: " + error);
    }
    if (choice.profiles) {
        if (!haveXPlane)
            r.failed.push_back("Profiles: no X-Plane 12 folder.");
        else
            for (const std::string& n : bundledProfiles(p)) {
                std::string to = profilesDir(p, xp) + "/" + n;
                const Kind kind = kindOf(to);
                // Anything there that is not a ready-made file of its own (a link too) is the user's.
                if (kind != Kind::Missing && (kind != Kind::File || !isReadyMadeFile(to)))
                    r.kept.push_back(to);
                else
                    copyInto(p.resources + "/profiles/" + n, to, r);
            }
    }
    if (choice.profiles && haveXPlane)
        for (const std::string& n : bundledXPlaneProfiles(p)) {
            std::string to = controlProfilesDir(xp) + "/" + n;
            // Changed since it was installed (X-Plane saves what is edited in a profile): the user's now.
            if (kindOf(to) != Kind::Missing && !sameBytes(p.resources + "/xplane-profile/" + n, to))
                r.kept.push_back(to);
            else
                copyInto(p.resources + "/xplane-profile/" + n, to, r);
        }
    InstallRecord rec;
    readRecord(p, rec);
    if (choice.guides) {
        const size_t failedBefore = r.failed.size();
        const std::vector<Doc> docs = bundledDocs(p);
        const std::set<std::string> before = shippedBefore(p);
        for (const Doc& d : docs) {
            const std::string sum = sumOfFile(d.from);
            const size_t failed = r.failed.size();
            if (kindOf(d.to) == Kind::Missing || sameBytes(d.from, d.to) || asShipped(d.to, rec, before)) {
                copyInto(d.from, d.to, r);
            } else {   // the user's now: kept, and what is new goes beside it, once
                r.kept.push_back(d.to);
                const std::string side = besideName(d.to);
                auto noted = rec.sums.find(d.to);
                if (noted != rec.sums.end() && noted->second == sum) continue;
                if (kindOf(side) != Kind::Missing && !sameBytes(d.from, side) && !asShipped(side, rec, before)) {
                    r.kept.push_back(side);   // edited as well
                } else {
                    copyInto(d.from, side, r);
                    if (r.failed.size() == failed) r.beside.push_back(side), rec.sums[side] = sum;
                }
            }
            if (r.failed.size() == failed) rec.sums[d.to] = sum;
        }
        // A skin an earlier version shipped and this one does not: its files go, and its folder if nothing else is in
        // it. A file the user edited stays, and is theirs from now on.
        const std::string skins = guidesDir(p) + "/Skins/";
        auto retire = [&](const std::string& f) {
            if (kindOf(f) != Kind::Missing) {
                if (!asShipped(f, rec, before)) {
                    rec.sums.erase(f);
                    return true;
                }
                if (removeFile(f) != 0 && errno != ENOENT) return false;
            }
            rec.sums.erase(f);
            return true;
        };
        rec.files.erase(std::remove_if(rec.files.begin(), rec.files.end(),
                                       [&](const std::string& f) {
                                           if (f.compare(0, skins.size(), skins) != 0 || isBesideCopy(f, docs) ||
                                               std::any_of(docs.begin(), docs.end(), [&](const Doc& d) { return d.to == f; }))
                                               return false;
                                           if (!retire(f)) return false;
                                           removeDir(f.substr(0, f.rfind('/')));
                                           return true;
                                       }),
                        rec.files.end());
        // Earlier versions wrote everything at the top of the folder. Once the new copies are all in place, the
        // files the app itself wrote there go.
        if (r.failed.size() == failedBefore) {
            const std::string top = guidesDir(p) + "/";
            rec.files.erase(std::remove_if(rec.files.begin(), rec.files.end(),
                                           [&](const std::string& f) {
                                               if (f.compare(0, top.size(), top) != 0 || f.find('/', top.size()) != std::string::npos)
                                                   return false;
                                               return retire(f);
                                           }),
                            rec.files.end());
        }
    }
    rec.chosen = choice;
    if (haveXPlane && (choice.plugin || choice.profiles)) addOnce(rec.xplanes, xp);
    for (const std::string& f : r.done) addOnce(rec.files, f);
    std::string text;
    if (choice.plugin) text += "item\tplugin\n";
    if (choice.profiles) text += "item\tprofiles\n";
    if (choice.guides) text += "item\tguides\n";
    for (const std::string& x : rec.xplanes) text += "xplane\t" + x + "\n";
    for (const std::string& f : rec.files) text += "file\t" + f + "\n";
    for (const auto& s : rec.sums) text += "sum\t" + s.second + "\t" + s.first + "\n";
    std::string error;
    if (!writeFile(recordPath(p), text, &error)) r.failed.push_back(error);
    return r;
}

bool setupNeeded(const SetupPaths& p, const std::string& xplaneDir) {
    InstallRecord rec;
    if (!readRecord(p, rec)) return true;
    const std::string xp = withoutSlash(xplaneDir);
    if (isXPlaneDir(xp)) {
        if (rec.chosen.plugin && pluginState(xp, p.resources + "/X52Pro.xpl") != PluginState::UpToDate) return true;
        if (rec.chosen.profiles)
            for (const std::string& n : bundledProfiles(p)) {
                std::string to = profilesDir(p, xp) + "/" + n;
                const Kind kind = kindOf(to);
                if (kind == Kind::Missing) return true;
                if (kind == Kind::File && isReadyMadeFile(to) && !sameBytes(p.resources + "/profiles/" + n, to)) return true;
            }
        if (rec.chosen.profiles)
            for (const std::string& n : bundledXPlaneProfiles(p))
                if (kindOf(controlProfilesDir(xp) + "/" + n) == Kind::Missing) return true;
    }
    // Only when installing would write something: an edited file already dealt with is not asked about again.
    if (rec.chosen.guides) {
        const std::set<std::string> before = shippedBefore(p);
        for (const Doc& d : bundledDocs(p)) {
            if (kindOf(d.to) == Kind::Missing) return true;
            if (sameBytes(d.from, d.to)) continue;
            if (asShipped(d.to, rec, before)) return true;
            auto noted = rec.sums.find(d.to);
            if (noted == rec.sums.end() || noted->second != sumOfFile(d.from)) return true;
        }
    }
    return false;
}

UninstallPlan planUninstall(const SetupPaths& p, const std::vector<std::string>& foundXPlanes) {
    UninstallPlan plan;
    InstallRecord rec;
    readRecord(p, rec);
    std::vector<std::string> xplanes;
    // The recorded spelling first: guides and files are noted under it.
    for (const std::string& x : rec.xplanes) addFolderOnce(xplanes, x);
    for (const std::string& x : foundXPlanes) addFolderOnce(xplanes, withoutSlash(x));
    for (const std::string& x : xplanes) {
        if (!isXPlaneDir(x)) {
            plan.missing.push_back(x);
            continue;
        }
        planPlugin(x, plan);
        planProfiles(profilesDir(p, x), plan);
        // X-Plane's own folder: only the files of ours that are still as installed.
        for (const std::string& n : bundledXPlaneProfiles(p)) {
            const std::string path = controlProfilesDir(x) + "/" + n;
            if (kindOf(path) == Kind::File)
                addOnce(sameBytes(p.resources + "/xplane-profile/" + n, path) ? plan.remove : plan.custom, path);
        }
    }
    planProfiles(supportDir(p), plan);
    planGuides(p, rec, plan);
#ifndef _WIN32   // the Mac app's own caches (on Windows the installer takes the app's folders out)
    const std::string library = p.home + "/Library";
    planCache(library + "/Caches/serbar.x52pro.app", plan);
    for (const std::string& n : namesIn(library + "/HTTPStorages"))
        if (n.compare(0, 17, "serbar.x52pro.app") == 0) planCache(library + "/HTTPStorages/" + n, plan);
    planCache(library + "/Saved Application State/serbar.x52pro.app.savedState", plan);
#endif
    // A folder inside another is longer, so longest first empties them from the inside.
    std::stable_sort(plan.folders.begin(), plan.folders.end(),
                     [](const std::string& a, const std::string& b) { return a.size() > b.size(); });
    return plan;
}

Report removeFiles(const UninstallPlan& plan) {
    Report r;
    for (const std::string& f : plan.remove)
        if (removeFile(f) == 0 || errno == ENOENT)
            r.done.push_back(f);
        else
            r.failed.push_back(f + ": " + strerror(errno));
    for (const std::string& d : plan.unreadable) r.failed.push_back(d + ": could not be read");
    return r;
}

Report removeRecord(const UninstallPlan& plan) {
    UninstallPlan only;
    only.remove = plan.record;
    return removeFiles(only);
}

void pruneFolders(const UninstallPlan& plan) {
    for (const std::string& d : plan.folders) removeDir(d);
}

}  // namespace x52
