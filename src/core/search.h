// The app's search: everything that can be found in the app for the profile in use, and which of it a typed text
// matches. The app shows the results and goes where one points. Reads the profile only. Pure C++.
#pragma once
#include <string>
#include <vector>

#include "profile.h"

namespace x52 {

struct SearchItem {
    std::string group;    // "Go to", "Buttons", "Lights", "Live lights", "Alarms", "Screen pages", "Settings",
                          // "Actions", "Profiles"
    std::string title;
    std::string detail;   // one line under or beside the title
    std::string words;    // more text it can be found by
    // Where it leads: "tab:<tab>" or "tab:<tab>:<place>", "button:<button>:<layer>", "rule:<index>",
    // "alarm:<index>", "page:<id, or #key for a built-in page>", "action:<name>", "profile:<key>".
    std::string target;
    bool advanced = false;   // the Basic view hides it
};

// Everything findable. `key` is the profile in use, `profiles` every profile there is, `layer` the layer being
// programmed (its buttons come first; the other layers list only the buttons programmed in them).
std::vector<SearchItem> searchItems(const Profile& p, const std::string& key, const std::vector<std::string>& profiles,
                                    int layer);

// The items a typed text finds, as indices into `items`. Every typed word must start a word of the item. Matches in
// the title come first, and the groups holding the best matches lead; items of a group stay together. Nothing typed:
// the "Go to" and "Actions" groups.
std::vector<int> searchFind(const std::vector<SearchItem>& items, const std::string& query);

}  // namespace x52
