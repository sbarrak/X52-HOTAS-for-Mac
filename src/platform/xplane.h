// Finding X-Plane 12 on this computer and putting the plugin into it. No X-Plane code, so it can be tested against a
// made-up home folder. src/mac/xplane.cpp and src/win/xplane.cpp: where each system keeps X-Plane differs.
#pragma once
#include <string>
#include <vector>

namespace x52 {

// The plugin's folder for this system inside <X-Plane>/Resources/plugins/X52Pro.
#ifdef _WIN32
constexpr const char* kPluginArch = "win_x64";
#else
constexpr const char* kPluginArch = "mac_x64";
#endif

struct SearchRoots {
    std::string home;                          // the user's home folder
#ifdef _WIN32
    std::string applications = "C:/Program Files";
    std::string volumes;                       // "": every drive (C:, D:, ...); else a folder whose subfolders stand in
#else
    std::string applications = "/Applications";
    std::string volumes = "/Volumes";          // other disks
#endif
};

// A folder is an X-Plane install if it has Resources/plugins.
bool isXPlaneDir(const std::string& dir);

// Every X-Plane 12 install found, best first, no repeats, no trailing slash. Looks at:
// the install list X-Plane itself keeps (~/Library/Preferences/x-plane_install_12.txt),
// Steam's library list, and the usual places (Applications, home, Desktop, other disks).
std::vector<std::string> findXPlane(const SearchRoots& roots);

enum class PluginState { NotInstalled, Outdated, UpToDate };

// Compares the installed X52Pro.xpl with the copy bundled in the app.
PluginState pluginState(const std::string& xplaneDir, const std::string& bundledXpl);

// Copies the bundled plugin into <xplane>/Resources/plugins/X52Pro/<kPluginArch>, swapping the
// file in so a running X-Plane is not disturbed. False and a message on failure.
bool installPlugin(const std::string& xplaneDir, const std::string& bundledXpl, std::string* error);

}  // namespace x52
