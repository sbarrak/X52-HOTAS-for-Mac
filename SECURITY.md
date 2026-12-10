# Security policy

To report a vulnerability, please use GitHub's private reporting:
**Security → Report a vulnerability** on this repository. Please do not open a public
issue for security problems.

This is a hobby project maintained on a best-effort basis. The app runs locally, is not
signed with a paid Apple developer account or a Windows code-signing certificate, and on the
Mac needs the Accessibility/Input Monitoring permissions only to read the stick and send
keystrokes.

## Signed releases

Every release file (the Mac disk image and the Windows installer) comes with a `.sig` file: an
Ed25519 signature made with the project's own key, which never leaves the maintainer's Mac.
Before the app installs an update it checks the download against this public key, built into
the app (also in [`assets/update-public-key.txt`](assets/update-public-key.txt)):

```
NN10VdJU+80obrSE1Dei+sxucrG2V28OtRXX5Fynpvw=
```

To check a download yourself on a Mac, put the file and its `.sig` side by side and, in a copy of
this repository:

```bash
make build/x52sign
./build/x52sign verify assets/update-public-key.txt ~/Downloads/X52-Pro-2.1.0.dmg
```

It prints `Good signature` or `BAD signature`. The same works for `X52-Pro-2.1.0-Setup.exe`. The
`.sig` holds the signature in base64 over the whole file, so any Ed25519 tool can check it with the
key above.
