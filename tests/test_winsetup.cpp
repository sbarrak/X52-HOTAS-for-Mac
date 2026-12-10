// Windows only: finding X-Plane where Windows keeps it, putting the plugin in, and taking it out again, against a
// made-up home folder and made-up drives. (The Mac's are tests/test_xplane.cpp and tests/test_setup.cpp.)
#include <algorithm>
#include <filesystem>
#include <fstream>
#include <iterator>

#include "check.h"
#include "../src/core/paths.h"
#include "../src/platform/setup.h"
#include "../src/platform/xplane.h"

using namespace x52;
namespace fs = std::filesystem;

namespace {

struct World {
    std::string d, home, apps, disks;
    World() {
        d = utf8(fs::temp_directory_path()) + "/x52-winsetup-" + std::to_string(GetCurrentProcessId()) + "-" +
            std::to_string(counter()++);
        std::replace(d.begin(), d.end(), '\\', '/');
        home = d + "/Users/S\xc3\xa9rgio";   // an accent: paths are UTF-8 and must reach Windows as such
        apps = d + "/Program Files";
        disks = d + "/drives";
        fs::create_directories(fsPath(home));
    }
    ~World() {
        std::error_code ec;
        fs::remove_all(fsPath(d), ec);
    }
    static int& counter() {
        static int n = 0;
        return n;
    }
    SearchRoots roots() const {
        SearchRoots r;
        r.home = home;
        r.applications = apps;
        r.volumes = disks;
        return r;
    }
    // An X-Plane 12 folder: one with Resources/plugins.
    std::string xplane(const std::string& at) const {
        fs::create_directories(fsPath(at + "/Resources/plugins"));
        return at;
    }
};

void put(const std::string& path, const std::string& text) {
    fs::create_directories(fsPath(path).parent_path());
    std::ofstream(fsPath(path), std::ios::binary) << text;
}
std::string get(const std::string& path) {
    std::ifstream f(fsPath(path), std::ios::binary);
    return std::string(std::istreambuf_iterator<char>(f), std::istreambuf_iterator<char>());
}
bool there(const std::string& path) { return fileExists(path); }

}  // namespace

TEST(finds_xplane_from_its_own_install_list_with_backslashes) {
    World w;
    std::string xp = w.xplane(w.d + "/Games/X-Plane 12");
    std::string winPath = xp;
    std::replace(winPath.begin(), winPath.end(), '/', '\\');
    put(w.home + "/AppData/Local/x-plane_install_12.txt", winPath + "\\\r\n");
    std::vector<std::string> found = findXPlane(w.roots());
    CHECK_EQ(found.size(), (size_t)1);
    if (!found.empty()) CHECK_EQ(found[0], xp);
}

TEST(finds_xplane_in_a_steam_library_on_another_drive) {
    World w;
    std::string lib = w.d + "/drives/E/SteamLibrary";
    std::string xp = w.xplane(lib + "/steamapps/common/X-Plane 12");
    std::string doubled;
    for (char c : lib) doubled += c == '/' ? std::string("\\\\") : std::string(1, c);
    put(w.apps + " (x86)/Steam/steamapps/libraryfolders.vdf",
        "\"libraryfolders\"\n{\n\t\"0\"\n\t{\n\t\t\"path\"\t\t\"" + doubled + "\"\n\t}\n}\n");
    std::vector<std::string> found = findXPlane(w.roots());
    CHECK_EQ(found.size(), (size_t)1);
    if (!found.empty()) CHECK_EQ(found[0], xp);
}

TEST(finds_xplane_at_the_top_of_a_drive_once_whatever_the_case) {
    World w;
    std::string xp = w.xplane(w.d + "/drives/D/X-Plane 12");
    std::string upper = xp;
    for (char& c : upper) c = (char)toupper((unsigned char)c);
    put(w.home + "/AppData/Local/x-plane_install_12.txt", upper + "\n");
    CHECK_EQ(findXPlane(w.roots()).size(), (size_t)1);   // the list's spelling and the drive's are one install
}

