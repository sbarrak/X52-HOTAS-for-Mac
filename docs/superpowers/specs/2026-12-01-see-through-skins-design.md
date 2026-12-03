# See-through skins, first start and feedback (2.0.0)

Approved 2026-12-01 ("pages too"). Part of the skins release; see `2026-11-30-skins-design.md`.

## What

1. **Crystal** and **Frost**, two skins with Glass Cockpit's layout, whose window and pages let the desktop show
   through.
   - Crystal: Apple's Liquid Glass (macOS 26 or newer). On an older Mac the app does not offer it.
   - Frost: the system's blur of what is behind the window (every macOS the app runs on).
   - A **See-through** slider, 0 to 70 %, in steps of 5, starting at 30 %. On the Skins page, only while one of the
     two is chosen; one setting for both.
   - Pages too: the window's ground, the cards and the editor panels fade with the slider. Cards lie on the ground,
     so at 70 % the gaps are 70 % see-through and the cards somewhat less.
   - Reduce Transparency (System Settings > Accessibility): both are solid and the slider is off.
2. **First start:** a new installation opens with Glass Cockpit (Basic view is already what a new user gets). Anyone
   who used the app before keeps their view and skin.
3. **Report a bug or give feedback:** a menu item (menu bar icon, and Help) that opens a new GitHub issue in the
   browser, with the app and macOS versions filled in. Nothing is sent until the person submits it.

## Not

- No see-through for the other layouts. No change to Classic.
- No new data collected; the feedback page carries no profile, path or name.

## Approaches

- **A skin key, `see-through = glass | frost`, on the glass layout** (chosen): both skins stay plain skin files, and
  a copied skin can use it.
- Two new layouts: doubles the window code for the same arrangement.
- A see-through switch for every skin: five layouts to tune and review; asked for two skins.

## Findings that shaped it

- Apple's glass over a window with a clear background does show the desktop (tested). The "regular" style keeps
  text readable; "clear" lets sharp text from behind compete with the page, so Crystal uses regular.
- Pictures taken of the windows do not show the system blur behind a window, so Frost can only be judged on screen.

## Left to the builder

The blur material, the exact opacities, and where the slider's row sits within the Skins page.
