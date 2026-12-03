# Skins (2.0.0, issue #151)

## Goal
Let the user pick how the app looks, with at least the usability of 1.9.2. Visuals are the focus of this release.

## Non-goals
- No change in what the X-Plane plugin does.
- No code in skin files, no downloaded skins.
- The presentation of skins in the manual and README is made on a branch based on `feat/skins` (issue #152).
- A visual change that is in no mockup is agreed with the maintainer first.

## Skins, in list order
| Order | Name | Layout | Based on |
|---|---|---|---|
| 1 | Crystal | `glass`, see-through | `2026-12-01-see-through-skins-design.md` |
| 2 | Frost | `glass`, see-through | the same |
| 3 | Glass Cockpit | `glass` | floating dock and mode dial |
| 4 | Navigator | `sidebar` | Mac sidebar |
| 5 | Hangar | `workbench` | dark, stick photo on view |
| 6 | Home Base | `home` | tiles that open pages |
| 7 | Military | `glass`, `theme = military` | `2026-12-02-military-skin-design.md` |
| last | Classic (kept on update) | `classic` | the 1.9.2 window |

Classic closes the list whatever order the other skins ask for.

Instrument Deck was dropped after a hands-on try: apart from its first screen it looked like the others.

## Approaches considered
1. Each skin redraws the pages: most freedom, every feature built seven times. Rejected.
2. Skins loaded as compiled bundles: new layouts without an app update, but fragile and a security risk. Rejected.
3. **Chosen:** the app holds the pages and a few layouts; a skin file picks a layout, colours and pictures.

Hangar shows the photo beside the pages from 1320 points of width; there the Buttons page keeps its list, so the
stick is drawn once. In a narrower window the Buttons page offers the picture itself.

## Glass Cockpit
Follows mockup Claude MU 04: a header with the page and profile, a line saying what the page is for, the page's
groups on cards over a glow of the page's colour, and a bar below with the status and plugin switch (full status and
X-Plane behind the (i), which turns into a warning when the plugin needs attention), the dock of pages in groups, and
the stick's mode. Buttons is a stage: picture or list on the left, the editor on glass on the right. Kept from the
app rather than the mockup: the numbers in side columns, and the mode shown but not changed.

A translucent window, showing what is behind it only in the frame while cards stay nearly solid, is an idea for a
later, separate mockup.

## Navigator
Follows mockup Claude MU 01: the sidebar reaches the top of the window (the title bar is clear, and empty parts of the
top move the window), a coloured symbol per page with counts, the picked page on grey; a top bar with title and profile,
search, Demo, undo, the view, the profile menu and, on Buttons, the editor column's switch. Kept from the app rather
than the mockup: numbers in side columns joined by lines, and the Basic/Advanced switch in the bar.

## Hangar
Follows mockup Claude MU 02: a clear title bar with the app's top line in it; the stage (side picker, photo, the stick's screen and
the chosen button) always on view, 360 to 500 points wide; five
groups of pages and Skins as pills, with a second row where a group has several (Lights is called Colours there); the
Buttons page as a list beside the editor; one footer line. Dark is graphite as in the mockup, not a shade of the amber.
Kept from the app rather than the mockup: numbers in side columns joined by lines, ringed in amber; Basic/Advanced
beside the pills; button text in the skin's colour. Smallest window 1220 x 720.

## Home Base
Follows mockup Claude MU 03: the board (throttle and stick around the stick's screen and mode, status card, five
tiles a row with live pictures, the calibration last), and pages full window on one card with a filled Home button.
The status card switches the plugin with one large round power button. One
colour throughout (the maintainer's choice; the mockup gave each page its own). Skins has a button at the top of
the board rather than a tile.

## Appearance
One choice for every skin on the Skins tab, drawn as three small windows: Auto (follows the Mac), Light or Dark,
shown at once. Until it is made,
each skin has the look of its file (Hangar is dark). In the skins other than Classic, dark is a deep shade of the
skin's own colour (Hangar: its mockup's graphite). Briefing, a second menu-column skin, was merged into Navigator.

## Rules
- All pages are shared. A layout only arranges the window around them.
- Every layout offers: all pages (Basic/Advanced rules apply), ⌘1–⌘9, search and ⌘K, profile picker and menu,
  plugin switch, status, Demo, undo/redo, undo delete, plugin install state, guides and X-Plane folder, messages.
- A skin file cannot hide or remove any of these.
- Classic is built into the app as well, so it is always there.

## Skin files
`Documents/X52 Pro/Skins/<folder>/skin.txt`, optional pictures beside it.

```
x52pro-skin 1
name = Glass Cockpit
layout = glass
order = 2
appearance = auto        # auto, light, dark
accent = #2F7CF6         # optional
see-through = frost      # optional, glass layout only: frost or glass
```

Unknown keys are ignored. A wrong first line, a missing name or an unknown layout skips the skin and says why in
the Skins page. The chosen skin missing at start gives Classic and a message.

## Documents folder
`Documents/X52 Pro/` holds `Aircraft Guides/` (button maps), `Manual/` (manual, uninstall guide) and `Skins/`.
Installing moves nothing of the user's; files an earlier version installed at the top are removed when their new
copy is in place. Uninstall removes what the app installed and leaves other files.

## Pictures
X-Plane's stick pictures are not shipped. They are read from the user's X-Plane folder
(`Resources/joystick configs`); a skin folder may hold its own `stick.png` and `throttle.png`. Without either,
layouts show no photo and stay usable.

## Buttons on the pictures
Numbers stand in a column on each side, clear of the device, joined to their buttons by straight lines that do
not cross within a column. Numbers, lines and points keep a strong contrast against both the photo and the
background, selected and programmed states included, in light and dark. Numbers do not overlap.

## Keyboard focus
No blue system box. The focused control gets a soft wash of the skin's colour that is brighter for a moment when
it arrives; shown while the keyboard is used, and on a text field being typed in. In every skin, Classic too.

## Page animation
In layouts that animate page changes, only the arriving page moves: a later page comes in from the right, an earlier
one (and an overview) from the left. The page it replaces is gone at once; two pages are never drawn over each other.
With Reduce Motion there is no movement.

## Refresh rate
The stick work (`x52_tick`) and the window refresh are separate.

| Situation | Stick work | Window refresh |
|---|---|---|
| App drives the stick, or calibrating, or Demo | 20/s | by visibility |
| Plugin drives, or no stick | 1/s unless a visible page needs live input | by visibility |
| Test, Axes or calibration visible | 20/s | 20/s |
| Another page visible | as above | 5/s |
| Nothing visible | as above | every 2 s |

Becoming visible refreshes at once.

## Smoothness
Fixed widths for changing values, no layout that depends on live text, tested at the smallest window size and on
large screens, light and dark. Animations respect Reduce Motion. Glass needs macOS 26, with a plain material
before that.
