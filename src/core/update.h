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

// Whether the app found inside a downloaded release may replace this one: the same app (bundle identifier), the
// version the release names, and newer than the running one. So an old release can never be passed off as new.
bool acceptableUpdate(const std::string& current, const std::string& tag, const std::string& myId,
                      const std::string& bundleId, const std::string& bundleVersion);

// A short description of a release for the new-version window: the first sentence of its notes (the GitHub release
// body, Markdown). Headings, quotes and empty lines are skipped; a list marker, links, bold, italics and code marks
// are removed; at most `maxChars` characters, cut at a word with "...". Empty when the notes have nothing to say.
std::string releaseSummary(const std::string& notes, size_t maxChars = 160);

// The address that opens a new issue on GitHub, for a bug report or feedback, with the two versions written in and
// nothing else about the person or the Mac. Nothing is sent until the person submits the page.
std::string feedbackUrl(const std::string& app, const std::string& macos);   // a system name starting "Windows" is given as it is

}  // namespace x52