TEST(installs_the_plugin_into_win_x64_and_replaces_an_old_one) {
    World w;
    std::string xp = w.xplane(w.d + "/X-Plane 12");
    std::string bundled = w.d + "/app/X52Pro.xpl";
    put(bundled, "new plugin");
    CHECK(pluginState(xp, bundled) == PluginState::NotInstalled);
    std::string error;
    CHECK(installPlugin(xp, bundled, &error));
    const std::string target = xp + "/Resources/plugins/X52Pro/win_x64/X52Pro.xpl";
    CHECK_EQ(get(target), std::string("new plugin"));
    CHECK(pluginState(xp, bundled) == PluginState::UpToDate);

    put(bundled, "newer plugin");
    CHECK(pluginState(xp, bundled) == PluginState::Outdated);
    CHECK(installPlugin(xp, bundled, &error));
    CHECK_EQ(get(target), std::string("newer plugin"));
    CHECK(!there(target + ".new"));
}

// X-Plane running keeps the plugin open; Windows will not overwrite it but lets it be renamed aside.
TEST(installs_over_a_plugin_that_is_open) {
    World w;
    std::string xp = w.xplane(w.d + "/X-Plane 12");
    std::string bundled = w.d + "/app/X52Pro.xpl";
    put(bundled, "newer plugin");
    const std::string target = xp + "/Resources/plugins/X52Pro/win_x64/X52Pro.xpl";
    put(target, "loaded plugin");
    // Open as a loaded DLL is: others may read and rename it (FILE_SHARE_DELETE), not write over it.
    HANDLE h = CreateFileW(widen(target).c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_DELETE, nullptr, OPEN_EXISTING,
                           FILE_ATTRIBUTE_NORMAL, nullptr);
    CHECK(h != INVALID_HANDLE_VALUE);
    std::string error;
    CHECK(installPlugin(xp, bundled, &error));
    CloseHandle(h);
    CHECK_EQ(get(target), std::string("newer plugin"));
    CHECK_EQ(get(target + ".old"), std::string("loaded plugin"));
    CHECK(installPlugin(xp, bundled, &error));   // the next install clears the old copy away
    CHECK(!there(target + ".old"));
}

TEST(setup_installs_and_uninstall_takes_it_all_out) {
    World w;
    std::string xp = w.xplane(w.d + "/X-Plane 12");
    SetupPaths p{w.home, w.d + "/app"};
    put(p.resources + "/X52Pro.xpl", "plugin");
    put(p.resources + "/guides/Manual.pdf", "manual");
    put(p.resources + "/guides/737 map.pdf", "map");

    CHECK_EQ(supportDir(p), w.home + "/AppData/Roaming/X52Pro");
    CHECK(setupNeeded(p, xp));
    Report r = install(p, xp, {true, false, true});
    CHECK(r.failed.empty());
    CHECK(there(xp + "/Resources/plugins/X52Pro/win_x64/X52Pro.xpl"));
    CHECK_EQ(get(w.home + "/Documents/X52 Pro/Manual/Manual.pdf"), std::string("manual"));
    CHECK_EQ(get(w.home + "/Documents/X52 Pro/Aircraft Guides/737 map.pdf"), std::string("map"));
    CHECK(!setupNeeded(p, xp));

    UninstallPlan plan = planUninstall(p, {xp});
    CHECK(plan.unknown.empty());
    CHECK(removeFiles(plan).failed.empty());
    CHECK(removeRecord(plan).failed.empty());
    pruneFolders(plan);
    CHECK(!there(xp + "/Resources/plugins/X52Pro"));
    CHECK(!there(w.home + "/Documents/X52 Pro"));
    CHECK(!there(supportDir(p) + "/install-record.txt"));
    CHECK(there(xp + "/Resources/plugins"));   // X-Plane's own folder stays
}

int main() { return runAllTests(); }
