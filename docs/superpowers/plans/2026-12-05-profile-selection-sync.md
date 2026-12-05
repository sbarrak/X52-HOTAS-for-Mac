# Profile selection sync Implementation Plan

**Goal:** The app and the plugin use the same profile.
**Spec:** docs/superpowers/specs/2026-12-05-profile-selection-sync-design.md
**Architecture:** `Store` owns `in-use.txt`. The plugin publishes its key from `App::reload` and follows changes in its
once-a-second check. The app publishes from its pick paths and reads in a new `Agent::sync()`.

## Interfaces
- `std::string Store::inUse() const;` `bool Store::setInUse(const std::string&) const;` `long long Store::inUseStamp() const;`
- `void Agent::sync();` `void x52_sync(void);`

## Tasks
- [ ] Failing tests: tests/test_plugin.cpp (publishes, follows, ignores unknown, aircraft wins),
      tests/test_agent.cpp (publishes picks; sync follows only with the plugin; no timed reload; waits while a copy is
      pending), tests/test_setup.cpp (uninstall removes in-use.txt).
- [ ] Store, plugin, agent, bridge, setup; Swift calls sync on focus, menu and after Setup.
- [ ] DETAILS.md, manual, in-app text, CHANGELOG, VERSION 2.0.1; `make`; watch the app in a sandbox.

## Review Focus
Stale `in-use.txt` at startup; a pick right before an aircraft loads; the plugin switched off and on; a pending copy.
