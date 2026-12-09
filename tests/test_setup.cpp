// Installing and removing everything, against a made-up home folder and X-Plane.
#include <fcntl.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <unistd.h>

#include <algorithm>
#include <cstdlib>
#include <fstream>
#include <sstream>

#include "check.h"
#include "../src/platform/setup.h"

using namespace x52;

static std::string root;
static void mk(const std::string& p) {
    for (size_t i = 1; i <= p.size(); ++i)
        if (i == p.size() || p[i] == '/') mkdir(p.substr(0, i).c_str(), 0755);
}
static void put(const std::string& path, const std::string& text) {
    mk(path.substr(0, path.rfind('/')));
    std::ofstream(path, std::ios::binary) << text;
}
static std::string get(const std::string& path) {
    std::ifstream f(path, std::ios::binary);
    std::stringstream ss;
    ss << f.rdbuf();
    return ss.str();
}
static bool there(const std::string& path) {
    struct stat st;
    return lstat(path.c_str(), &st) == 0;
}
static bool has(const std::vector<std::string>& v, const std::string& s) { return std::find(v.begin(), v.end(), s) != v.end(); }
static std::string ready(const char* mark) { return std::string("x52pro-profile 3\nstandard = 1\n# ") + mark + "\n"; }
static std::string mine(const char* mark) { return std::string("x52pro-profile 3\n# ") + mark + "\n"; }

// A Mac with an X-Plane in it and the app's resources: plugin, two ready-made profiles, two guides.
struct World {
    std::string d, xp, prof, guides, maps, manual, skins;
    SetupPaths p;
    World(const char* name, const std::string& xplaneName = "X-Plane 12") {
        d = root + "/" + name;
        xp = d + "/" + xplaneName;
        mk(xp + "/Resources/plugins");
        mk(xp + "/Output/preferences");
        mk(d + "/home");
        p = {d + "/home", d + "/res"};
        put(p.resources + "/X52Pro.xpl", "plugin one");
        put(p.resources + "/profiles/default.x52", ready("default one"));
        put(p.resources + "/profiles/aircraft-b738.x52", ready("737 one"));
        put(p.resources + "/guides/Manual.docx", "manual");
        put(p.resources + "/guides/737 map.pdf", "map");
        put(p.resources + "/skins/Classic/skin.txt", "classic");
        put(p.resources + "/skins/Glass Cockpit/skin.txt", "glass");
        prof = profilesDir(p, xp);
        guides = guidesDir(p);
        maps = guides + "/Aircraft Guides";
        manual = guides + "/Manual";
        skins = guides + "/Skins";
    }
    std::string xpl() const { return xp + "/Resources/plugins/X52Pro/mac_x64/X52Pro.xpl"; }
};

TEST(fresh_install_writes_plugin_profiles_and_guides) {
    World w("fresh");
    CHECK(setupNeeded(w.p, w.xp));
    Report r = install(w.p, w.xp, InstallChoice{});
    CHECK(r.failed.empty());
    CHECK(r.kept.empty());
    CHECK_EQ(get(w.xpl()), std::string("plugin one"));
    CHECK_EQ(w.prof, w.xp + "/Output/preferences/X52Pro");
    CHECK_EQ(get(w.prof + "/default.x52"), ready("default one"));
    CHECK_EQ(get(w.maps + "/737 map.pdf"), std::string("map"));
    CHECK_EQ(w.guides, w.d + "/home/Documents/X52 Pro");
    InstallRecord rec;
    CHECK(readRecord(w.p, rec));
    CHECK(has(rec.xplanes, w.xp));
    CHECK(has(rec.files, w.prof + "/default.x52"));
    CHECK(has(rec.files, w.manual + "/Manual.docx"));
    CHECK(has(rec.files, w.xpl()));
    CHECK(!setupNeeded(w.p, w.xp));
}

