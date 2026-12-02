# Military Skin Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Military skin: Frost's window over camouflage, HUD styling, and a live armament display on Home.

**Architecture:** A new skin key `theme = military` on the glass layout. It reuses the glass window and see-through panel opacity (over drawn camouflage instead of the desktop), and has its own Home that reads which buttons are down and how often they were pressed.

**Tech Stack:** C++ core and bridge, SwiftUI/AppKit, `make`.

**Spec:** `docs/superpowers/specs/2026-12-02-military-skin-design.md`

## Global Constraints
- No change to the X-Plane plugin or any profile; no sound; no picture files (camouflage and weapons are drawn).
- Other skins look as before. No page only this skin has.
- Always dark; See-through slider 0 to 70 %, 30 % at first; solid with Reduce Transparency; still with Reduce Motion.
- Home fits 1120 x 700 and scrolls below that.
- Version stays 2.0.0. Issue #184. Pull request goes into `feat/skins`.
- Run `make` before every commit that changes code; never commit a failing build.
- Snapshot or probe runs: save and restore the app's saved settings around them.

## Review Focus
1. A tap shorter than one window refresh: the launch still plays (Task 2 test).
2. Stick unplugged while a weapon button is held: stations rest, panel says No stick (Task 4 check).
3. `theme` unknown, or on a layout other than glass: unknown gives an error, other layout ignores it (Task 1 test).
4. See-through at 70 % over the beige patches: all words stay readable (Task 3 check).
5. Long action names, hold actions, or no action at all: no station grows; SAFE when empty (Task 4 check).

## Changed during the build
Tasks 3 and 4 were revised on the maintainer's word: the camouflage is `assets/military-camouflage-background.png`,
and the armament is missile, gun and bomb following the profile (`src/core/weapons.cpp`, `x52_weapon_buttons`,
tests `each_weapon_is_found_on_the_buttons_that_fire_it`). The spec is the authority.

## Files
- Modify: `src/core/skin.h`, `src/core/skin.cpp`, `src/app/bridge.h`, `src/app/bridge.cpp`, `src/app/agent.h`, `src/app/agent.cpp`, `src/app/skins.swift`, `src/app/seethrough.swift`, `src/app/glass.swift`, `src/app/crystalhome.swift` (card surface, make shared tiles visible), `src/app/dashboard.swift`, `src/app/main.swift`, `Makefile`
- Create: `skins/Military/skin.txt`, `src/app/military.swift` (camouflage, HUD colours and shapes), `src/app/militaryhome.swift` (banner, lower tiles), `src/app/armament.swift` (stations and weapons)
- Test: `tests/test_core.cpp`, `tests/test_agent.cpp`

---

### Task 1: The skin key and the skin file

**Interfaces:** Produces `Skin::theme` (`""` or `"military"`); `x52_skins` lines gain an 8th field, theme; Swift `SkinInfo.theme: String` and `SkinInfo.military: Bool`.

- [ ] **Step 1: Failing tests** in `tests/test_core.cpp`:
```cpp
TEST(a_theme_is_read_on_the_glass_layout_only) {
    const std::string head = "x52pro-skin 1\nname = A\n";
    CHECK_EQ(parseSkin("a", head + "layout = glass\ntheme = military\n").theme, std::string("military"));
    CHECK_EQ(parseSkin("a", head + "layout = sidebar\ntheme = military\n").theme, std::string(""));
    CHECK(parseSkin("a", head + "layout = sidebar\ntheme = military\n").error.empty());
    CHECK(!parseSkin("a", head + "layout = glass\ntheme = navy\n").error.empty());
}
```
and in `every_shipped_skin_can_be_used` expect 8 skins: Crystal, Frost, Glass Cockpit, Navigator, Hangar, Home Base, Military, Classic.
- [ ] **Step 2:** `make test` fails (no member `theme`).
- [ ] **Step 3:** Parse `theme` like `see-through` (error text `this version has no theme "<value>"`). Add `skins/Military/skin.txt`: the usual two header lines, `name = Military`, `layout = glass`, `order = 7`, `appearance = dark`, `accent = #7CF77A`, `theme = military`. Pass the field through `x52_skins` and its comment in `bridge.h`; `reloadSkins` expects 8 fields. `lookInUse` is `"dark"` for a military skin. `summary`: "Military: camouflage, a head-up display and live weapons."
- [ ] **Step 4:** `make` passes.
- [ ] **Step 5:** Commit `Military skin: skin key and skin file (#184)`.

### Task 2: Reading the weapon buttons

**Interfaces:** Produces `bool Agent::buttonDown(int) const`, `int Agent::buttonPresses(int) const` (downs since start); `int x52_button_down(int b)`, `int x52_button_presses(int b)` (0 without an agent or for b outside 1...kMaxButton); `Model.weapons: [WeaponState]` published, `struct WeaponState: Equatable { var down: Bool; var presses: Int }`, one per button of `armamentButtons = [2, 3, 1, 15, 4, 5]`.

