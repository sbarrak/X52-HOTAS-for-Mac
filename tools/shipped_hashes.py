#!/usr/bin/env python3
"""Writes assets/shipped-files.txt: the SHA-256 of every file a release up to 2.0.3 put into Documents/X52 Pro.

Those releases noted no fingerprints, so this is how the app tells an unedited guide or skin from one the user
changed. Run once; later releases record fingerprints as they install, so the list does not grow.
"""
import hashlib
import pathlib
import subprocess

LAST = (2, 0, 3)
root = pathlib.Path(__file__).resolve().parent.parent


def git(*args):
    return subprocess.run(["git", "-C", str(root), *args], check=True, capture_output=True).stdout


blobs = set()
for tag in git("tag", "--list", "v*").decode().split():
    if tuple(int(n) for n in tag[1:].split(".")) > LAST:
        continue
    for line in git("ls-tree", "-r", "-z", tag).split(b"\0"):
        if not line:
            continue
        meta, path = line.split(b"\t", 1)
        path = path.decode()
        shipped = (path.startswith("skins/") or (path.startswith("docs/mapping/") and path.endswith(".pdf"))
                   or (path.startswith("docs/manual/") and path.endswith(".docx")))
        if shipped:
            blobs.add(meta.split()[2].decode())

sums = sorted(hashlib.sha256(git("cat-file", "blob", b)).hexdigest() for b in blobs)
(root / "assets/shipped-files.txt").write_text("".join(s + "\n" for s in sums))
print(f"{len(sums)} files")
