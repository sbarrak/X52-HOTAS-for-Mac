# UI objects

Interface elements designed for the app, one folder each. They are documented and tried out here before any skin uses
them.

| Object | What it is | Status |
|---|---|---|
| [Squeeze selector](squeeze-selector/README.md) | A contour that moves between side-by-side choices and is squeezed in the places between them | Rules approved; step 1 built into Home Base, Glass Cockpit, Crystal and Frost (mode indicator) |

Each folder holds:

- `README.md`: description, behaviour, chosen parameters and where it can be used
- `RULES.md`: the rules to follow when building it into the app
- `simulator/`: the source, its build script, and the compiled app in `compiled/` (not kept in git)
