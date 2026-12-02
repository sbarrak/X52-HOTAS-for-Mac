# Military skin (2.0.0, issue #184)

Part of the skins release; see `2026-11-30-skins-design.md` and `2026-12-01-see-through-skins-design.md`.
Branch `feat/military-skin`, from `feat/skins`; its pull request goes back into `feat/skins`.

## Intent
A military-looking skin with Frost's structure: camouflage behind slightly see-through panels, a military HUD
style, and a live armament display, so the stick's weapon buttons are seen as a machine gun and missiles that
react when pressed.

## Not
- No change to the X-Plane plugin or to any profile. No real ammunition counts from the simulator.
- No sound. HUD marks are drawn by the app; the camouflage (`assets/military-camouflage-background.png`) and
  the weapons (`assets/weapons/`) are the maintainer's pictures, generated for the project.
- No change to how the other skins look. No page that only this skin has.

## The skin
- Name **Military**, listed after Home Base; Classic stays last.
- `layout = glass` (Frost's window: header, pages, floating dock, mode) with a new skin key `theme = military`.
- Always dark. The Skins page's Appearance choice does not change it: a light HUD over camouflage would not read.

## Look
- **Background:** camouflage in dark green, olive and beige, behind every page and the calibration and pages-editor
  windows. The maintainer's picture, filling the window, with a light dark wash so panels and words stand out. It covers the desktop; this skin's window is not see-through to the desktop.
- **Panels:** dark and slightly see-through, so the camouflage shows faintly. The See-through slider (0 to 70 %,
  starts at 30 %, shared with Crystal and Frost) sets how much; above 30 % the panels thin more slowly, to 0.55 at
  the most, so grey words stay readable. With Reduce Transparency they are solid.
- **HUD:** one phosphor green for accents and the dock, amber and red only for warnings and firing; thin borders with
  corner brackets on panels; capital monospaced lettering for headings, tile titles and armament labels. The shared
  pages keep their normal text, so nothing changes width or gets harder to read.

## Home
```
+ banner: power | throttle | stick screen, mode | stick | clock, brightness, Calibrate, Demo, Program +
+ ARMAMENT ------------------------------------------------------------------------------------------ +
|      MISSILE              |          CANNON                    |            BOMB                   |
|      button, action       |          button, action            |            button, action         |
+ Buttons ------+ Lights ------+ Alarms ------+ Axes ------+ Test ----------------------------------- +
```
- It fits the smallest window (1120 x 700); lower than that it scrolls.
- The five lower tiles are compact forms of Frost's. Screen & clock and Calibrate move into the banner; the clock
  opens the Screen & clock page.

## Armament display
Changed 2026-12-02, after the first build: aircraft differ (the F-4 and F-14 fire different weapons from different
buttons), so the symbols follow the profile instead of fixed buttons.
- Three symbolic weapons, always drawn: **missile**, **machine gun** (centre, widest), **bomb**.
- Each shows the buttons that fire it in the profile now (current mode, pinkie, Any mode) and the first one's action;
  with none it is dim and reads **None**.
- A button fires a weapon when its press or hold sends X-Plane's `sim/weapons/fire_guns` (gun),
  `sim/weapons/fire_any_armed` or the F-14's `laminar/f14/wpns/fwd_weapon_trigger` (missile), or
  `sim/weapons/fire_air_to_ground` (bomb). A button that fires by other means is not recognised.
- Changed again 2026-12-02: the weapons are the maintainer's pictures (missile, aircraft cannon, bomb; transparent
  margins trimmed), each taking about two thirds of its station so it grows and shrinks with the window; the panel's height follows the window's width (made
  smaller than first built, on the maintainer's word), with no movement. While its button is held the triggered weapon **flashes** amber,
  about three times a second, and reads AWAY or FIRING; a short tap flashes for 0.8 s.
- Clicking a station opens Buttons at its button (without one, Buttons as it was); it does not fire.
- Without a stick the weapons rest, and the panel and each weapon say No stick.
- With Reduce Motion it does not flash: the station stays lit and reads AWAY or FIRING.
- Each station is a keyboard stop, and VoiceOver reads the weapon, buttons, action and whether it is held.
- Animation runs only while something is held or finishing; at rest the panel costs nothing extra.

## Approaches
Where the weapons go:
- **Centre panel on Home** (chosen by the maintainer): large and seen at once; the lower tiles get compact.
- In the banner: Frost's tiles stay, but the stick photos go and the weapons are small.
- A page of their own: most room, not seen at start, and only one skin would have it.

How the skin is built:
- **`theme = military` on the glass layout** (builder's choice): reuses Frost's window and pages; a copied skin can
  use it; an older app ignores the key.
- A new layout: repeats the window code for the same arrangement.
- Camouflage drawn by the app: built first, then replaced by the maintainer's picture.

## Done when
- `make` passes, with tests for the new key, the shipped skin list and reading whether a button is held.
- Checked on real screenshots (see-through panels draw blank in `--snapshot`) at the smallest and a large window,
  and by pressing the weapon buttons on the stick with the F-4 and F-14 profiles.
- CHANGELOG (2.0.0, Added), README, details page, manual, in-app help and the skins design table name the skin.

## Left to the builder
The camouflage shapes and exact colours, the weapon drawings, timings, opacities and tile contents at compact size.