TEST(a_users_profile_with_a_ready_made_name_is_kept) {
    World w("userfile");
    put(w.prof + "/default.x52", mine("hands off"));
    Report r = install(w.p, w.xp, InstallChoice{});
    CHECK_EQ(get(w.prof + "/default.x52"), mine("hands off"));
    CHECK(has(r.kept, w.prof + "/default.x52"));
    CHECK(r.failed.empty());
    InstallRecord rec;
    CHECK(readRecord(w.p, rec));
    CHECK(!has(rec.files, w.prof + "/default.x52"));
    CHECK(!setupNeeded(w.p, w.xp));
}

TEST(an_older_ready_made_profile_is_updated) {
    World w("update");
    install(w.p, w.xp, InstallChoice{});
    put(w.p.resources + "/profiles/default.x52", ready("default two"));
    CHECK(setupNeeded(w.p, w.xp));
    Report r = install(w.p, w.xp, InstallChoice{});
    CHECK(r.failed.empty());
    CHECK_EQ(get(w.prof + "/default.x52"), ready("default two"));
    CHECK(!setupNeeded(w.p, w.xp));
}

TEST(a_newer_plugin_or_guide_asks_for_setup) {
    World w("newer");
    install(w.p, w.xp, InstallChoice{});
    put(w.p.resources + "/X52Pro.xpl", "plugin two");
    CHECK(setupNeeded(w.p, w.xp));
    install(w.p, w.xp, InstallChoice{});
    put(w.p.resources + "/guides/Manual.docx", "manual two");
    CHECK(setupNeeded(w.p, w.xp));
}

TEST(only_ready_made_files_count_as_bundled_profiles) {
    World w("bundled");
    put(w.p.resources + "/profiles/someone.x52", mine("not ready-made"));
    CHECK_EQ(bundledProfileCount(w.p), 2);
    install(w.p, w.xp, InstallChoice{});
    CHECK(!there(w.prof + "/someone.x52"));
}

TEST(unticked_items_are_not_written_or_nagged_about) {
    World w("unticked");
    Report r = install(w.p, w.xp, InstallChoice{true, false, false});
    CHECK(r.failed.empty());
    CHECK(there(w.xpl()));
    CHECK(!there(w.prof));
    CHECK(!there(w.guides));
    CHECK(!setupNeeded(w.p, w.xp));
}

TEST(a_folder_that_cannot_be_written_fails_alone) {
    World w("readonly");
    chmod((w.xp + "/Output/preferences").c_str(), 0555);
    Report r = install(w.p, w.xp, InstallChoice{});
    chmod((w.xp + "/Output/preferences").c_str(), 0755);
    CHECK(!r.failed.empty());
    CHECK(there(w.xpl()));
    CHECK(there(w.manual + "/Manual.docx"));
    CHECK(!there(w.prof));
    CHECK(setupNeeded(w.p, w.xp));
}

TEST(guides_install_without_x_plane) {
    World w("noxp");
    Report r = install(w.p, "", InstallChoice{});
    CHECK_EQ((int)r.failed.size(), 2);   // plugin and profiles
    CHECK(there(w.manual + "/Manual.docx"));
    CHECK(!there(supportDir(w.p) + "/default.x52"));
}

TEST(odd_paths_survive_the_record) {
    World w("odd", "V\xc3\xb4os de teste/X-Plane 12");
    install(w.p, w.xp + "/", InstallChoice{});
    InstallRecord rec;
    CHECK(readRecord(w.p, rec));
    CHECK_EQ((int)rec.xplanes.size(), 1);
    CHECK_EQ(rec.xplanes[0], w.xp);
    install(w.p, w.xp, InstallChoice{});   // a second install adds nothing twice
    CHECK(readRecord(w.p, rec));
    CHECK_EQ((int)rec.xplanes.size(), 1);
    CHECK_EQ((int)std::count(rec.files.begin(), rec.files.end(), w.xpl()), 1);
}

static UninstallPlan installedPlan(const World& w) { return planUninstall(w.p, {w.xp}); }
static Report removeAll(const UninstallPlan& plan) {
    Report r = removeFiles(plan);
    if (r.failed.empty()) r = removeRecord(plan);
    pruneFolders(plan);
    return r;
}