- [ ] **Step 1: Failing test** in `tests/test_agent.cpp`, driving input the way the existing held/press tests there do: after a down and an up of button 2 handled in one tick, `buttonDown(2) == false` and `buttonPresses(2) == 1`; after a further down, `buttonDown(2) == true`, `buttonPresses(2) == 2`; `buttonPresses(0) == 0`.
- [ ] **Step 2:** `make test` fails.
- [ ] **Step 3:** Count in the same `if (e.down)` branch that advances `pressSeq_`; `buttonDown` is `engine_.isDown`. Add the bridge calls; `refresh()` fills `weapons` only while `liveHome && skin.military`.
- [ ] **Step 4:** `make` passes.
- [ ] **Step 5:** Commit `Military skin: read the weapon buttons (#184)`.

### Task 3: Camouflage and HUD style

**Interfaces:** Consumes `SkinInfo.military`. Produces in `military.swift`: `CamoBackground: View`; `enum HUD { static let green, amber, red: Color; static func font(_ size: CGFloat, _ weight: Font.Weight) -> Font }` (monospaced); `HUDBrackets: ViewModifier` (thin border, corner brackets, radius 6); `SeeThroughLook.kind == "camo"`.

- [ ] **Step 1:** `CamoBackground`: dark green, olive and beige blobs from a fixed-seed generator, rendered once into an `NSImage` and reused, under a dark wash.
- [ ] **Step 2:** `SeeThroughWindow` gives kind `"camo"` for a military skin (empty with Reduce Transparency); the window stays opaque and the title bar is treated as in other solid skins. `GlassBackdrop` shows `CamoBackground` for a military skin (also when solid) and never `DesktopBackdrop` for `"camo"`. The See-through slider is shown for it, with help text "How much of what is behind shows through".
- [ ] **Step 3:** In a military skin: `GlassSurface`, `SkinCard` and the card surface use a dark panel at `through.cover` opacity with `HUDBrackets`; `pageTint` returns HUD green (alarms page: amber); card, header and dock headings use `HUD.font`, capitals. Body text of the shared pages is unchanged. Add `military.swift` to `SWIFT` in the Makefile.
- [ ] **Step 4:** `make` passes. Real screenshots of Buttons, Lights, calibration and pages editor at slider 0, 30, 70: words readable; Frost and Glass Cockpit unchanged.
- [ ] **Step 5:** Commit `Military skin: camouflage and HUD style (#184)`.

### Task 4: Home and the armament display

**Interfaces:** Consumes `Model.weapons`, `x52_bind_layer`, `x52_bind_summary`, `x52_bind_label`, `x52_step_count` (layer choice exactly as `PressedPanel.column` in `hangarhome.swift`, current mode only), `LampView`, `lampGroups`, `StickPad`, `AxisBar`, `StickScreen`, `PowerButton`, `DemoButton`. Produces `MilitaryHome(m:)`, `ArmamentPanel(m:)`.

- [ ] **Step 1:** `DashboardTab` shows `MilitaryHome` for a military skin (tested before the see-through cases).
- [ ] **Step 2:** `MilitaryHome` rows with 12 gap: banner about 140 (power and status, throttle photo, screen and mode, stick photo; GMT clock button opening page 3, brightness, Calibrate, Demo, Program buttons), armament about 220, five equal tiles about 165 (Buttons counts, Lights grid, Alarms lamps, Axes as `StickPad` plus five `AxisBar`s, Test held/last moved).
- [ ] **Step 3:** `ArmamentPanel`: stations FIRE, A, GUN, B, C. Each: drawn weapon, button name, action (1 line, truncated, full in help), hold action on a second line; SAFE and dim when the layer has no binding. Gun shows stage 1 (button 1) and stage 2 (button 15), the one down highlighted. Click: `m.btn` = that button (gun: 1), `m.open(6)`. Panel note "No stick" when not connected, and every station at rest then.
- [ ] **Step 4:** Motion: a rise in `presses` or `down` starts the launch (0.6 s at least, AWAY while down), release slides the missile back (0.3 s). Gun: flash, tracers, FIRING while 1 or 15 is down (0.4 s at least). `TimelineView(.animation)` only while something is active. Reduce Motion: amber station and the word, nothing travels. Each station is a button; accessibility label "<name>, <missile or machine gun>: <action>", value "held" or "ready".
- [ ] **Step 5:** `make` passes. Real screenshots at 1120 x 700 (no scrolling) and a large window. Press each of the five weapon buttons and both trigger stages on the stick; check mode and pinkie change labels; unplug while holding.
- [ ] **Step 6:** Commit `Military skin: Home with the live armament display (#184)`.

### Task 5: Documents

- [ ] **Step 1:** Name and describe the skin in `CHANGELOG.md` (2.0.0, Added, #184), `README.md` (count of looks), `DETAILS.md` (table and Skins section), `docs/manual/build_manual.js` (rebuild with `node build_manual.js` in `docs/manual`), in-app help where skins are listed, and the table in `2026-11-30-skins-design.md`. Add `docs/images/skin-military.png`.
- [ ] **Step 2:** `make` passes; `grep -rn "seven looks\|seven skins" README.md DETAILS.md docs/manual/build_manual.js` finds nothing stale.
- [ ] **Step 3:** Commit `Military skin: documents (#184)`.
