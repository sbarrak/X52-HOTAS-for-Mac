// Update check, the part that needs no network: comparing version numbers. The app fetches the
// latest release from GitHub and asks here whether it is newer than the running version. Pure C++.
#pragma once
#include <ctime>
#include <string>

namespace x52 {

// "1.2.3", "v1.2.3" or "1.2" (a missing part is 0). Anything after the numbers ("-beta") is ignored.
// False when there is no number at all ("dev", "").
bool parseVersion(const std::string& text, int out[3]);

// True when `latest` is a higher x.y.z than `current` (every number counts, the third too). False when it is
// equal or lower, or when either version cannot be read (a development build never says an update is waiting).
bool isNewerVersion(const std::string& current, const std::string& latest);

// True when `now` is on another local calendar day than `last`, or `last` is 0 (never). The app asks for a new
// release once a day, and shows the new-version window at most once a day.
bool onNewDay(std::time_t last, std::time_t now);

// The address that opens a new issue on GitHub, for a bug report or feedback, with the two versions written in and
// nothing else about the person or the Mac. Nothing is sent until the person submits the page.
std::string feedbackUrl(const std::string& app, const std::string& macos);

}  // namespace x52