TEST(uninstall_removes_what_was_installed) {
    World w("gone");
    install(w.p, w.xp, InstallChoice{});
    put(w.prof + "/.plugin-active", "");
    put(w.prof + "/xplane-map.txt", "x");
    put(w.prof + "/xplane-aircraft.txt", "x");
    put(w.prof + "/plugin-off", "x");
    put(w.prof + "/in-use.txt", "default\n");
    put(w.prof + "/default.x52.tmp", "x");
    put(w.guides + "/.DS_Store", "x");
    put(w.p.home + "/Library/Caches/serbar.x52pro.app/a/b", "x");
    put(w.p.home + "/Library/HTTPStorages/serbar.x52pro.app.binarycookies", "x");
    put(w.p.home + "/Library/Saved Application State/serbar.x52pro.app.savedState/s", "x");
    put(w.p.home + "/Library/Caches/other.app/keep", "x");
    UninstallPlan plan = installedPlan(w);
    CHECK(plan.custom.empty());
    CHECK(plan.unknown.empty());
    Report r = removeAll(plan);
    CHECK(r.failed.empty());
    CHECK(!there(w.xp + "/Resources/plugins/X52Pro"));
    CHECK(there(w.xp + "/Resources/plugins"));
    CHECK(!there(w.prof));
    CHECK(there(w.xp + "/Output/preferences"));
    CHECK(!there(w.guides));
    CHECK(!there(supportDir(w.p)));
    CHECK(!there(w.p.home + "/Library/Caches/serbar.x52pro.app"));
    CHECK(!there(w.p.home + "/Library/HTTPStorages/serbar.x52pro.app.binarycookies"));
    CHECK(!there(w.p.home + "/Library/Saved Application State/serbar.x52pro.app.savedState"));
    CHECK(there(w.p.home + "/Library/Caches/other.app/keep"));
}

TEST(custom_setup_is_listed_apart_and_not_removed) {
    World w("custom");
    install(w.p, w.xp, InstallChoice{});
    const std::vector<std::string> own = {w.prof + "/My 737.x52", w.prof + "/old.x52.deleted", w.prof + "/profile-choices.txt",
                                          w.prof + "/stick-calibration.txt", supportDir(w.p) + "/home made.x52"};
    for (const std::string& f : own) put(f, mine("keep me"));
    UninstallPlan plan = installedPlan(w);
    for (const std::string& f : own) CHECK(has(plan.custom, f));
    CHECK_EQ((int)plan.custom.size(), (int)own.size());
    removeAll(plan);
    for (const std::string& f : own) CHECK(there(f));
    CHECK(!there(w.prof + "/default.x52"));
}

TEST(a_users_file_with_a_ready_made_name_survives_uninstall) {
    World w("userkeeps");
    put(w.prof + "/default.x52", mine("hands off"));
    install(w.p, w.xp, InstallChoice{});
    UninstallPlan plan = installedPlan(w);
    CHECK(has(plan.custom, w.prof + "/default.x52"));
    removeAll(plan);
    CHECK_EQ(get(w.prof + "/default.x52"), mine("hands off"));
}

TEST(a_deleted_ready_made_profile_is_removed) {
    World w("deletedready");
    put(w.prof + "/aircraft-old.x52.deleted", ready("old"));
    UninstallPlan plan = installedPlan(w);
    CHECK(has(plan.remove, w.prof + "/aircraft-old.x52.deleted"));
}

TEST(unknown_files_links_and_subfolders_are_left) {
    World w("unknown");
    install(w.p, w.xp, InstallChoice{});
    put(w.d + "/outside/ready.x52", ready("outside"));
    symlink((w.d + "/outside/ready.x52").c_str(), (w.prof + "/link.x52").c_str());
    put(w.prof + "/backup/default.x52", ready("backup"));
    put(w.prof + "/notes.md", "notes");
    put(w.guides + "/my notes.txt", "notes");
    put(w.xp + "/Resources/plugins/X52Pro/readme", "x");
    UninstallPlan plan = installedPlan(w);
    const std::vector<std::string> left = {w.prof + "/link.x52", w.prof + "/backup", w.prof + "/notes.md",
                                           w.guides + "/my notes.txt", w.xp + "/Resources/plugins/X52Pro/readme"};
    for (const std::string& f : left) CHECK(has(plan.unknown, f));
    removeAll(plan);
    for (const std::string& f : left) CHECK(there(f));
    CHECK(there(w.prof + "/backup/default.x52"));
    CHECK(there(w.d + "/outside/ready.x52"));
    CHECK(!there(w.xpl()));
}

