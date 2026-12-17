#!/bin/sh
# Packs the Windows app and makes its installer, in the Windows CI, in an MSYS2 shell (MINGW64 for x64, CLANGARM64
# for ARM64). Three steps:
#   sh tools/win_package.sh app <Qt app build folder> <pack folder>
#       X52Pro.exe with the Qt and runtime libraries it needs, for the machine it was built on.
#   sh tools/win_package.sh resources <Windows plugin .xpl> <resources folder>
#       What the app installs (the plugin, ready-made profiles, guides, skins), as the Mac app carries them in its
#       bundle. The same for both machines: the plugin is always x64, as X-Plane for Windows is.
#   sh tools/win_package.sh driver <driver folder>
#       libusb-win32's x64 driver files for the installer's optional screen-and-lights step: libusb0.sys,
#       libusb0.dll, the console filter tool and the licences. Fetched from the project's release by version and
#       checked against its SHA-256 (the files are not kept in this repository). Needs curl, unzip, sha256sum.
#   sh tools/win_package.sh installer <x64 pack> <arm64 pack> <resources folder> <driver folder> <out folder>
#       One installer holding both packs; it installs the one that matches the PC (installer/X52Pro.iss).
set -eu
mode=$1
shift

# Copies into $1 every DLL the programs and libraries there load from MSYS2's own bin folder, and what those load,
# read from their import tables (nothing is run, so it works the same for x64 and ARM64).
copy_runtime() {
    dir=$1
    bindir=${MINGW_PREFIX:?run this in an MSYS2 MINGW64 or CLANGARM64 shell}/bin
    dump=$(command -v llvm-objdump || command -v objdump)
    while :; do
        added=0
        for name in $(find "$dir" -name '*.exe' -o -name '*.dll' | while read -r f; do
                          "$dump" -p "$f" | sed -n 's/^[[:space:]]*DLL Name: *//p'
                      done | tr -d '\r' | sort -u); do
            if [ ! -f "$dir/$name" ] && [ -f "$bindir/$name" ]; then
                cp "$bindir/$name" "$dir/"
                added=1
            fi
        done
        [ $added = 1 ] || break
    done
}

# The libusb-win32 release the driver step carries. To move to another, change the version and the SHA-256 that
# GitHub shows for the release's libusb-win32-bin-<version>.zip, and look at the signature report in the CI log.
LIBUSB_VERSION=1.4.0.2
LIBUSB_SHA256=00004c92cdb99be36e17fb2377165eb97e63b48ba895bfc04a642ea9c3e26d94

case $mode in
app)
    build=$1
    pack=$2
    rm -rf "$pack" && mkdir -p "$pack"
    cp "$build/X52Pro.exe" "$pack/"
    deploy=$(command -v windeployqt6 || command -v windeployqt-qt6 || command -v windeployqt || true)
    [ -n "$deploy" ] || { echo "windeployqt was not found (it comes with Qt 6.5 or later's qtbase)" >&2; exit 1; }
    "$deploy" --release --qmldir src/qt/qml --no-translations --no-system-d3d-compiler --no-opengl-sw "$pack/X52Pro.exe"
    copy_runtime "$pack"
    echo "Libraries in $pack:"
    ls "$pack"/*.dll
    ;;
resources)
    xpl=$1
    res=$2
    rm -rf "$res" && mkdir -p "$res/profiles" "$res/guides"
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
    ;;
driver)
    dest=$1
    tmp=$(mktemp -d)
    zip=$tmp/libusb-win32-bin-$LIBUSB_VERSION.zip
    curl -fsSL -o "$zip" \
        "https://github.com/mcuee/libusb-win32/releases/download/release_$LIBUSB_VERSION/libusb-win32-bin-$LIBUSB_VERSION.zip"
    echo "$LIBUSB_SHA256  $zip" | sha256sum -c - || { echo "libusb-win32 $LIBUSB_VERSION does not match its SHA-256" >&2; exit 1; }
    unzip -q "$zip" -d "$tmp/x"
    rm -rf "$dest" && mkdir -p "$dest"
    # The x64 files, wherever the zip keeps its amd64 folder.
    for f in libusb0.sys libusb0.dll install-filter.exe; do
        src=$(find "$tmp/x" -ipath '*amd64*' -iname "$f" | head -n 1)
        [ -n "$src" ] || { echo "No $f for amd64 in libusb-win32 $LIBUSB_VERSION" >&2; find "$tmp/x" | head -80 >&2; exit 1; }
        cp "$src" "$dest/$f"
    done
    for f in COPYING_LGPL.txt COPYING_GPL.txt AUTHORS.txt; do
        src=$(find "$tmp/x" -iname "$f" | head -n 1)
        [ -n "$src" ] && cp "$src" "$dest/$f"
    done
    [ -f "$dest/COPYING_LGPL.txt" ] || { echo "The libusb-win32 licence is missing from the zip" >&2; exit 1; }
    rm -rf "$tmp"
    echo "libusb-win32 $LIBUSB_VERSION in $dest:"
    ls -l "$dest"
    ;;
installer)
    x64=$1
    arm64=$2
    res=$3
    driver=$4
    out=$5
    version=$(tr -d ' \r\n' < VERSION)
    mkdir -p "$out"
    for p in "$x64" "$arm64"; do
        [ -f "$p/X52Pro.exe" ] || { echo "No X52Pro.exe in $p" >&2; exit 1; }
    done
    [ -f "$res/X52Pro.xpl" ] || { echo "No plugin in $res" >&2; exit 1; }
    [ -f "$driver/libusb0.sys" ] || { echo "No libusb-win32 driver in $driver (run the driver step first)" >&2; exit 1; }
    iscc=""
    for c in "/c/Program Files (x86)/Inno Setup 6/ISCC.exe" "/c/Program Files/Inno Setup 6/ISCC.exe"; do
        [ -f "$c" ] && iscc=$c
    done
    [ -n "$iscc" ] || { echo "Inno Setup 6 not found"; exit 1; }
    # MSYS2 would turn the /Q and /D switches into paths: leave every argument as written, with Windows paths.
    MSYS2_ARG_CONV_EXCL='*' "$iscc" /Q "/DVersion=$version" "/DSourceX64=$(cygpath -w "$PWD/$x64")" \
        "/DSourceArm64=$(cygpath -w "$PWD/$arm64")" "/DResources=$(cygpath -w "$PWD/$res")" \
        "/DDriver=$(cygpath -w "$PWD/$driver")" \
        "/DOutDir=$(cygpath -w "$PWD/$out")" "$(cygpath -w "$PWD/installer/X52Pro.iss")"
    ls -la "$out"
    ;;
*)
    echo "usage: win_package.sh app|resources|driver|installer ..." >&2
    exit 1
    ;;
esac
