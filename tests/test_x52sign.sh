#!/bin/sh
# The signing tool with throwaway keys kept in files (never the Keychain): make, restore, sign.
set -u
tool=$1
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

if [ $failed -eq 0 ]; then echo "x52sign: all passed"; else echo "x52sign: $failed failed"; exit 1; fi