TEST(a_linked_profile_folder_is_not_entered) {
    World w("linkdir");
    put(w.d + "/synced/default.x52", ready("synced"));
    symlink((w.d + "/synced").c_str(), w.prof.c_str());
    UninstallPlan plan = installedPlan(w);
    CHECK(has(plan.unknown, w.prof));
    removeAll(plan);
    CHECK(there(w.d + "/synced/default.x52"));
}

TEST(hand_installs_without_a_record_are_found) {
    World w("hand");
    put(w.xpl(), "by hand");
    put(w.prof + "/default.x52", ready("by hand"));
    UninstallPlan plan = installedPlan(w);
    CHECK(has(plan.remove, w.xpl()));
    CHECK(has(plan.remove, w.prof + "/default.x52"));
}

TEST(a_recorded_x_plane_is_covered_even_when_not_found) {
    World w("recorded");
    install(w.p, w.xp, InstallChoice{});
    UninstallPlan plan = planUninstall(w.p, {});
    CHECK(has(plan.remove, w.xpl()));
    CHECK_EQ((int)planUninstall(w.p, {w.xp}).remove.size(), (int)plan.remove.size());   // not listed twice
}

TEST(a_missing_x_plane_folder_is_reported_not_fatal) {
    World w("unplugged");
    install(w.p, w.xp, InstallChoice{});
    rename(w.xp.c_str(), (w.xp + " away").c_str());
    UninstallPlan plan = planUninstall(w.p, {});
    CHECK(has(plan.missing, w.xp));
    CHECK(removeAll(plan).failed.empty());
    CHECK(!there(w.guides));
}

TEST(a_file_that_cannot_be_removed_is_listed_and_the_rest_go) {
    World w("stuck");
    install(w.p, w.xp, InstallChoice{});
    chmod(w.prof.c_str(), 0555);
    Report r = removeAll(installedPlan(w));
    chmod(w.prof.c_str(), 0755);
    CHECK(has(r.failed, w.prof + "/default.x52: Permission denied"));
    CHECK(!there(w.xpl()));
    CHECK(!there(w.guides));
}

TEST(a_folder_that_cannot_be_read_is_a_failure) {
    World w("unreadable");
    install(w.p, w.xp, InstallChoice{});
    chmod(w.guides.c_str(), 0000);
    UninstallPlan plan = installedPlan(w);
    Report r = removeAll(plan);
    chmod(w.guides.c_str(), 0755);
    CHECK(has(plan.unreadable, w.guides));
    CHECK(!r.failed.empty());
}

TEST(a_failed_uninstall_can_be_run_again_for_a_hand_picked_folder) {
    World w("again");
    install(w.p, w.xp, InstallChoice{});
    const std::string mac = w.xp + "/Resources/plugins/X52Pro/mac_x64";
    chmod(mac.c_str(), 0555);
    UninstallPlan first = planUninstall(w.p, {});   // the search does not find this folder
    Report r = removeAll(first);
    chmod(mac.c_str(), 0755);
    CHECK(!r.failed.empty());
    UninstallPlan second = planUninstall(w.p, {});
    CHECK(has(second.remove, w.xpl()));
    CHECK(removeAll(second).failed.empty());
    CHECK(!there(w.xpl()));
    CHECK(!there(supportDir(w.p)));
}

TEST(a_folder_that_cannot_be_listed_is_unreadable_even_when_its_permissions_allow_it) {
    // As when macOS refuses access to Documents: the permissions look fine, opening the folder fails.
    // Here it fails because no file can be opened at all.
    World w("refused");
    install(w.p, w.xp, InstallChoice{});
    rlimit old, none;
    getrlimit(RLIMIT_NOFILE, &old);
    int lowestFree = open("/dev/null", O_RDONLY);
    close(lowestFree);
    none = old;
    none.rlim_cur = (rlim_t)lowestFree;
    setrlimit(RLIMIT_NOFILE, &none);
    UninstallPlan plan = planUninstall(w.p, {w.xp});
    setrlimit(RLIMIT_NOFILE, &old);
    CHECK(has(plan.unreadable, w.guides));
}

