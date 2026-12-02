# Squeeze selector: rules for implementing it

Status: approved by the owner on 2026-12-01. Step 1 of "Order of work" is built (branch `feat/squeeze-selector`, issue 160): shared drawing code in `src/app/squeeze.swift`, values in `src/core/squeeze.cpp`, this folder's `values.json` copied into the app as `squeeze-values.json`; the mode indicators of Home Base and Glass Cockpit (so Crystal and Frost) use it. Step 3 was built too, for the segmented controls of the glass skins, and the in-app settings window (a cog on the skin's card) replaced step 2: its sliders set the values, Save keeps them in the support folder's `squeeze-values.json` (entries "Glass Cockpit", "Home Base" and "Controls"). The simulator tool is dropped.

Read this together with [README.md](README.md) (description, chosen parameters, skin review) and the working source,
[simulator/SqueezeSelector.swift](simulator/SqueezeSelector.swift). The repository's `CLAUDE.md` rules also apply.

## Intent

A selector for side-by-side choices in the app (not the plugin): a contour travels to the new choice and is squeezed in
the places between choices. The movement can be tuned in the simulator and reaches the app without rebuilding it.

## Scope

- The app only. Side-by-side choices only.
- A skin gets the movement only where it is listed as accepting it. Start with the Home Base mode selector; add another
  control only when the owner asks.
- The tool sets the movement and the glass look: transparency, frost, distortion and border.
- Not wanted: changing colours or themes from the tool. Each skin keeps its own colours; any colour change is made in
  that skin.
- The tool affects Glass Cockpit, Crystal, Frost and Home Base. Classic is never changed.
- Crystal and Frost use Glass Cockpit's layout. They get the same squeeze selector with Glass Cockpit's settings:
  one set of values for the three, with no entries of their own. A copied skin with that layout follows too.
- Their See-through setting stays separate: it does not change the selector's glass look, and the tool does not
  change it.

| Skin | Control | In the tool |
|---|---|---|
| Home Base | Mode 1 / 2 / 3 | Yes, first |
| Glass Cockpit | Mode 1 / 2 / 3 | Yes |
| Crystal, Frost | Mode 1 / 2 / 3 | Yes, follows Glass Cockpit |
| Glass Cockpit, Crystal, Frost | Page dock | Later, needs unequal widths |
| Hangar | Group pills, page picker | Later, if wanted: movement and border, frost off (flat design) |
| Navigator | Sidebar | No (vertical) |
| Classic | Page tabs | No (the owner keeps it as it is) |

## Fit the existing code

The code changes while other work goes on (see-through skins were being added when these rules were written).

- Before starting, read the current code, branch state and open work. The names, files and skins in these rules and in
  the simulator are a snapshot; adjust the implementation to what the code is then.
- Do not copy the simulator into the app as it is: fit it to the app's structure, drawing and settings.
- Do not break what works. Skins, controls and features outside this scope behave and look as before, including the
  see-through skins and their setting.
- `make` (build and tests) passes before every commit. Update a test only when the intended behaviour changed, never
  just to make it pass.
- If a rule here conflicts with the code or cannot be done safely, stop and tell the owner instead of forcing it.

## Movement rules

The source above is the reference; the app and the simulator use one shared copy of this drawing code.

1. The choices are plain text on top. Only the contour, with glass inside, marks the selection and moves.
2. Both sides leave and arrive together, on the fifth-degree "smootherstep" curve.
3. Squeeze areas are centred between neighbouring choices and never move. Only the part of the contour inside an area
   gets thinner (cosine, deepest at the middle). The rest keeps its size.
