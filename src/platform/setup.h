// Installing everything the app carries (plugin, ready-made profiles, guides) and taking it all out again.
// Plain POSIX, no X-Plane code, so it can be tested against a made-up home folder.
#pragma once
#include <map>
#include <string>
#include <vector>

namespace x52 {

struct SetupPaths {
    std::string home;        // the user's home folder
    std::string resources;   // the app's Contents/Resources (X52Pro.xpl, profiles/, guides/, skins/)
};

std::string supportDir(const SetupPaths& p);   // <home>/Library/Application Support/X52Pro
std::string guidesDir(const SetupPaths& p);    // <home>/Documents/X52 Pro (Aircraft Guides/, Manual/, Skins/)
// <X-Plane>/Output/preferences/X52Pro; the support folder when there is no X-Plane ("").
std::string profilesDir(const SetupPaths& p, const std::string& xplaneDir);

struct InstallChoice {
    bool plugin = true, profiles = true, guides = true;
};
struct Report {
    std::vector<std::string> done, kept, failed;   // one path or sentence each
    std::vector<std::string> beside;   // new versions saved next to a file the user edited (also in `done`)
};

// Writes what is chosen. A profile that is not ready-made is never overwritten (it is listed in `kept`), and
// neither is a guide or skin the user edited: when the app ships something new for it, that is saved beside it as
// "name (version).ext" (listed in `beside`).
// Notes what it did in the install record.
Report install(const SetupPaths& p, const std::string& xplaneDir, const InstallChoice& choice);

int bundledProfileCount(const SetupPaths& p);

struct InstallRecord {
    InstallChoice chosen{false, false, false};   // what was ticked the last time
    std::vector<std::string> xplanes, files;     // every X-Plane folder and file ever written
    std::map<std::string, std::string> sums;     // guides and skins: SHA-256 of the shipped file last handled there
};
bool readRecord(const SetupPaths& p, InstallRecord& out);   // false: setup never finished

// True when setup never finished, or something that was chosen is missing or older than the app's copy.
bool setupNeeded(const SetupPaths& p, const std::string& xplaneDir);

struct UninstallPlan {
    std::vector<std::string> remove;       // always removed (files)
    std::vector<std::string> custom;       // the user's setup: kept, or moved to the Trash by the app
    std::vector<std::string> unknown;      // left alone
    std::vector<std::string> folders;      // removed afterwards when empty, deepest first
    std::vector<std::string> missing;      // recorded X-Plane folders that are not there
    std::vector<std::string> unreadable;   // folders that could not be looked into
    std::vector<std::string> record;       // the install record: removed last, and only when all else went well
};
// What taking everything out would do, for the X-Plane folders found now and the recorded ones. Changes nothing.
UninstallPlan planUninstall(const SetupPaths& p, const std::vector<std::string>& foundXPlanes);
Report removeFiles(const UninstallPlan& plan);   // the `remove` list; unreadable folders count as failed
// Only after everything else went well: until then a second run still knows every folder that was used.
Report removeRecord(const UninstallPlan& plan);
void pruneFolders(const UninstallPlan& plan);

}  // namespace x52
