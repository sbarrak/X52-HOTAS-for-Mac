#include "search.h"

#include <algorithm>
#include <cctype>
#include <map>

#include "pageview.h"

namespace x52 {

namespace {

// The app's tabs, by the numbers the app gives them, in the order it shows them.
struct Tab { int number; const char* title; const char* words; };
const Tab kTabs[] = {
    {6, "Buttons", "actions commands keys assign program import"},
    {0, "Lights", "led colours colors"},
    {1, "Live lights", "rules simulator dataref led"},
    {2, "Alarms", "warning blink flash"},
    {3, "Screen & clock", "clock time gmt zulu date mfd"},
    {8, "Pages", "screen mfd order wheel editor"},
    {5, "Master & brightness", "dim avionics power off"},
    {7, "Axes", "stick twist throttle dials slider curve"},
    {4, "Test", "try write lcd screen"},
    {9, "Skins", "theme look appearance layout colour color style glass dark"},
};
const char* tabTitle(int number) {
    for (const Tab& t : kTabs)
        if (t.number == number) return t.title;
    return "";
}
bool basicHides(int tab) { return tab == 1 || tab == 5 || tab == 8; }

struct Setting { const char* title; int tab; const char* place; bool advanced; const char* words; };
const Setting kSettings[] = {
    {"Pinkie colours", 0, "", false, "pinkie held released shift"},
    {"Copy colours to all modes", 0, "", false, "mode"},
    {"Light brightness", 0, "lights.brightness", false, "dim led"},
    {"Screen brightness", 3, "screen.brightness", false, "dim mfd lcd"},
    {"Clocks and time zones", 3, "screen.clocks", false, "clock gmt local 12 hour offset"},
    {"Date order", 3, "screen.date", false, "day month year"},
    {"Mode names", 3, "screen.names", false, "banner dial show"},
    {"Latched clutch", 3, "screen.clutch", true, "safe mode"},
    {"Fast turns of the right wheel", 3, "screen.wheel", true, "jump acceleration heading altitude"},
    {"Radio screens", 8, "", true, "com nav adf classic side by side"},
    {"Screen master switch", 5, "master.screen", true, "avionics battery off"},
    {"Lights master switch", 5, "master.lights", true, "avionics battery dark"},
    {"Screen brightness follows a dataref", 5, "master.bright.screen", true, "panel light dial"},
    {"Light brightness follows a dataref", 5, "master.bright.lights", true, "panel light dial"},
    {"The plugin drives the stick and twist", 7, "axes.drive", false, "override"},
    {"The plugin drives the throttle", 7, "axes.drive", false, "autothrottle power levers"},
    {"Dead zone, expo and invert", 7, "axes.curves", false, "response curve sensitivity reverse axis"},
    {"Smoothing and damping", 7, "axes.handling", true, "stick handling jitter"},
    {"Calibrate the stick", 7, "axes.calibration", false, "centre edges reset calibration"},
    {"Rotary dials", 7, "axes.dials", false, "speed brake zoom prop mixture trim cowl carb heat invert"},
    {"Dial steadiness and range", 7, "axes.dials", true, "steady from to"},
    {"Zoom strength and scroll wheel zoom", 7, "axes.wheel", true, "notch steps"},
    {"Slider and flaps", 7, "axes.slider", false, "invert flaps"},
    {"Every control the stick reports", 7, "axes.controls", true, "raw values moving pov nub"},
    {"Write on the stick's screen", 4, "", false, "text lines"},
    {"Try the alarms", 4, "", false, "show on stick"},
};

struct ActionEntry { const char* name; const char* title; const char* detail; const char* words; };
const ActionEntry kActions[] = {
    {"calibrate", "Calibrate stick...", "A guided window, about half a minute", "axes centre"},
    {"pages", "Open pages editor...", "The stick's screen pages, in their own window", "screen editor"},
    {"demo", "Demo", "A short show on the stick, or stop it", "lights show"},
    {"plugin", "Plugin on or off", "Off: X-Plane's own joystick settings are in charge", "switch enable disable"},
    {"view", "Basic or Advanced view", "How much the window shows", "switch"},
    {"import", "Import what X-Plane has...", "Its joystick buttons, into a new profile", "buttons joystick"},
    {"new_blank", "New blank profile...", "Starts from scratch", "profile create"},
    {"save_as", "Save as new profile...", "A copy under a name of your own", "profile duplicate"},
    {"delete", "Delete this profile...", "Undo delete brings it back", "remove profile"},
    {"export", "Export Current Template...", "The manual of this profile, as a Word file", "manual word map"},
    {"template_copy", "Save a Built-In Template Blank Copy...", "To make a template of your own from", "manual word"},
    {"template_choose", "Choose Custom Template...", "Your own Word template", "manual word"},
    {"guides", "Open guides", "The manual and the button maps", "help documents"},
    {"folder", "X-Plane folder...", "Choose the X-Plane 12 folder", "path"},
    {"setup", "Setup...", "Install the plugin, profiles and guides", "install"},
    {"updates", "Check for updates...", "Ask for a newer release", "version"},
    {"about", "About X52 Pro", "Version and credits", "info"},
};

// Lower case words: runs of letters and digits (bytes above ASCII count as letters).
std::vector<std::string> wordsOf(const std::string& s) {
    std::vector<std::string> out;
    std::string word;
    for (unsigned char c : s) {
        if (c >= 128 || isalnum(c)) {
            word += (char)tolower(c);
        } else if (!word.empty()) {
            out.push_back(word);
            word.clear();
        }
    }
    if (!word.empty()) out.push_back(word);
    return out;
}

std::string profileTitle(const std::string& key) {
    if (key == "default") return "Default (all aircraft)";
    return key.compare(0, 9, "aircraft-") == 0 ? key.substr(9) : key;
}

std::string conditionWords(const Trigger& t) {
    return t.dataref + " " + (t.hasSecond() ? t.second.dataref : "") + " " + (t.hasThird() ? t.third.dataref : "");
}

}  // namespace

std::vector<SearchItem> searchItems(const Profile& p, const std::string& key, const std::vector<std::string>& profiles,
                                    int layer) {
    std::vector<SearchItem> out;
    auto add = [&](const std::string& group, const std::string& title, const std::string& detail, const std::string& words,
                   const std::string& target, bool advanced) {
        out.push_back({group, title, detail, words, target, advanced});
    };

    for (const Tab& t : kTabs)
        add("Go to", t.title, "Tab", t.words, "tab:" + std::to_string(t.number), basicHides(t.number));

    // The layer being programmed first, with every button; then what the other layers program.
    if (layer < 0 || layer >= kLayerCount) layer = 0;
    std::vector<int> layers{layer};
    for (int l = 0; l < kLayerCount; ++l)
        if (l != layer) layers.push_back(l);
    for (int l : layers)
        for (int b = 1; b <= kMaxButton; ++b) {
            if (p.isReserved(b)) continue;
            const Binding* x = p.exact(b, l);
            bool programmed = x && !x->empty();
            if (l != layer && !programmed) continue;
            std::string detail = "Button " + std::to_string(b) + ", " + layerName(l), words = "button";
            if (programmed) {
                const std::string& name = !x->label.empty() ? x->label : x->holdLabel;
                if (!name.empty()) detail += ": " + name;
                words += " " + x->label + " " + x->holdLabel + " " + actionToText(x->press) + " " + actionToText(x->hold) +
                         " " + actionToText(x->release);
            }
            add("Buttons", buttonName(b), detail, words, "button:" + std::to_string(b) + ":" + std::to_string(l), false);
        }

    for (int led = 0; led < kLedCount; ++led)
        add("Lights", ledTitle(led), "Its colour in each mode", "light led colour color", "tab:0", false);

    for (size_t i = 0; i < p.rules.size(); ++i) {
        const LightRule& r = p.rules[i];
        add("Live lights", ledTitle(r.led), r.dataref.empty() ? "No dataref yet" : r.dataref, "rule live " + conditionWords(r),
            "rule:" + std::to_string(i), true);
    }
    for (size_t i = 0; i < p.alarms.size(); ++i) {
        const Alarm& a = p.alarms[i];
        add("Alarms", a.name.empty() ? "Unnamed alarm" : a.name, std::string(ledTitle(a.led)) + ", " + effectName(a.effect),
            "alarm warning " + conditionWords(a), "alarm:" + std::to_string(i), false);
    }

    // Screen pages: the built-in ones, then yours (the ones inside other pages too), with what their rows show.
    for (const WheelEntry& e : wheelEntries(p, 0))
        if (!e.token.empty() && e.token[0] != '@')
            add("Screen pages", pageName(e.page, p.radioSide), "Built-in page", std::string("screen ") + e.token,
                "page:#" + e.token, true);
    for (const UserPage& page : p.pages.pages) {
        std::string words = "screen";
        for (const PageRow& r : page.rows) words += " " + r.text + " " + r.dataref;
        int parent = p.pages.find(page.parent);
        add("Screen pages", page.title.empty() ? page.id : page.title,
            parent >= 0 ? "Inside " + p.pages.pages[parent].title : "Your page", words, "page:" + page.id, true);
    }

    for (const Setting& s : kSettings) {
        std::string target = "tab:" + std::to_string(s.tab) + (*s.place ? std::string(":") + s.place : "");
        add("Settings", s.title, tabTitle(s.tab), std::string("setting ") + s.words, target, s.advanced || basicHides(s.tab));
    }

    bool deletable = key != "default" && !p.standard;
    for (const ActionEntry& a : kActions) {
        if (std::string(a.name) == "delete" && !deletable) continue;
        add("Actions", a.title, a.detail, a.words, std::string("action:") + a.name, false);
    }

    for (const std::string& k : profiles)
        if (k != key) add("Profiles", profileTitle(k), "Switch to this profile", "profile " + k, "profile:" + k, false);
    return out;
}

std::vector<int> searchFind(const std::vector<SearchItem>& items, const std::string& query) {
    std::vector<std::string> typed = wordsOf(query);
    std::vector<int> found;
    if (typed.empty()) {
        for (size_t i = 0; i < items.size(); ++i)
            if (items[i].group == "Go to" || items[i].group == "Actions") found.push_back((int)i);
        return found;
    }
    auto startsOne = [](const std::string& w, const std::vector<std::string>& in) {
        for (const std::string& s : in)
            if (s.compare(0, w.size(), w) == 0) return true;
        return false;
    };
    typedef std::pair<int, int> Rank;   // (0 matched in the title, 1 elsewhere; place in the list)
    std::vector<Rank> ranked;
    std::map<std::string, Rank> best;   // each group's best match
    for (size_t i = 0; i < items.size(); ++i) {
        std::vector<std::string> title = wordsOf(items[i].title);
        std::vector<std::string> all = wordsOf(items[i].title + " " + items[i].detail + " " + items[i].words);
        bool match = true, inTitle = true;
        for (const std::string& w : typed) {
            match = match && startsOne(w, all);
            inTitle = inTitle && startsOne(w, title);
        }
        if (!match) continue;
        Rank r(inTitle ? 0 : 1, (int)i);
        ranked.push_back(r);
        auto it = best.find(items[i].group);
        if (it == best.end() || r < it->second) best[items[i].group] = r;
    }
    std::sort(ranked.begin(), ranked.end(), [&](const Rank& a, const Rank& b) {
        const Rank &ga = best[items[a.second].group], &gb = best[items[b.second].group];
        return ga != gb ? ga < gb : a < b;
    });
    for (const Rank& r : ranked) found.push_back(r.second);
    return found;
}

}  // namespace x52
