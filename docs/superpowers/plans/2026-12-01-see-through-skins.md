# See-through skins, first start and feedback Implementation Plan

> **For agentic workers:** carried out natively (superpowers:executing-plans). Steps use checkboxes.

**Goal:** Crystal and Frost skins with a 0 to 70 % see-through slider; Glass Cockpit on a first start; a report-a-bug
menu item.

**Architecture:** the C++ core decides (which skins are offered, the slider's range, the first skin, the feedback
address) and is tested; Swift draws. See-through is a property of a skin, passed down as one environment value that
the glass layout's surfaces multiply their opacity by.

**Tech Stack:** C++ core, SwiftUI and AppKit, `NSGlassEffectView` (macOS 26), `NSVisualEffectView`.

**Spec:** `docs/superpowers/specs/2026-12-01-see-through-skins-design.md`

## Global Constraints

- macOS 13 or newer; Crystal only on macOS 26 or newer. Builds with `-target arm64-apple-macos13.0`.
- SwiftUI `@State` does not compile with this toolchain: `ObservableObject` or the Model's `@Published`.
- See-through 0 to 70 %, steps of 5, default 30. Saved as `seeThrough` in the app's preferences.
- Version stays 2.0.0. `make` passes before every commit.
- Nothing goes to `main`; the two later branches are merged into `feat/skins` only after the user's yes.

## Review Focus

- Leaving a see-through skin: the window must be solid again, in every other skin.
- The chosen skin not offered (Crystal on macOS 15): Classic and the existing notice, the choice kept.
- A saved see-through value outside the range, or none.
- Reduce Transparency on: solid, slider off.
- A first start before Setup has installed the skins: Glass Cockpit, not Classic with a warning.

---

### Task 1: Core: what a see-through skin is (branch `feat/skins`)

**Files:** Modify `src/core/skin.h`, `src/core/skin.cpp`, `src/app/bridge.h`, `src/app/bridge.cpp`; create
`skins/Crystal/skin.txt`, `skins/Frost/skin.txt`. Test `tests/test_core.cpp`, `tests/test_agent.cpp`.

**Interfaces (produces):**
- `Skin::seeThrough` (`std::string`: `""`, `"glass"`, `"frost"`), read from `see-through = `, kept only for the glass
  layout; any other word is an error.
- `std::vector<Skin> offeredSkins(std::vector<Skin> all, bool glassAvailable)`
- `int seeThroughPercent(int saved)`: negative gives 30; above 70 gives 70.
- `const char* x52_skins(int glass_available)`: seventh field `seeThrough`; reads the app's own skins while
  `Documents/X52 Pro/Skins` does not exist. `int x52_see_through(int saved)`.

- [ ] Write tests `a_see_through_skin_is_read`, `glass_is_offered_only_where_it_can_be_drawn`,
  `see_through_stays_between_0_and_70`, `shipped_skins_come_from_the_app_until_setup_installs_them`
- [ ] Run `make test`, see them fail
- [ ] Implement; add the two skin files (orders 6 and 7)
- [ ] Run `make test`, see them pass

### Task 2: Draw them

**Files:** Create `src/app/seethrough.swift` (add to `SWIFT` in `Makefile`); modify `src/app/skins.swift`,
`src/app/glass.swift`, `src/app/main.swift` (`fitWindow`, translucent fills).

**Interfaces (produces):** `SeeThrough.shared.percent`; `EnvironmentValues.seeThrough: Double` (0 to 0.7, 0 when
solid); `DesktopBackdrop(kind:)`; `WindowClarity(clear:)`; `SkinInfo.seeThrough: String`.

- [ ] Backdrop and window clarity; main, pages editor and calibration windows
- [ ] Fade the ground, cards and dark panels by `seeThrough`
- [ ] Slider on the Skins page; skin summaries
- [ ] `make`; pictures of every page in both skins, light and dark, at 0, 30 and 70 %; then Classic after Frost to
  see the window solid again
- [ ] CHANGELOG, DETAILS, manual, skins spec; commit with `(2.0.0, #151)`; push

### Task 3: First start (branch `feat/first-start`, own issue)

**Interfaces (produces):** `std::string firstSkin(const std::string& saved, bool usedBefore)`;
`const char* x52_first_skin(const char* saved, int used_before)`.

- [ ] Tests `a_new_user_starts_with_glass_cockpit` (`""`, false gives `Glass Cockpit`; `""`, true gives `Classic`;
  `Hangar` stays), see them fail, implement
- [ ] Model chooses and saves the first skin before anything else is saved
- [ ] CHANGELOG and documents; `make`; commit, push, pull request into `feat/skins` (not merged)

### Task 4: Report a bug or give feedback (branch `feat/feedback`, own issue)

**Interfaces (produces):** `std::string feedbackUrl(const std::string& app, const std::string& macos)` in
`src/core/update.h`; `const char* x52_feedback_url(const char* app, const char* macos)`.

- [ ] Test `the_feedback_address_carries_only_the_versions`: starts with
  `https://github.com/sbarrak/X52-HOTAS-for-Mac/issues/new?body=`, contains both versions, no spaces or newlines;
  see it fail, implement
- [ ] Menu item "Report a Bug or Give Feedback..." in the menu bar icon's menu and a Help menu
- [ ] CHANGELOG and documents; `make`; commit, push, pull request into `feat/skins` (not merged)

### Later

Move mockups `Claude_MU_01` to `05` into `mockups/Used` once the user has approved all the skins.
