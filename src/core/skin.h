// Skins: how the app's window looks. A skin is a folder with a skin.txt (and optionally pictures). It picks one of
// the layouts the app has, and colours; it holds no code and cannot remove anything from the window. Pure C++.
#pragma once
#include <string>
#include <vector>

namespace x52 {

struct Skin {
    std::string folder;                // the folder's name, which identifies the skin; "Classic" is always there
    std::string name, layout = "classic", appearance = "auto";
    std::string accent;                // "#RRGGBB", or "" for the Mac's accent colour
    int order = 100;
    std::string seeThrough;            // "glass" or "frost": the desktop shows through (glass layout only); "": solid
    std::string theme;                 // "military": camouflage and a head-up display (glass layout only); "": none
    std::string error;                 // why it cannot be used ("" when it can)
};

// The layouts this app can draw.
bool knownLayout(const std::string& layout);

// Reads a skin.txt. A skin that cannot be used comes back with `error` set.
Skin parseSkin(const std::string& folder, const std::string& text);

// Every skin in `dir` (one folder each), by order then name, Classic last. Classic is built in and added when no
// usable file gives it. Broken skins are included, with their error, so the app can say why they are not offered.
std::vector<Skin> listSkins(const std::string& dir);

// The skins this Mac can draw: Apple's glass needs macOS 26, so without it those skins are left out.
std::vector<Skin> offeredSkins(std::vector<Skin> all, bool glassAvailable);

// How see-through a see-through skin is, in percent: 30 until chosen (`saved` negative), never above 70.
int seeThroughPercent(int saved);

// The skin to open with: the saved one; without one, Glass Cockpit for a new user and Classic for anyone who used
// the app before, whose window so stays as it was.
std::string firstSkin(const std::string& saved, bool usedBefore);

}  // namespace x52
