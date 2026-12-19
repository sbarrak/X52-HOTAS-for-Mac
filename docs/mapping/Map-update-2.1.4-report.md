# Map update for the 2.1.4 profile changes (issue #261)

The Word maps in this folder were rebuilt for the profile changes of 2.1.4 (#257): helicopter lever and slider, engine
start and shut-down, and no more "X-Plane" in control cells.

## Method

- Back-up first: both map folders were copied before any edit (git-ignored `local-only/`).
- Each Word map was edited by script on its Word XML (`word/document.xml`), cell by cell. Every edit asserts that the
  cell holds the expected text before it changes it, and nothing else in the file is touched. No text was patched in
  place with `tools/patch_maps.py`.
- The PDFs were exported from the Word files with Microsoft Word (`tools/docx_to_pdf.sh`, one run for all files).

## Changes

| Maps | Change |
|---|---|
| All aircraft except the ASK 21 | Pinkie page, D row, Mode 1: tap "Auto-start engines", hold 400 ms "Shut down engines". |
| F-4 and F-14 | D row, Mode 1: tap keeps its job, hold 400 ms "Auto-start engines"; Mode 3: hold 400 ms "Shut down engines". |
| R22 and S-76C | Lever cells "Collective", slider cells "Throttle"; the axes and slider notes say what the plugin writes. |
| ASK 21 | Slider cells "Not assigned" (was "X-Plane"). |
| Maps with unassigned dials | "X-Plane joystick setup" is now "Not assigned" (cells and settings note). |

## Checks

- Every map was compared with its profile: the start and shut-down labels appear in a map exactly when its profile has
  them (all 19 aircraft with an engine; none for the ASK 21 glider), and the helicopter cells read Collective and Throttle.
- No control cell, dial cell or axes note says "X-Plane" any more. The remaining mentions are references and notes about
  the X-Plane model (lighting sources, manuals).
- `python3 tools/check_docx.py docs/mapping/*.docx`: no problems.
- Rendered pages looked at (F-14 page 1, Citation X page 2): tables fit and the page count did not change (7 pages).

## Not checked

- Every page of every map was not looked at; only the pages above and the page counts.
- `my_profiles/out/mapping/` was not rebuilt: its generator (`my_profiles/build_mine.py`) was already broken before this change.
- The engine start was not tried in the simulator.
