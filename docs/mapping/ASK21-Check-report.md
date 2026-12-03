# Schleicher ASK 21 map: B live light (#169)

Checked 2 December 2026 against `profiles/aircraft-ASK21.x52` and `profiles/tools/aircraft.py`.

## The error

The Live lights table (page 5) gave B's condition as "Flap handle deployment > 0.01". The profile's rule is `rule b > 0.01 amber green sim/cockpit2/controls/speedbrake_ratio`, and the generator describes it as "B: amber while airbrakes are out". The ASK 21 has no flaps.

## The change

In the Word map, that one cell now reads "Airbrake handle deployment > 0.01". The cell was changed with the python-docx document library and the Word file saved again; `tools/patch_maps.py` was not used. The PDF was exported from the saved Word file with LibreOffice 26.8 (development build), the program named in the previous PDF.

The profile, the generator and the plugin are unchanged. `profiles/tools/build_sheets.py` takes its live-light words from the generator and has no ASK 21 wording of its own.

## Checks

| Check | Result |
|---|---|
| `tools/check_docx.py` on the new Word file | 0 problems, 47 drawings |
| Word file parts compared with the previous file | 39 of 39 present; the only content change is the corrected text in `word/document.xml` |
| PDF text compared with the previous PDF | 7 pages in both; one line differs, on page 5 |
| PDF links and font families | unchanged |
| Pages rendered at 80 dpi and compared | pages 1 to 4, 6 and 7 identical; page 5 differs |
| Pages looked at | page 5 closely, all seven in an overview |

## Lights against the profile

| Map table | Profile lines | Result |
|---|---|---|
| Mode lights: Fire, A, B, i clutch, Throttle green in all modes | `leds 1` to `leds 3` | match |
| Mode lights: D, E, T1, T2, T3, H2 green / amber / red in Modes 1 / 2 / 3 | `leds 1` to `leds 3` | match |
| Pinkie uses the same mode lights | `ledsp 1` to `ledsp 3` | match |
| Live light Fire: parking brake > 0.5, green, otherwise off | `rule fire` | match |
| Live light B: amber when active, otherwise green | `rule b` colours | match |
| Live light B: condition | `rule b` dataref | was wrong, corrected |
| Alarm Stall: H2, red flashing, fast, all modes | `alarm pov` | match |
| Alarm Overspeed: T3, red flashing, fast, all modes | `alarm t3` | match |

A `blink` alarm flashes its first colour against off, so the red icon is right although the line also names amber.

## Other mentions of B and the airbrakes

The assignment tables (B "Airbrakes in", C "Airbrakes out"), the Axes note ("Use the lower i ring or B/C for airbrakes") and the aircraft systems table agree with `bind 4`, `bind 5` and `rotary_lower = 1`.

## Limits

This check covers the lights tables and the mentions of B's light. It is not a new check of every assignment, and not a flight test. The new Word file was not opened in Microsoft Word. The 1.7.1 report (`Map-update-report.md`) counted every ASK 21 row as matched; this cell shows that its count did not catch the wording of this condition.