TEST(a_link_at_a_profiles_place_is_kept_on_install) {
    World w("linkinstall");
    put(w.d + "/outside/default.x52", ready("linked"));
    mk(w.prof);
    symlink((w.d + "/outside/default.x52").c_str(), (w.prof + "/default.x52").c_str());
    Report r = install(w.p, w.xp, InstallChoice{});
    struct stat st;
    CHECK(lstat((w.prof + "/default.x52").c_str(), &st) == 0 && S_ISLNK(st.st_mode));
    CHECK(has(r.kept, w.prof + "/default.x52"));
    CHECK(!setupNeeded(w.p, w.xp));
}

TEST(one_x_plane_folder_under_two_names_is_planned_once) {
    World w("twice");
    install(w.p, w.xp, InstallChoice{});
    put(w.prof + "/mine.x52", mine("once"));
    symlink(w.xp.c_str(), (w.d + "/alias").c_str());
    UninstallPlan plan = planUninstall(w.p, {w.d + "/alias"});
    CHECK_EQ((int)plan.custom.size(), 1);
    CHECK(removeAll(plan).failed.empty());
}

TEST(only_our_own_half_written_files_are_removed) {
    World w("newfiles");
    put(w.prof + "/notes.new", "the user's");
    put(w.prof + "/default.x52.new", "half written");
    put(supportDir(w.p) + "/install-record.txt.new", "half written");
    UninstallPlan plan = installedPlan(w);
    CHECK(has(plan.unknown, w.prof + "/notes.new"));
    CHECK(has(plan.remove, w.prof + "/default.x52.new"));
    CHECK(has(plan.remove, supportDir(w.p) + "/install-record.txt.new"));
}

TEST(skins_are_installed_in_their_own_folders_and_updated) {
    World w("skins");
    install(w.p, w.xp, InstallChoice{});
    CHECK_EQ(get(w.skins + "/Classic/skin.txt"), std::string("classic"));
    CHECK_EQ(get(w.skins + "/Glass Cockpit/skin.txt"), std::string("glass"));
    CHECK(!setupNeeded(w.p, w.xp));
    put(w.p.resources + "/skins/Classic/skin.txt", "classic two");
    CHECK(setupNeeded(w.p, w.xp));
}

TEST(files_an_earlier_version_left_at_the_top_move_into_the_subfolders) {
    World w("oldlayout");
    put(w.guides + "/Manual.docx", "old manual");
    put(w.guides + "/737 map.pdf", "old map");
    put(w.guides + "/my notes.txt", "mine");
    put(w.p.resources + "/shipped-files.txt",   // "old manual" and "old map", as an earlier release shipped them
        "7456ee2d92ae332849d3a90d4e89162f577afb1afc391804f28aa0506c761918\nd2f9da46e1e4e466186ad13ab2758b7a4e4e6d7b2c1d74b5623250b78fab8732\n");
    put(supportDir(w.p) + "/install-record.txt",
        "item\tguides\nfile\t" + w.guides + "/Manual.docx\nfile\t" + w.guides + "/737 map.pdf\n");
    Report r = install(w.p, w.xp, InstallChoice{});
    CHECK(r.failed.empty());
    CHECK(!there(w.guides + "/Manual.docx"));
    CHECK(!there(w.guides + "/737 map.pdf"));
    CHECK(there(w.manual + "/Manual.docx"));
    CHECK(there(w.maps + "/737 map.pdf"));
    CHECK_EQ(get(w.guides + "/my notes.txt"), std::string("mine"));
    InstallRecord rec;
    CHECK(readRecord(w.p, rec));
    CHECK(!has(rec.files, w.guides + "/Manual.docx"));
}

TEST(a_top_file_the_app_never_wrote_stays) {
    World w("topmine");
    put(w.guides + "/Manual.docx", "the user's copy");
    install(w.p, w.xp, InstallChoice{});
    CHECK_EQ(get(w.guides + "/Manual.docx"), std::string("the user's copy"));
}

