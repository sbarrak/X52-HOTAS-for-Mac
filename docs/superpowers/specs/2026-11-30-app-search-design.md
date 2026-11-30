# Search in the X52 Pro app (design, approved 2026-11-30)

Status: approved and built in 1.9.0 (issue #145).

## Intent
Find anything in the app from one field at the top of the window, as in the design mockups. Version **1.9.0** (the
owner's choice). The mockups are not changed.

## Goals
- A full-width field at the very top of the main window saying "/help with search"; a click or Command-K opens it.
- Results from the real profile: tabs, buttons (name, number, screen name, what they run, every layer), lights, live
  lights, alarms, screen pages, settings, actions and profiles.
- Several words narrow the search; Up, Down or Tab move, Return opens, Escape closes.
- Typing /help opens a window listing everything findable, by group.
- Picking a setting opens its tab (scrolled to it where the tab scrolls); a live light or alarm opens expanded; a
  button is selected in its layer; a profile is switched to.
- Picking something Basic view hides switches to Advanced.

## Non-goals and anti-goals
- No search in the X-Plane plugin window.
- Searching never changes a profile. A ready-made profile is never altered by it.
- No new dependency; nothing sent anywhere.

## Approaches
1. Matching and the list of findable things in C++ (core), the field and panel in SwiftUI. Testable with the existing
   tests; settings names live in one list. **Recommended.**
2. Everything in Swift. Less code to bridge, but no automated tests for the app's Swift code.

The owner approved the behaviour; the split in 1 is the builder's call.

## Left to the builder
Layout details, ranking (matches in the name first), and the manual, README, in-app help and changelog updates.
