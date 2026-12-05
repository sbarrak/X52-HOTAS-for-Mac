# The app and the plugin share the profile in use

## Intent
With the app and X-Plane both running, picking a profile or changing a setting on either side shows on the other.
The app should not keep reading profile files on a timer.

## Goals
- A pick or an edit in the app reaches the plugin within about a second, also while X-Plane is in the background.
- A pick or an edit in the plugin (window, stick, aircraft change) shows in the app when it gets focus.
- Stick input in the app is read as before.

## Non-goals
- No live update of an app window that is visible but not focused (accepted trade-off).
- Changes to a ready-made profile are shared only once saved as a copy.

## Approaches
1. **Shared file; plugin checks once a second; app reads on focus (chosen).** No new connection, almost no cost.
2. Keep the app's once-a-second reads: simpler, but polling the owner wants gone.
3. File-system notifications or a direct connection: faster, more that can break.
4. Plugin reads only when X-Plane gets focus: the stick would not follow the app until the game is clicked.

## Behaviour
- `in-use.txt` in the profiles folder holds the key of the profile in use. Written (atomically) only when a side's
  selection changes.
- Latest selection wins. A pick made in the app counts in the plugin like a pick on the stick: it lasts until the
  aircraft changes. Loading another aircraft selects its profile (or Default).
- With the plugin not running the app keeps its own saved choice. When the plugin starts, its choice takes over;
  when it stops, the app reads the last shared choice once.
- The app reads on: focus, its menu opening, and the plugin starting or stopping. It still checks every second
  whether the plugin runs, so both never drive the stick.
- While the app waits for a name for a copy of a ready-made profile, it does not switch; it follows afterwards.
- An unknown or missing key in the file is ignored.

## Owner's check
A live check in X-Plane (parked aircraft) is the owner's to do.