TEST(a_skin_the_app_no_longer_ships_is_removed_by_setup) {
    World w("retired");
    install(w.p, w.xp, InstallChoice{});
    put(w.skins + "/Glass Cockpit/stick.png", "my picture");
    put(w.skins + "/Mine/skin.txt", "mine");
    unlink((w.p.resources + "/skins/Glass Cockpit/skin.txt").c_str());
    rmdir((w.p.resources + "/skins/Glass Cockpit").c_str());
    Report r = install(w.p, w.xp, InstallChoice{});
    CHECK(r.failed.empty());
    CHECK(!there(w.skins + "/Glass Cockpit/skin.txt"));
    CHECK_EQ(get(w.skins + "/Glass Cockpit/stick.png"), std::string("my picture"));
    CHECK_EQ(get(w.skins + "/Mine/skin.txt"), std::string("mine"));
    InstallRecord rec;
    CHECK(readRecord(w.p, rec));
    CHECK(!has(rec.files, w.skins + "/Glass Cockpit/skin.txt"));
}

TEST(uninstall_leaves_a_users_own_skin) {
    World w("ownskin");
    install(w.p, w.xp, InstallChoice{});
    put(w.skins + "/Mine/skin.txt", "mine");
    put(w.skins + "/Classic/stick.png", "my picture");
    UninstallPlan plan = installedPlan(w);
    CHECK(has(plan.unknown, w.skins + "/Mine"));
    CHECK(has(plan.unknown, w.skins + "/Classic/stick.png"));
    CHECK(removeAll(plan).failed.empty());
    CHECK_EQ(get(w.skins + "/Mine/skin.txt"), std::string("mine"));
    CHECK(there(w.skins + "/Classic/stick.png"));
    CHECK(!there(w.skins + "/Classic/skin.txt"));
    CHECK(!there(w.skins + "/Glass Cockpit"));
    CHECK(!there(w.maps));
    CHECK(!there(w.manual));
}

// The X-Plane joystick profile with nothing assigned goes into X-Plane's own control profiles folder (#223).
static const char* const emptyJoy = "X52 - No assignments - Joysticks.prf";
static const char* const emptyKeys = "X52 - No assignments - Keys.prf";

TEST(the_empty_x_plane_profile_is_installed_and_asked_for) {
    World w("emptyprf");
    put(w.p.resources + "/xplane-profile/" + emptyJoy, "joy one");
    put(w.p.resources + "/xplane-profile/" + emptyKeys, "keys one");
    const std::string dir = w.xp + "/Output/preferences/control profiles/";
    CHECK(setupNeeded(w.p, w.xp));
    Report r = install(w.p, w.xp, InstallChoice{});
    CHECK(r.failed.empty());
    CHECK_EQ(get(dir + emptyJoy), std::string("joy one"));
    CHECK_EQ(get(dir + emptyKeys), std::string("keys one"));
    InstallRecord rec;
    CHECK(readRecord(w.p, rec));
    CHECK(has(rec.files, dir + emptyJoy));
    CHECK(!setupNeeded(w.p, w.xp));
    unlink((dir + emptyKeys).c_str());
    CHECK(setupNeeded(w.p, w.xp));   // a deleted one is put back
    InstallChoice noProfiles;
    noProfiles.profiles = false;
    World v("emptyprf-off");
    put(v.p.resources + "/xplane-profile/" + emptyJoy, "joy one");
    install(v.p, v.xp, noProfiles);
    CHECK(!there(v.xp + "/Output/preferences/control profiles/" + emptyJoy));
}

TEST(an_edited_empty_x_plane_profile_is_kept_on_install_and_uninstall) {
    World w("emptyprf-edit");
    put(w.p.resources + "/xplane-profile/" + emptyJoy, "joy one");
    const std::string dir = w.xp + "/Output/preferences/control profiles/";
    put(dir + emptyJoy, "joy edited by the user");
    Report r = install(w.p, w.xp, InstallChoice{});
    CHECK(has(r.kept, dir + emptyJoy));
    CHECK_EQ(get(dir + emptyJoy), std::string("joy edited by the user"));
    UninstallPlan plan = installedPlan(w);
    CHECK(has(plan.custom, dir + emptyJoy));
    removeAll(plan);
    CHECK_EQ(get(dir + emptyJoy), std::string("joy edited by the user"));
}

