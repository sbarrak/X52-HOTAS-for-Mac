#!/bin/sh
# Packs the Windows app and makes its installer (run in the Windows CI, in MSYS2's MINGW64 shell, after the Qt app
# and the Windows plugin are built):
#   sh tools/win_package.sh <Qt app build folder> <Windows plugin .xpl> <out folder>
# The packed folder holds X52Pro.exe, the Qt and MinGW libraries it needs, and resources\ with what the app installs
# (the plugin, ready-made profiles, guides, skins), as the Mac app carries them in its bundle.
set -eu
build=$1
xpl=$2
out=$3
version=$(tr -d ' \r\n' < VERSION)
pack=build/winpack
rm -rf "$pack" && mkdir -p "$pack/resources/profiles" "$pack/resources/guides" "$out"

cp "$build/X52Pro.exe" "$pack/"
deploy=$(command -v windeployqt6 || command -v windeployqt-qt6 || command -v windeployqt || true)
[ -n "$deploy" ] || { echo "windeployqt was not found (it comes with Qt 6.5 or later's qtbase)" >&2; exit 1; }
"$deploy" --release --qmldir src/qt/qml --no-translations --no-system-d3d-compiler --no-opengl-sw "$pack/X52Pro.exe"
# The MinGW runtime and the other libraries the program and Qt's plugins load, taken from MSYS2.
for f in $(find "$pack" -name '*.exe' -o -name '*.dll'); do
    ldd "$f" | awk '/mingw64/ {print $3}'
done | sort -u | while read -r dll; do cp -n "$dll" "$pack/" ; done

res="$pack/resources"
cp "$xpl" "$res/X52Pro.xpl"
for f in profiles/*.x52; do if grep -q '^standard = 1' "$f"; then cp "$f" "$res/profiles/"; fi; done
cp -R assets/xplane-profile "$res/xplane-profile"
cp assets/shipped-files.txt "$res/"
cp docs/manual/X52-Pro-Manual.docx docs/mapping/*.pdf "$res/guides/"
cp -R skins "$res/skins"
cp assets/military-camouflage-background.png "$res/"
cp -R assets/weapons "$res/weapons"
cp ui-objects/squeeze-selector/values.json "$res/squeeze-values.json"
cp assets/update-public-key.txt "$res/"
cp templates/X52-Manual-Template.docx "$res/"
cp -R templates/light-icons "$res/light-icons"

iscc=""
for c in "/c/Program Files (x86)/Inno Setup 6/ISCC.exe" "/c/Program Files/Inno Setup 6/ISCC.exe"; do
    [ -f "$c" ] && iscc=$c
done
[ -n "$iscc" ] || { echo "Inno Setup 6 not found"; exit 1; }
# MSYS2 would turn the /Q and /D switches into paths: leave every argument as written, with Windows paths.
MSYS2_ARG_CONV_EXCL='*' "$iscc" /Q "/DVersion=$version" "/DSource=$(cygpath -w "$PWD/$pack")" \
    "/DOutDir=$(cygpath -w "$PWD/$out")" "$(cygpath -w "$PWD/installer/X52Pro.iss")"
ls -la "$out"
