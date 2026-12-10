#!/bin/sh
# The signing tool with throwaway keys kept in files (never the Keychain): make, restore, sign, verify. With a
# second argument (build/test_ed25519), the Windows updater's check must agree with it on the same files.
set -u
tool=$1
cxx=${2:-}
d=$(mktemp -d) || exit 1
trap 'rm -rf "$d"' EXIT
failed=0
check() { if ! eval "$1"; then echo "    FAIL $2"; failed=$((failed + 1)); fi; }
export X52_SIGN_KEY_FILE="$d/key"
"$tool" keygen "$d/pub" >/dev/null
saved=$(cat "$d/key")
echo data > "$d/file" && "$tool" sign "$d/file" >/dev/null

check '! echo "$saved" | "$tool" restore "$d/pub" >/dev/null 2>&1' "an existing key is not replaced"
rm "$d/key"
other=$(head -c 32 /dev/urandom | base64)
check '! echo "$other" | "$tool" restore "$d/pub" >/dev/null 2>&1' "a key that does not match the public key is refused"
check '! echo "not a key" | "$tool" restore "$d/pub" >/dev/null 2>&1' "junk is refused"
check '[ ! -e "$d/key" ]' "nothing is stored after a refusal"
out=$(echo " $saved " | "$tool" restore "$d/pub" 2>&1)
check '[ "$(cat "$d/key")" = "$saved" ]' "the saved key comes back"
check 'case "$out" in *"$saved"*) false ;; *) true ;; esac' "the key is not printed"
check '"$tool" sign "$d/file" >/dev/null' "and it signs again"

check '"$tool" verify "$d/pub" "$d/file" >/dev/null' "verify accepts what it signed"
cp "$d/file.sig" "$d/good.sig"
echo more >> "$d/file"
check '! "$tool" verify "$d/pub" "$d/file" >/dev/null 2>&1' "verify refuses a changed file"
"$tool" keygen "$d/pub2" >/dev/null 2>&1 || true   # refused: a key exists; make a second one apart
X52_SIGN_KEY_FILE="$d/key2" "$tool" keygen "$d/pub2b" >/dev/null
cp "$d/good.sig" "$d/file.sig"; head -n 1 "$d/file" > "$d/orig"; mv "$d/orig" "$d/file"   # back as signed
check '"$tool" verify "$d/pub" "$d/file" >/dev/null' "verify accepts it again once back as it was"
check '! "$tool" verify "$d/pub2b" "$d/file" >/dev/null 2>&1' "verify refuses another key"
if [ -n "$cxx" ]; then
    head -c 300000 /dev/urandom > "$d/big"   # an installer-sized file, near enough
    "$tool" sign "$d/big" >/dev/null
    check '"$cxx" "$d/pub" "$d/big" "$d/big.sig"' "the C++ check accepts the tool's signature"
    check '! "$cxx" "$d/pub2b" "$d/big" "$d/big.sig"' "the C++ check refuses another key"
    printf x >> "$d/big"
    check '! "$cxx" "$d/pub" "$d/big" "$d/big.sig"' "the C++ check refuses a changed file"
fi

if [ $failed -eq 0 ]; then echo "x52sign: all passed"; else echo "x52sign: $failed failed"; exit 1; fi