TEST(an_unchanged_empty_x_plane_profile_goes_on_uninstall_and_its_folder_stays) {
    World w("emptyprf-gone");
    put(w.p.resources + "/xplane-profile/" + emptyJoy, "joy one");
    put(w.xp + "/Output/preferences/control profiles/Mine - Joysticks.prf", "theirs");
    install(w.p, w.xp, InstallChoice{});
    removeAll(installedPlan(w));
    CHECK(!there(w.xp + "/Output/preferences/control profiles/" + emptyJoy));
    CHECK(there(w.xp + "/Output/preferences/control profiles/Mine - Joysticks.prf"));
}

// ---- an update never overwrites a guide or skin the user edited (#225)

static std::string beside(const std::string& dir, const char* stem, const char* ext) {
    return dir + "/" + stem + " (" X52_VERSION ")" + ext;
}

TEST(an_edited_guide_is_kept_and_the_new_one_is_saved_beside_it) {
    World w("edited");
    install(w.p, w.xp, InstallChoice{});
    put(w.manual + "/Manual.docx", "my notes in the manual");
    put(w.skins + "/Classic/skin.txt", "my colours");
    put(w.p.resources + "/guides/Manual.docx", "manual two");
    put(w.p.resources + "/skins/Classic/skin.txt", "classic two");
    CHECK(setupNeeded(w.p, w.xp));
    Report r = install(w.p, w.xp, InstallChoice{});
    CHECK(r.failed.empty());
    CHECK_EQ(get(w.manual + "/Manual.docx"), std::string("my notes in the manual"));
    CHECK_EQ(get(beside(w.manual, "Manual", ".docx")), std::string("manual two"));
    CHECK_EQ(get(w.skins + "/Classic/skin.txt"), std::string("my colours"));
    CHECK_EQ(get(beside(w.skins + "/Classic", "skin", ".txt")), std::string("classic two"));
    CHECK(has(r.kept, w.manual + "/Manual.docx"));
    CHECK(has(r.beside, beside(w.manual, "Manual", ".docx")));
    CHECK(!setupNeeded(w.p, w.xp));   // handled: setup does not keep opening
    install(w.p, w.xp, InstallChoice{});   // and running it again changes nothing
    CHECK_EQ(get(w.manual + "/Manual.docx"), std::string("my notes in the manual"));
    CHECK_EQ(get(beside(w.skins + "/Classic", "skin", ".txt")), std::string("classic two"));
}

TEST(an_edited_guide_gets_no_second_copy_when_the_shipped_one_did_not_change) {
    World w("edited-same");
    install(w.p, w.xp, InstallChoice{});
    put(w.manual + "/Manual.docx", "mine");
    CHECK(!setupNeeded(w.p, w.xp));
    Report r = install(w.p, w.xp, InstallChoice{});
    CHECK(r.beside.empty());
    CHECK(has(r.kept, w.manual + "/Manual.docx"));
    CHECK(!there(beside(w.manual, "Manual", ".docx")));
}

TEST(an_unedited_guide_is_updated_in_place) {
    World w("unedited");
    install(w.p, w.xp, InstallChoice{});
    put(w.p.resources + "/guides/Manual.docx", "manual two");
    Report r = install(w.p, w.xp, InstallChoice{});
    CHECK_EQ(get(w.manual + "/Manual.docx"), std::string("manual two"));
    CHECK(r.beside.empty());
    CHECK(!there(beside(w.manual, "Manual", ".docx")));
}

