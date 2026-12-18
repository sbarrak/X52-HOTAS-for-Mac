// Plain C doorway from the Swift app to the C++ Agent. Strings returned here stay
// valid until the next call of the same function.
#pragma once
#ifdef __cplusplus
extern "C" {
#endif

// X-Plane 12 installs found on this Mac, one folder per line (best first).
const char* x52_find_xplane(void);
int x52_valid_xplane(const char* dir);
// 0 not installed, 1 installed but different from the app's copy, 2 up to date.
int x52_plugin_state(const char* xplane_dir, const char* bundled_xpl);
// Empty string on success, otherwise what went wrong.
const char* x52_install_plugin(const char* xplane_dir, const char* bundled_xpl);

// ---- Setup and uninstall (see src/mac/setup.h). Lists are one path or sentence per line. With X52_SANDBOX=<folder>
// in the environment (for trying these out) nothing outside that folder is looked for, written or removed.
void x52_setup_init(const char* home, const char* resources);   // call first
int x52_setup_needed(const char* xplane_dir);
int x52_setup_profile_count(void);
void x52_setup_install(const char* xplane_dir, int plugin, int profiles, int guides);
// the last install: 0 done, 1 kept (the user's own files), 2 failed, 3 new versions saved beside edited files
const char* x52_setup_report(int which);
int x52_setup_last_choice(void);               // what was ticked last time (1 plugin, 2 profiles, 4 guides); 0: never set up
const char* x52_setup_guides_dir(void);
// Looks at the X-Plane folders found, the recorded ones and `chosen_xplane` ("" for none). Changes nothing.
void x52_uninstall_plan(const char* chosen_xplane);
const char* x52_uninstall_list(int which);     // 0 remove, 1 the user's own setup, 2 left alone, 3 X-Plane folders not there
const char* x52_uninstall_remove(void);        // removes list 0; returns what failed
// Removes the install record, only after everything else went well (a second run needs it). Returns what failed.
const char* x52_uninstall_forget(void);
void x52_uninstall_prune(void);                // removes the folders that are now empty

void x52_start(const char* xplane_dir, const char* fallback_dir, const char* key);
void x52_stop(void);
void x52_tick(void);
void x52_sync(void);   // the app got focus: read the profile in use and files the plugin may have changed
// Seconds between turns of the stick work (which 0) and window refreshes (which 1), see core/refresh.h.
// `visible`: a window can be seen; `live`: what is seen moves with the stick (Test, Axes, calibration).
double x52_interval(int which, int visible, int live);

int x52_connected(void);
int x52_is_pro(void);
int x52_plugin_active(void);
// The switch for the X-Plane plugin (kept in the profiles folder): 1 on, 0 off (the plugin then does nothing in X-Plane).
int x52_plugin_enabled(void);
const char* x52_dial_use_name(int use);   // a dial job's name ("Nothing" for 0 or an unknown job)
int x52_dial_use_count(void);             // jobs 0..count-1
void x52_set_plugin_enabled(int on);
int x52_mode(void);
int x52_shift(void);                           // 1 while the pinkie switch is held
int x52_revision(void);
const char* x52_dir(void);
const char* x52_error(void);

int x52_led_count(void);
const char* x52_led_title(int led);
int x52_led_single(int led);
int x52_get_led(int mode, int led, int pinkie);   // mode 1..3; 0 off, 1 green, 2 amber, 3 red
int x52_led_colours(int mode, int led, int pinkie);   // the colours of the light's states in that mode: bits 1 green, 2 amber, 4 red
int x52_led_now(int led);                         // the colour the light has right now, live lights and alarms included
void x52_set_led(int mode, int led, int pinkie, int color);   // pinkie 1: the colours used while it is held
void x52_copy_mode(int from_mode, int pinkie); // this mode's lights to the other two

// Conditional lights (rules): a light follows X-Plane datarefs. Colours: -1 the mode's colour, 0 off,
// 1 green, 2 amber, 3 red. Operators: 0 >, 1 >=, 2 <, 3 <=, 4 ==, 5 !=. One rule per light; they
// override the mode colours, and alarms override them.
int x52_preset_count(void);
const char* x52_preset_name(int i);
int x52_rule_count(void);
int x52_rule_led(int rule);
int x52_rule_then(int rule);
int x52_rule_else(int rule);
int x52_rule_add(void);                        // the new rule's number (on the first light without a rule), -1 when every light has one
void x52_rule_remove(int rule);
// Returns -1 when applied, or -2 when that light already has 3 levels (nothing is changed).
int x52_rule_set(int rule, int led, int then_color, int else_color);
int x52_rule_level(int rule);                  // 1..3: this rule's place among the rules of its light
int x52_rule_levels(int rule);                 // how many rules its light has
int x52_rule_add_level(int rule);              // another level on the same light (it takes over the "otherwise"); -1 when it has 3
void x52_rule_preset(int rule, int preset);    // fills in the rule, keeps its light

// Alarms: the highest priority, in order; the first one that is triggered decides its light.
// Effect: 0 steady, 1 blink, 2 alternate colour / colour 2. Speed: 0 slow (1 s a cycle), 1 fast (0.5 s).
int x52_alarm_count(void);
const char* x52_alarm_name(int alarm);
int x52_alarm_led(int alarm);
int x52_alarm_effect(int alarm);
int x52_alarm_fast(int alarm);
int x52_alarm_color(int alarm);                // 0..3
int x52_alarm_color2(int alarm);
int x52_alarm_add(void);                       // returns the new alarm's number (on a light with room), -1 when every light has 3
void x52_alarm_remove(int alarm);
void x52_alarm_move(int alarm, int direction); // -1 up (more important), 1 down
void x52_alarm_set(int alarm, const char* name, int led, int effect, int fast, int color, int color2);
int x52_alarm_preset_count(void);
const char* x52_alarm_preset_name(int i);
int x52_alarm_add_preset(int preset);          // adds a copy of the template, returns its number
void x52_alarm_try(int alarm);                 // shows the alarm on the stick for a few seconds
int x52_alarm_tried(void);                     // the alarm being shown that way, or -1
int x52_alarm_state(int alarm);                // 1 on (or being tried), 0 off, -1 unknown (X-Plane does not answer)
void x52_alarms_watch(int on);                 // ask X-Plane for the alarms' datarefs even while the plugin drives the stick

// What a rule (kind 0) or an alarm (kind 1) waits for: condition `which` 0 is the first, 1 the second, 2 the third.
// Join: 0 none (one condition), 1 and, 2 or.
const char* x52_trg_ref(int kind, int index, int which);
int x52_trg_op(int kind, int index, int which);
double x52_trg_value(int kind, int index, int which);
int x52_trg_negate(int kind, int index, int which);
int x52_trg_join(int kind, int index);
void x52_trg_set(int kind, int index, int which, const char* dataref, int op, double value, int negate);
void x52_trg_set_join(int kind, int index, int join);
const char* x52_trg_status(int kind, int index, int which);   // what the dataref is doing right now

// Settings by name: led_brightness, mfd_brightness (0..127), clock1_source (0 GMT, 1 simulator local time,
// 2 Mac local time, 3 GMT + clock1_offset), clock1_offset, clock2_offset, clock3_offset (minutes from GMT),
// clock1_12h..clock3_12h, date_format, clutch_latched.
// Master switches: the screen (which 0) or the lights (which 1) are on only while their trigger is true.
// They use the trigger calls above with kind 2 and the index 0 (screen) or 1 (lights); no dataref means always on.
void x52_master_try(int which);                // switches it off on the stick for a few seconds
int x52_master_tried(void);                    // the one being shown off, or -1

// Brightness that follows a dataref: which 0 screen, 1 lights. The value runs from in_low to in_high and the
// brightness from out_low to out_high (0..127). No dataref: the fixed brightness slider applies.
const char* x52_bright_ref(int which);
double x52_bright_in_low(int which);
double x52_bright_in_high(int which);
int x52_bright_out_low(int which);
int x52_bright_out_high(int which);
void x52_bright_set(int which, const char* dataref, double in_low, double in_high, int out_low, int out_high);
const char* x52_bright_status(int which);      // what the dataref is doing right now
void x52_bright_try(int which, int level);     // 0 dim end, 1 bright end, for a few seconds
int x52_bright_tried(void);                    // -1 none

// ---- Button assignments, edited from the app. button 1..39, layer 0 any mode, 1..3 mode, 4..6 mode + pinkie.
// hold 0 is "when pressed", hold 1 "when held", hold 2 "when released". Step kinds: 0 command, 1 keystroke, 2 wait, 3 dataref.
// Dataref ops: 0 set, 1 toggle, 2 add. Numbers (which): 0 value, 1 second value (toggle), 2 minimum, 3 maximum (add).
const char* x52_button_name(int button);
int x52_button_led(int button);                // the light on that control (0..x52_led_count()-1), -1 when it has none
int x52_press_seq(void);                       // goes up with every press of a button on the stick
int x52_press_button(void);                    // the button of the latest press
int x52_press_layer(void);                     // the layer to show for it: 1..3 the mode, 4..6 with the pinkie held,
                                               // 0 Any mode when its action is stored only there
const char* x52_layer_name(int layer);
int x52_button_reserved(int button);           // mode dial, pinkie and clutch cannot be programmed
int x52_button_count(int mode, int pinkie);    // buttons that do something in mode 1..3 (any-mode assignments count), -1 when the pinkie does not shift there
int x52_bind_layer(int button, int layer);     // where what the button does in this layer is stored: the layer, 0 (Any mode) or -1 (nothing)
const char* x52_bind_summary(int button, int layer);   // what the button does there, "" when nothing is assigned
int x52_bind_exists(int button, int layer);
void x52_bind_clear(int button, int layer);
const char* x52_bind_label(int button, int layer, int hold);
void x52_bind_set_label(int button, int layer, int hold, const char* label);
int x52_step_count(int button, int layer, int hold);
int x52_step_kind(int button, int layer, int hold, int step);
const char* x52_step_text(int button, int layer, int hold, int step);
int x52_step_ms(int button, int layer, int hold, int step);
int x52_step_op(int button, int layer, int hold, int step);
double x52_step_num(int button, int layer, int hold, int step, int which);
int x52_step_add(int button, int layer, int hold, int kind);   // the new step's number, -1 if refused
void x52_step_remove(int button, int layer, int hold, int step);
void x52_step_move(int button, int layer, int hold, int step, int direction);   // -1 up, 1 down
void x52_step_set(int button, int layer, int hold, int step, const char* text, int ms, int op,
                  double value, double value2, double lo, double hi);

// The buttons this profile programs, in button order, one line each: "number<TAB>name<TAB>layers<TAB>slot<TAB>assigned".
// Layers are the layers' names joined by ", ". These are the ones to set to Do nothing in X-Plane's Settings >
// Joystick. slot is X-Plane's own number for the button (-1 until the plugin has seen it pressed in X-Plane),
// assigned is the command X-Plane has on it according to its joystick settings file ("" when not known),
// "sim/none/none" meaning Do nothing. slot is the number X-Plane's Joystick screen shows ("Btn 2"); -1 unknown. Read-only: nothing is ever changed in X-Plane's files.
const char* x52_bound_buttons(void);
const char* x52_assignment_source(void);       // which of X-Plane's joystick files the assignments were read from

// Import what X-Plane has on the stick's buttons into a NEW profile (never over an existing one, and nothing in
// X-Plane is changed). X-Plane's joystick profiles, one name per line, the one for the aircraft last loaded first;
// the last line is X-Plane's current settings.
const char* x52_xplane_profiles(void);
const char* x52_import_suggest(const char* xplane_profile);   // a free name for the new profile
// Creates the profile (buttons with a command in X-Plane become "Any mode" assignments) and switches to it.
// Returns how many buttons were imported, or -1 with the reason in x52_import_message().
int x52_import_profile(const char* xplane_profile, const char* new_name);
const char* x52_import_message(void);

// X-Plane's own lists, read from Resources/plugins/Commands.txt (kind 0) and DataRefs.txt (kind 1) of the
// X-Plane folder in use, so they can be searched without X-Plane running. Result: one line per match,
// "name<TAB>info<TAB>1 or 0 (writable)", best match first.
int x52_catalog_size(int kind);
const char* x52_catalog_search(int kind, const char* query, int max);

// ---- The user's own screen pages (see src/core/pagetree.h). Pages are numbered in file order. A page with
// parent "" is reached with the left wheel; otherwise only a link row opens it. Row kinds: 0 text, 1 value, 2 link.
int x52_page_count(void);
const char* x52_page_id(int page);
const char* x52_page_title(int page);
const char* x52_page_parent(int page);         // the parent's id, "" for a top-level page
// The pages as the editor lists them, one line each: "page<TAB>depth": top-level pages in wheel order, each
// followed by the pages inside it (depth 1, 2, ...); pages whose parent is missing come last at depth 0.
const char* x52_pages_outline(void);
int x52_page_add(const char* title, const char* parent);   // the new page's number (its id comes from the title)
void x52_page_remove(int page);                // also its sub-pages; links to any of them are cleared
void x52_page_move(int page, int direction);   // -1 / 1: past the previous / next page with the same parent
// Returns 1 when applied; 0 when the parent would put the page inside itself or does not exist (nothing changed).
int x52_page_set(int page, const char* title, const char* parent);
int x52_row_count(int page);
int x52_row_kind(int page, int row);
const char* x52_row_text(int page, int row);
const char* x52_row_format(int page, int row);
const char* x52_row_dataref(int page, int row);
const char* x52_row_target(int page, int row);
int x52_row_add(int page, int kind);           // the new row's number, -1 if refused
void x52_row_remove(int page, int row);
void x52_row_move(int page, int row, int direction);
void x52_row_set(int page, int row, int kind, const char* text, const char* format, const char* dataref, const char* target);
// The left wheel: every page it can reach, in order, one line each: "token<TAB>title<TAB>hidden 1/0<TAB>built-in 1/0".
// Moving or hiding one saves the whole order in the profile (wheel_order, wheel_hidden).
// token is a built-in page's key ("com1", "adf", ...) or "@<page id>".
const char* x52_wheel_entries(void);
void x52_wheel_move(const char* token, int direction);
void x52_wheel_hide(const char* token, int hidden);
const char* x52_builtin_preview(const char* token, int line);   // a built-in page with the sim's values blank
// Each stick mode can have a left-wheel order of its own (wheel_order.N / wheel_hidden.N). The three calls above act
// on the order being edited: 0 every mode (the shared order, the default), 1..3 that mode's own. Moving or hiding a
// page of a mode that has no order yet gives it one, copied from the shared order.
void x52_wheel_edit_mode(int mode);
int x52_wheel_mode_own(int mode);              // 1 when the mode has an order of its own
void x52_wheel_set_mode_own(int mode, int own);   // 1: copy the shared order into it; 0: back to the shared order
void x52_pages_restore_default(void);          // also forgets the left wheel's order and hidden pages          // no user pages: the stick shows the built-in pages only
// Line 0..2 of the page as the stick shows it, the first row under the cursor. Live numbers when X-Plane sends
// them (see x52_pages_watch), otherwise a made-up 1234.5; x52_page_preview_live says which.
const char* x52_page_preview(int page, int line);
int x52_page_preview_live(int page);
void x52_pages_watch(int on);                  // ask X-Plane for the pages' datarefs (while the editor is open)
const char* x52_pages_source(void);            // the page and row lines of the profile file, as saved
const char* x52_format_example(const char* format, double value);

// The name the stick's screen shows after the mode dial moves to mode 1..3 (16 characters at most), and how long
// (setting mode_banner_ms, 0..10000, 0 = never).
const char* x52_mode_name(int mode);
void x52_set_mode_name(int mode, const char* name);
int x52_get(const char* name);
void x52_set(const char* name, int value);

// 1 when this Mac used the app before: it has saved preferences, or the support folder every start makes under `home`.
int x52_used_before(const char* home, int has_preferences);

// Every analog control the stick reports, one line each: "name<TAB>percent<TAB>value text<TAB>raw<TAB>moving 1/0<TAB>usage".
// Settings by name for the flight axes: axis_override, axis_<roll|pitch|yaw|throttle>_deadzone (0..40 %),
// _expo (0..100 %) and _invert; stick_smoothing (0..200 ms) and stick_damping (0..100); for the right wheel: dial_accel and dial_factor (2..50); throttle_plugin (the plugin drives the throttle on its own), slider_flaps (the slider
// sets the flap lever) and slider_invert (invert the flaps: slider towards you = deployed); rotary_lower and rotary_upper
// (what the dial does: 0 nothing, 1 speed brake in steps, 2 zoom, 3 prop, 4 mixture, 5 rudder trim, 6 aileron trim,
// 7 cowl flaps, 8 carb heat), rotary_lower_invert / rotary_upper_invert, rotary_zoom_steps (zoom strength: X-Plane
// zoom steps per full turn, 12..480) and rotary_<lower|upper>_<from|to> (the part of a lever job's range a full
// turn covers, percent 0..100).
const char* x52_axes(void);

// The stick calibration (shared with the plugin). action: 1 start, 2 Done (on a problem it keeps calibrating and the
// note says why), 0 cancel, 3 reset to the stick's full range.
void x52_calibrate(int action);
int x52_calibrating(void);
// First line: the last note, else whether the stick is calibrated. Then one line per calibrated axis:
// "Stick fwd/back: 10 .. 505 .. 1010" (measured min, centre, max).
const char* x52_calibration(void);
// The calibration window's live view, one line per stick axis (48 left/right, 49 fwd/back, 53 twist):
// "usage<TAB>value<TAB>lowest reached<TAB>highest reached<TAB>HID min<TAB>HID max".
const char* x52_calibration_live(void);

// Export manual: fills a Word template (a .docx with tagged content controls, see docs/manual-data.md) with the profile
// `key` and writes the result to outPath. 1 on success, 0 when it failed; x52_export_message says why, or, after a success,
// what to look at ("" when there is nothing to say). Never changes a profile.
int x52_export_manual(const char* key, const char* templatePath, const char* iconDir, const char* outPath);   // iconDir: the folder of the light pictures
const char* x52_export_message(void);

const char* x52_profiles(void);                // keys, one per line
// Ready-made profiles (standard) are never changed. Any change to one waits (x52_copy_needed) for a name:
// x52_copy_save puts it, and the changes after it, into a new profile and switches to it ("" on success, else why);
// x52_copy_cancel drops them. x52_copy_ask asks for a name without a change waiting ("Save as new profile").
// Undo / redo of the edits to the profile in use (never for a ready-made one). x52_undo / x52_redo: 1 when a step was made.
int x52_can_undo(void);
int x52_can_redo(void);
int x52_undo(void);
int x52_redo(void);

// Update check: 1 when `latest` (a release tag such as "v1.3.0") is a higher version than `current`.
int x52_version_newer(const char* current, const char* latest);
// 1 when the app found in a downloaded release may replace this one (core/update.h).
int x52_acceptable_update(const char* current, const char* tag, const char* my_id, const char* bundle_id, const char* bundle_version);
// 1 when `now` is on another local day than `last` (seconds since 1970; 0: never).
int x52_new_day(double last, double now);
int x52_standard(void);                        // the profile being edited is a ready-made one
int x52_profile_standard(const char* key);
int x52_copy_needed(void);
void x52_copy_ask(void);
const char* x52_copy_suggest(void);
const char* x52_copy_save(const char* name);
void x52_copy_cancel(void);
const char* x52_key(void);
void x52_select(const char* key);
// A new profile with nothing programmed (keeps the axis settings), switched to: "" on success, else why.
const char* x52_blank_suggest(void);           // a free name for it
const char* x52_blank_create(const char* name);
// Deletes a profile of the user's (set aside, so x52_restore_profile can bring it back): "" on success, else why.
// Default and ready-made profiles are never deleted.
const char* x52_delete_profile(const char* key);
int x52_restore_profile(const char* key);      // 1 if it came back (and is in use)

const char* x52_screen(int line);
const char* x52_held(void);
int x52_button_down(int b);       // 1 while the stick's button b is held
const char* x52_weapon_buttons(int weapon);   // 0 missile, 1 gun, 2 bomb: the buttons that fire it now, "4 15"
int x52_button_presses(int b);    // how often it went down since the start, so a short tap is not missed
const char* x52_moved(void);
void x52_test(int on);
void x52_text(const char* l0, const char* l1, const char* l2);
void x52_clear_text(void);

// The Demo button's show on the stick: on 1 starts it, 0 stops it. It ends by itself after a few seconds.
void x52_demo(int on);
int x52_demo_running(void);

// Tab reaches every control in this app's windows, whatever System Settings says (see keyboard.cpp). 0: this macOS
// has no such check, so nothing was changed.
int x52_tab_everywhere(void);

// Search (core/search.h). What the typed text finds in the profile in use, one line each:
// "group TAB title TAB detail TAB target TAB 1 if the Basic view hides it". `layer` is the one being programmed.
const char* x52_search(const char* query, int layer);
const char* x52_search_all(int layer);   // everything findable, in the same lines

// Skins (core/skin.h) in <guides folder>/Skins, one line each, Classic last:
// "folder TAB name TAB layout TAB appearance TAB accent TAB why it cannot be used ("" when it can) TAB see-through
// ("glass", "frost" or "") TAB theme ("military" or "")". `glass_available` 0 leaves out the skins that need Apple's glass. While the folder does
// not exist (before the first setup), the skins that come with the app are listed.
const char* x52_skins(int glass_available);
// The address of a new issue on GitHub with the app and macOS versions written in (core/update.h).
const char* x52_feedback_url(const char* app, const char* macos);
// A short description of a release from its notes (the first sentence, Markdown removed); "" when there is none.
const char* x52_release_summary(const char* notes);
// The see-through of a see-through skin in percent: `saved` -1 when never chosen.
int x52_see_through(int saved);
// The skin to open with: `saved` ("" when none was ever chosen), else Glass Cockpit for a new user.
const char* x52_first_skin(const char* saved, int used_before);
// The squeeze selector's values for a skin layout, tab-separated: thinness, area, fade, duration, frost, tint, border,
// border opacity, distortion. `built_in` and `local` are the values files' texts; "" for a layout without the selector.
const char* x52_squeeze(const char* built_in, const char* local, const char* layout);
const char* x52_skins_dir(void);
// Places the numbers beside a stick picture (core/callouts.h): `anchors` and `out` hold x, y pairs.
void x52_callouts(const double* anchors, int count, double left, double right, double split, double height,
                  double radius, double* out);

#ifdef __cplusplus
}
#endif
