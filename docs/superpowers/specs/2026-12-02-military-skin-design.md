# Military skin (2.0.0, issue #184)

Part of the skins release; see `2026-11-30-skins-design.md` and `2026-12-01-see-through-skins-design.md`.
Branch `feat/military-skin`, from `feat/skins`; its pull request goes back into `feat/skins`.

## Intent
A military-looking skin with Frost's structure: camouflage behind slightly see-through panels, a military HUD
style, and a live armament display, so the stick's weapon buttons are seen as a machine gun and missiles that
react when pressed.

## Not
- No change to the X-Plane plugin or to any profile. No real ammunition counts from the simulator.
- No sound. No borrowed pictures: camouflage, HUD marks, missiles and gun are drawn by the app.
- No change to how the other skins look. No page that only this skin has.

## The skin
- Name **Military**, listed after Home Base; Classic stays last.
- `layout = glass` (Frost's window: header, pages, floating dock, mode) with a new skin key `theme = military`.
- Always dark. The Skins page's Appearance choice does not change it: a light HUD over camouflage would not read.

## Look
- **Background:** camouflage in dark green, olive and beige, behind every page and the calibration and pages-editor
  windows. Drawn once from a fixed pattern (the same every start, no redraw with the stick), with a dark wash so
  panels and words stand out. It covers the desktop; this skin's window is not see-through to the desktop.
- **Panels:** dark and slightly see-through, so the camouflage shows faintly. The See-through slider (0 to 70 %,
  starts at 30 %, shared with Crystal and Frost) sets how much. With Reduce Transparency they are solid.
- **HUD:** one phosphor green for accents and the dock, amber and red only for warnings and firing; thin borders with
  corner brackets on panels; capital monospaced lettering for headings, tile titles and armament labels. The shared
  pages keep their normal text, so nothing changes width or gets harder to read.

## Home
```
+ banner: power | throttle | stick screen, mode | stick | clock, brightness, Calibrate, Demo, Program +
+ ARMAMENT ------------------------------------------------------------------------------------------ +
|   FIRE         A            GUN  (trigger)          B            C                                 |
|   missile      missile      machine gun             missile      missile                           |
|   action       action       stage 1 / stage 2       action       action                            |
+ Buttons ------+ Lights ------+ Alarms ------+ Axes ------+ Test ----------------------------------- +
```
- It fits the smallest window (1120 x 700); lower than that it scrolls.
- The five lower tiles are compact forms of Frost's. Screen & clock and Calibrate move into the banner; the clock
  opens the Screen & clock page.

## Armament display
- Stations, left to right: **Fire** (2), **A** (3), **gun** (trigger, 1 and 15), **B** (4), **C** (5).
- Each shows the button's name and what it does now: current mode, pinkie, and Any mode, worded as elsewhere in the
  app. A hold action is shown on a second line. A button with no action: a dim weapon marked SAFE.
- **Missile:** pressing launches it up off its rail with an exhaust flame; the station reads AWAY while held and the
  missile slides back when let go. A short tap still plays the whole launch.
- **Gun:** muzzle flash and tracers while either trigger stage is held; the label of the stage in use stands out.
- It follows the buttons as they are physically held, in any profile. It does not send anything.
- Clicking a station opens Buttons at that button; it does not fire.
- Without a stick the weapons rest and the panel says No stick.
- With Reduce Motion nothing travels or flickers: the station lights and reads AWAY or FIRING.
- Each station is a keyboard stop, and VoiceOver reads the weapon, button, action and whether it is held.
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
- Camouflage as a picture file in the skin folder: softer at large sizes and needs artwork.

## Done when
- `make` passes, with tests for the new key, the shipped skin list and reading whether a button is held.
- Checked on real screenshots (see-through panels draw blank in `--snapshot`) at the smallest and a large window,
  and by pressing the five weapon buttons on the stick.
- CHANGELOG (2.0.0, Added), README, details page, manual, in-app help and the skins design table name the skin.

## Left to the builder
The camouflage shapes and exact colours, the weapon drawings, timings, opacities and tile contents at compact size.