4. An area longer than the space reaches under the words. The squeeze then fades in with the contour's distance from the
   nearest resting place (both edges' distances added), so a resting contour is complete.
5. A jump over several choices passes through each area.
6. A new selection during a movement starts a new movement from where the contour is.
7. The movement follows every change of selection: click, keyboard or stick.
8. A control that only shows the stick's state stays that way: adding the movement does not make it settable.
9. Redraw only while moving (the simulator redraws all the time; the app must not).
10. "Reduce motion": change place without travel or squeeze. "Reduce transparency": solid fill.
11. macOS 26: Liquid Glass inside. macOS 13 to 15: thin material (not yet viewed there).
12. Keep keyboard control, focus display and VoiceOver labels.

## Values

### Movement (set by the tool, shared by all skins)

| Name | Standard | Meaning |
|---|---|---|
| `thinness` | 0.70 | Share of the height removed at the middle of an area |
| `area` | 0.71 | Length of an area, as a share of one step (choice width + space). 60 pt in the simulator |
| `fade` | 0.48 | Fade distance, as a share of one step. 40 pt in the simulator |
| `duration` | 1.50 | Seconds for one movement. See "To confirm" in the README |

Lengths are shares so that one value fits large and small controls. Example: Home Base (62 pt wide, 2 pt apart) gets an
area of about 45 pt.

### Glass look (set by the tool, standard values and per-skin differences)

| Name | Standard | Meaning |
|---|---|---|
| `frost` | `clear` | `off`, `clear` or `regular` Liquid Glass, or `material` (frosted). Steps, not a slider |
| `tint` | 0.35 | Strength of the accent tint in the glass; lower is more transparent |
| `border` | 2.5 | Thickness of the contour, in points |
| `borderOpacity` | 1.0 | Transparency of the contour |
| `distortion` | 0 | Bending of what is behind the contour. Unproven, see below |

- `distortion` needs a custom graphics effect (probably macOS 14 or later) and may not be able to bend what lies behind
  the control. Try it in the simulator first; leave it out if it cannot be done well. Words are never distorted.
- Frost and distortion show little over a flat background. Judge them in each skin's preview.

### Set by each skin, not by the tool

Size, space, roundness, font and all colours follow the skin; contour and tint use its accent. As a guide, the simulator
look: 80 x 38 pt choices, 4 pt apart, fully round ends.

## Values file

`values.json` in this folder. A skin entry holds only what differs from the standard values.

```json
{
  "standard": { "thinness": 0.70, "area": 0.71, "fade": 0.48, "duration": 1.50,
                "frost": "clear", "tint": 0.35, "border": 2.5, "borderOpacity": 1.0, "distortion": 0 },
  "skins": { "Home Base": { "duration": 1.0 } }
}
```

(The Home Base duration above only shows the format.)

- The build copies the file into the app.
- The app also reads a local copy in its support folder, which wins over the built-in one and is applied while the app
  runs, without a restart. Deleting the local copy returns to the built-in values.
- A missing, unreadable or out-of-range value falls back to the standard value in the code.

## Simulator tool

- A skin bar: "Standard" and each skin the tool affects.
- The preview uses the chosen skin's colours, size and light or dark appearance. It stands in for the control, not the
  whole window.
- Editing changes the preview at once and nothing else.
- **Save** writes the standard values or the chosen skin's differences to `values.json` and to the app's local copy.
  It is enabled only when there are unsaved changes. There is no separate "commit" step.
- **Revert** drops the unsaved changes.
- **Override** (per skin) is a test copy starting from the skin's current values. Only the simulator preview uses it; it
  is kept in a separate local file, survives restarts, and can be discarded. It never changes `values.json` or the app.
- Closing the window with unsaved changes asks first.
- Save does not make a git commit. `values.json` is committed like any other file, when the owner asks.

## Approaches

How saved values reach the app:

1. **At build time.** Simple and predictable; every change needs a rebuild.
2. **While running (chosen by the owner).** No rebuild after a change; more code for bad or missing values.

How a change is confirmed:

1. Commit, then Save (two states of one button). One more click and state, with nothing happening in between; "commit"
   also reads like a git commit.
2. **Save and Revert (chosen).** One action to keep changes, one to drop them.

## Order of work

1. Shared drawing code and the values file; the movement in the Home Base mode selector.
2. ~~The simulator tool: skin bar, Save, Revert, Override.~~ Dropped by the owner on 2026-12-02; the settings window in the app does this.
3. Other controls: done for Basic / Advanced, Picture / List, Stick / Throttle / Throttle top, Pinkie released / held and Only this test / AND / OR in Glass Cockpit, Crystal and Frost.

## Left to the builder

File and type names, where the shared code lives, how the app notices a changed local file, and the layout of the
simulator window.

## Checks

- Build and tests pass.
- Every skin still opens and works, the ones without the selector looking as before.
- Crystal and Frost checked on screen with See-through at its lowest and highest.
- Each changed control viewed in light and dark, at the smallest window width, with a click and with a mode change.
- A saved value appears in the running app; an override does not.
- "Reduce motion" and "Reduce transparency" tried.

## Older document

`docs/superpowers/specs/2026-12-01-gooey-selection-design.md` is an earlier draft (a filled box in Glass Cockpit). This
file replaces it; do not build from the draft.