// Installs up to 2.0.3 left no fingerprints: the app knows what those releases shipped.
TEST(a_guide_from_an_earlier_release_is_updated_and_an_unknown_one_is_kept) {
    World w("legacy");
    put(w.manual + "/Manual.docx", "old manual");
    put(w.maps + "/737 map.pdf", "map with my pencil marks");
    put(w.p.resources + "/shipped-files.txt", "7456ee2d92ae332849d3a90d4e89162f577afb1afc391804f28aa0506c761918\n");
    put(supportDir(w.p) + "/install-record.txt",
        "item\tguides\nfile\t" + w.manual + "/Manual.docx\nfile\t" + w.maps + "/737 map.pdf\n");
    Report r = install(w.p, w.xp, InstallChoice{});
    CHECK(r.failed.empty());
    CHECK_EQ(get(w.manual + "/Manual.docx"), std::string("manual"));
    CHECK_EQ(get(w.maps + "/737 map.pdf"), std::string("map with my pencil marks"));
    CHECK_EQ(get(beside(w.maps, "737 map", ".pdf")), std::string("map"));
}

TEST(the_uninstall_pdf_is_the_apps_own_and_always_replaced) {
    World w("byhand");
    put(w.p.resources + "/guides/Uninstall by hand.pdf", "made today");
    put(w.manual + "/Uninstall by hand.pdf", "made another day");
    Report r = install(w.p, w.xp, InstallChoice{});
    CHECK_EQ(get(w.manual + "/Uninstall by hand.pdf"), std::string("made today"));
    CHECK(r.beside.empty());
}

TEST(an_edited_copy_beside_and_a_link_are_left_alone) {
    World w("besidemine");
    install(w.p, w.xp, InstallChoice{});
    put(w.manual + "/Manual.docx", "mine");
    put(beside(w.manual, "Manual", ".docx"), "mine too");
    put(w.d + "/elsewhere.pdf", "linked");
    unlink((w.maps + "/737 map.pdf").c_str());
    symlink((w.d + "/elsewhere.pdf").c_str(), (w.maps + "/737 map.pdf").c_str());
    put(w.p.resources + "/guides/Manual.docx", "manual two");
    put(w.p.resources + "/guides/737 map.pdf", "map two");
    Report r = install(w.p, w.xp, InstallChoice{});
    CHECK(r.failed.empty());
    CHECK_EQ(get(beside(w.manual, "Manual", ".docx")), std::string("mine too"));
    CHECK_EQ(get(w.d + "/elsewhere.pdf"), std::string("linked"));
    CHECK(!setupNeeded(w.p, w.xp));
}

TEST(an_edited_skin_the_app_no_longer_ships_stays) {
    World w("retired-mine");
    install(w.p, w.xp, InstallChoice{});
    put(w.skins + "/Glass Cockpit/skin.txt", "my glass");
    unlink((w.p.resources + "/skins/Glass Cockpit/skin.txt").c_str());
    rmdir((w.p.resources + "/skins/Glass Cockpit").c_str());
    install(w.p, w.xp, InstallChoice{});
    CHECK_EQ(get(w.skins + "/Glass Cockpit/skin.txt"), std::string("my glass"));
}

TEST(uninstall_treats_an_edited_guide_as_the_users) {
    World w("uninstall-edited");
    install(w.p, w.xp, InstallChoice{});
    put(w.manual + "/Manual.docx", "mine");
    UninstallPlan plan = installedPlan(w);
    CHECK(has(plan.custom, w.manual + "/Manual.docx"));
    CHECK(!has(plan.remove, w.manual + "/Manual.docx"));
    CHECK(has(plan.remove, w.maps + "/737 map.pdf"));
    CHECK(removeAll(plan).failed.empty());
    CHECK_EQ(get(w.manual + "/Manual.docx"), std::string("mine"));
}

TEST(the_last_choices_are_remembered) {
    World w("choices");
    InstallRecord rec;
    CHECK(!readRecord(w.p, rec));
    install(w.p, w.xp, InstallChoice{true, false, true});
    CHECK(readRecord(w.p, rec));
    CHECK(rec.chosen.plugin && !rec.chosen.profiles && rec.chosen.guides);
}

int main() {
    char tmpl[] = "/tmp/x52setupXXXXXX";
    root = mkdtemp(tmpl);
    int rc = runAllTests();
    system(("chmod -R u+w '" + root + "'; rm -rf '" + root + "'").c_str());
    return rc;
}
