# Squeeze selector

Status: movement and parameters chosen on 2026-12-01. Used by the mode indicator of Home Base, Glass Cockpit, Crystal and Frost (issue 160); also by the clicked segmented controls of the glass skins. Its values are set in the app (cog on the skin's card, Save / Drop changes); the simulator tool is dropped.

To build it into the app, follow [RULES.md](RULES.md).

## Description

A selector for choices that sit side by side. The choices are plain text. Only a rounded contour, with glass inside,
marks the selected one. When the selection changes, the contour travels to the new choice. At fixed places between the
choices it passes through a "squeeze area": the part of the contour inside that area gets thinner, and the rest keeps
its size.

Names for this kind of element: segmented control with a sliding selection indicator; the movement is often called
gooey or liquid.

## Behaviour

- Both sides of the contour leave and arrive together. Its width does not change between choices of equal width.
- Squeeze areas are centred between neighbouring choices and do not move. A jump over several choices passes each one.
- An area longer than the space reaches under the words. So that a resting contour stays complete, the squeeze then
  fades in as the contour leaves a choice and fades out as it arrives.
- The words are drawn on top and are never distorted.
- A new selection during a movement continues from where the contour is.
- It is meant for side-by-side choices only, not for lists stacked vertically.

## Chosen parameters

| Parameter (name in the simulator) | Value | Meaning |
|---|---|---|
| Movement | Squeeze | Narrowing at fixed places |
| Thinness (`thin`) | 0.70 | Share of the height removed at the middle of an area |
| Squeeze area (`neck`) | 60 pt | Length of each area |
| Duration (`duration`) | 1.50 s | Time of one movement |
| Space between (`gap`) | 4 pt | Distance between choices |
| Roundness (`radius`) | 19 pt | Corner radius: half the height, so the ends are round |
| Line width (`line`) | 2.5 pt | Thickness of the contour |
| Glass inside (`glass`) | On | Liquid Glass, tinted with the accent colour at 35 % |

Not used by this movement: Ends squeeze (0) and Stretch (0).

**To confirm:** the values were read from the demo while its "Slow motion" box was ticked, which makes a movement five
times longer (7.5 s). This record takes slow motion as a viewing aid, so the duration is 1.50 s.

### Fixed values in the source

| Value | Setting |
|---|---|
| Size of a choice | 80 x 38 pt for words, 38 x 38 pt for numbers |
| Labels | "Mode 1", "Mode 2", "Mode 3": 14 pt rounded; semibold when selected, otherwise regular and secondary |
| Timing curve | Smooth start and stop (fifth-degree "smootherstep") |
| Shape of the squeeze | Cosine, deepest at the middle of the area |
| Fade distance | 40 pt of travel (the two edges' distances added) from the nearest resting place |

The sizes above and the 60 pt area belong together. On smaller choices, scale the area and the space with them.

### macOS versions

Liquid Glass needs macOS 26. On macOS 13 to 15 the simulator fills the contour with a thin material instead; this has
not been viewed on those versions.

## Where it can be used

Reviewed against the five skins of version 2.0.0. Nothing has been changed.

| Skin | Place | Fit | Notes |
|---|---|---|---|
| Home Base | Mode 1 / 2 / 3 on the overview | Best | Same three words as the simulator; follows the stick's dial. Smaller (62 x 24 pt, 2 pt apart), always on a dark panel |
| Glass Cockpit | Mode 1 / 2 / 3, bottom right | Good | Numbers in 30 pt circles, 6 pt apart; follows the dial |
| Glass Cockpit | Page dock | Possible, more work | Widths differ (the selected page shows its name), group dividers, a colour per page |
| Hangar | Group pills (Assign, Lights, Display, Axes, Test, Skins) | Good, more work | Words with symbols, so the widths differ; one row that does not wrap, so its fit must be checked |
| Hangar | Page picker under the pills | Possible | A standard Mac segmented control; it would be replaced |
| Classic | Row of page tabs | Possible, more work | Different widths, and the row scrolls in a narrow window. Changes the original look |
| Navigator | Sidebar | No | The pages are stacked vertically |

Every skin, Navigator included, also has two- or three-way standard segmented controls that could be replaced:
Basic / Advanced, Pinkie released / held (Lights), and, on the Buttons page of every skin but Classic, the stick or
throttle side and (except in Hangar) Picture / List. Replacing a standard control means rebuilding what it gives for free: keyboard control,
focus display and VoiceOver.

Not suited: buttons that run an action (such as "Copy to all modes from"), the numbered marks on the pictures, tiles
and lists.

### To solve before use in the app

- Choices of different widths: the simulator only handles equal ones.
- "Reduce motion": move the contour without travel. "Reduce transparency": solid fill. Not in the simulator.
- The simulator redraws continuously; the app should redraw only during a movement.
- Keyboard control and VoiceOver labels.

## Simulator

Source: `simulator/SqueezeSelector.swift`. It opens with the chosen parameters and still offers the other movements
(Liquid, Bounce, Slide) for comparison. "Show squeeze areas" shades the areas.

Build it:

```sh
./simulator/build.sh
```

The app is then at `simulator/compiled/Squeeze Selector.app`.
