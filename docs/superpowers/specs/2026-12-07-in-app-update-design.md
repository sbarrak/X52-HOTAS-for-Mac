# Update from inside the app (2.1.0, #225)

## Intent

Today the app checks GitHub once a day and only opens the release page. Each update means downloading the DMG and
dragging the app over by hand. From 2.1.0, one click does it. The first install stays the DMG.

## Goals

- One click updates the app; the person always chooses (**Update and restart** or **Later**).
- The update also brings the new plugin, ready-made profiles, guides and skins.
- Files the user created or edited are never overwritten or deleted by an update.
- No Apple Developer Program.

## Non-goals

- Silent or background installing.
- Removing the **Open Anyway** step of the first install (only notarization does that).
- Going back to an older version.
- Changing how profiles behave: ready-made ones are replaced, the user's own are never overwritten, and new button
  features still reach them when read, except on buttons the user programmed.

## Approaches

| Approach | For | Against |
|---|---|---|
| **Own small updater in the app** (chosen) | No outside component; uses what macOS has (URLSession, CryptoKit, hdiutil) | We have to test it ourselves |
| Sparkle (the usual Mac update library) | Well tested | A large outside component; a feed file to maintain |
| A script that downloads and installs | Least code | The person has to run it; no checks in the app |

## The update, as the person sees it

1. "A new version is available: X", with **Update and restart**, **Later** and the "See what is new" link.
   **Later** keeps the current version; the window returns another day, as now.
2. A progress indicator while it downloads and checks. **Cancel** is possible until the app is replaced.
3. The app reopens. If anything installed is out of date, setup opens at "what to install", with the last choices
   ticked (today it ticks all three) and the known X-Plane folder.
4. The result page lists what was updated and what was kept, and says to restart X-Plane.

## How it works

1. The release has two files: `X52-Pro-X.Y.Z.dmg` and `X52-Pro-X.Y.Z.dmg.sig`.
2. The app downloads both over HTTPS from GitHub into its cache folder.
3. It checks the Ed25519 signature of the DMG against the public key built into the app.
4. It mounts the DMG read-only and without showing it, and checks the app inside: same bundle identifier, the
   version the release names, newer than the running one, and a valid code signature. This stops an old signed
   release being offered as a new one.
5. It copies the new app beside the running one, swaps them by renaming, and removes the old one.
6. It quits and reopens the new app. (The app allows only one instance, so a small helper waits for it to quit.)

**When it cannot update itself** (running from the DMG or a translocated path, folder not writable, a release
without a signature file), the button is **Open release page**, as today.

**When a step fails**, the current app stays as it is, and a message says why and offers the release page. A failed
signature check also deletes the download.

**macOS approval:** a file the app downloads itself is normally not marked as coming from the internet, so
Gatekeeper should not ask again. This is not yet proven here and is the first thing to test. If it does ask, stop and
come back to the design.

## Signing key

- An Ed25519 pair made once with `make signing-key`. The private key is stored in the login Keychain only: never in
  the project folder, the repository or a file on a synced drive. The command refuses to replace an existing key.
- The public key is in the source.
- A second command shows the private key so the owner can back it up in a password manager. Only the owner runs it.
- `make release` signs the DMG and fails if there is no key. The release rule in `CLAUDE.md` then attaches both files.
- A lost key means one more drag-and-drop install with a new key.

## Guides and skins the user edited

Applies to what setup writes into `Documents/X52 Pro` (manual, button maps, skins).

- The install record keeps a fingerprint (SHA-256) of the shipped file last installed at each place.
- A file that still matches what was installed is replaced.
- A file that was edited is kept. If the new version ships something different, the new file is saved beside it with
  the version in its name, for example `X52-Pro-Manual (2.1.0).docx`. An edited skin stays in use.
- For installs from 2.0.3 and earlier, the app carries the fingerprints of every file earlier releases shipped
  (taken from the release tags), so an unedited old file is still recognised and updated. A file that matches none
  counts as edited. The generated "Uninstall by hand" PDF is the app's own and is always replaced.
- Setup opens by itself only when there is something it would write. An edited file whose new version has already
  been saved beside it does not make setup open again.
- A skin that is no longer shipped is removed only if unedited.
- Uninstall treats an edited file as the user's: kept, or moved to the Trash if they ask for that.

## Testing

- Tests: signature accepted and refused; wrong bundle identifier, wrong or older version refused; the keep-mine
  cases above against a made-up home folder.
- By hand, on a Mac: a test build updates to a newer one. Check that Gatekeeper does not ask, what macOS asks again
  (Documents), that **Start at login** survives, and the failure and fallback cases.
- Any test override of the release address still requires a valid signature.

## Also in this change

- `VERSION` 2.1.0, `CHANGELOG.md`, `README.md`, the manual, the read-me-first and in-app help.
- The wording fix in `docs/design/2026-11-17-pages-editor-handoff.md`.
- People on 2.0.3 install 2.1.0 by hand; updates are one click from then on.

## Left to the builder

Window layout, wording, file layout in code, and how the helper that reopens the app is written.
