# Update from inside the app: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use checkbox syntax.

**Goal:** one click updates the app, and an update never overwrites a guide or skin the user edited.

**Architecture:** the app downloads the release DMG and its `.sig`, checks them (CryptoKit Ed25519), swaps its own
bundle and reopens. Setup records a SHA-256 per installed file to tell edited files from shipped ones.

**Tech Stack:** Swift (AppKit, CryptoKit, Security), C++17 (CommonCrypto), hdiutil, Make.

**Spec:** `docs/superpowers/specs/2026-12-07-in-app-update-design.md`

## Global Constraints

- Version 2.1.0, issue #225, branch `feature/in-app-update`.
- No outside libraries; no Apple Developer Program.
- The private key is only in the login Keychain. Never in the project, never printed by an agent.
- A file the user created or edited is never overwritten or deleted.

## Review Focus

- A damaged or half download, or no network: the running app stays, a message offers the release page.
- App in a folder it cannot write, or run from the DMG: the button is **Open release page**.
- Swap fails midway: the old app is put back.
- A symbolic link where a guide goes: left alone.
- The user also edited the saved-beside copy: not overwritten.

### Task 1: Signing and checking

**Files:** create `src/app/signature.swift`, `tools/x52sign.swift`, `tests/test_signature.swift`; modify
`src/core/update.{h,cpp}`, `tests/test_core.cpp`, `Makefile`.

**Interfaces:**
- `func updateSignatureValid(_ data: Data, signature: String, publicKey: String) -> Bool` (base64 strings).
- `bool x52::acceptableUpdate(current, tag, myBundleId, bundleId, bundleVersion)`; bridge `x52_acceptable_update`.
- `x52sign keygen <public-key-file>`, `x52sign sign <file>` (writes `<file>.sig`), `x52sign backup`.
  `X52_SIGN_KEY_FILE` signs with a throwaway key in a file, for tests.
- `make signing-key`, `make signing-key-backup`; `make release` signs. Public key: `assets/update-public-key.txt`.

- [ ] Failing tests: good signature true; changed data, changed signature, other key, junk false. Same version,
  older, other bundle id, version not matching the tag all refused.
- [ ] Implement, `make test`, commit.

### Task 2: Keep edited guides and skins

**Files:** `src/mac/setup.{h,cpp}`, `tests/test_setup.cpp`, `src/app/bridge.{h,cpp}`, `src/app/setup.swift`,
`src/app/main.swift`, `tools/shipped_hashes.py`, `assets/shipped-files.txt`.

**Interfaces:**
- Record line `sum\t<sha256>\t<path>`: the shipped content last handled at that place.
- Resource `shipped-files.txt`: one SHA-256 per file any release up to 2.0.3 shipped into Documents.
- `Report::beside`; `x52_setup_report(3)`; `int x52_setup_last_choice(void)` (1 plugin, 2 profiles, 4 guides).
- Side copy name: `<stem> (<X52_VERSION>)<ext>`.

- [ ] Failing tests: edited file kept and new one beside; no side copy when the shipped file did not change;
  unedited updated; legacy file known by hash updated, unknown kept; setup not needed again afterwards; edited side
  copy and link left; edited unshipped skin stays; uninstall lists edited files as custom.
- [ ] Implement, generate the hash list, check it against an installed 2.0.3 folder (read only), `make test`, commit.
- [ ] Setup ticks the last choices and, opened after an update, starts at "What to install"; the result page lists
  the side copies.

### Task 3: The updater

**Files:** create `src/app/updater.swift`; modify `src/app/main.swift`, `Makefile`.

**Interfaces:** `UpdateCheck.Release { version, page, dmg: URL?, signature: URL? }`;
`Updater.canUpdate(_ r) -> Bool`; `Updater.shared.start(_ r)`. Test hooks: `X52_UPDATE_FEED` (127.0.0.1 only) and
`--update-now` (only with `X52_SANDBOX`).

- [ ] Window offers **Update and restart** / **Later**, else **Open release page**. Progress with **Cancel**.
- [ ] Download, check signature, mount, check app, `codesign --verify`, copy beside, swap, reopen.
- [ ] `make`, commit.

### Task 4: Documents and version

- [ ] `VERSION` 2.1.0, `CHANGELOG.md` (Added, Fixed), `README.md`, manual (`build_manual.js`, rebuild),
  `docs/install/read-me-first.txt`, release rule in `CLAUDE.md`.

### Task 5: Real update on this Mac

- [ ] Test copy with its own bundle identifier and a throwaway key, in `/Applications`, served from 127.0.0.1.
- [ ] Watch the windows; check no Gatekeeper question and no quarantine mark; wrong signature refused.
- [ ] Remove the test copy and its settings.

Needs the owner: `make signing-key` once, before the 2.1.0 release.
