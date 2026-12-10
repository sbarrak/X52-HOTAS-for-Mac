# X52 Pro for X-Plane 12 on Apple Silicon (arm64).
#   make              build everything into bin/ and run the tests
#   make test         run the unit tests
#   make install-app  put the app in /Applications (it installs the plugin into X-Plane itself)
#   make install      copy the plugin straight into X-Plane
#   make release      bin/X52-Pro-<version>.dmg, ready to share (the version is in the VERSION file)
#   make win          the Windows plugin, bin/win/X52Pro/win_x64/X52Pro.xpl (needs MinGW-w64: brew install mingw-w64;
#                     part of `make` whenever MinGW-w64 is installed)
# Built programs land in bin/, intermediate files and test programs in build/.

# X-Plane keeps a list of its installs; use the first one, or set XPLANE="/path/to/X-Plane 12".
XPLANE ?= $(shell sed -n '1{p;q;}' "$$HOME/Library/Preferences/x-plane_install_12.txt" 2>/dev/null)
SDK     = third_party/XPSDK
ARCH    = -arch arm64 -mmacosx-version-min=12.0
CXX     = clang++
# MinGW-w64 tools for the Windows build; on Windows itself (MSYS2) they are plain g++, nm and dlltool.
WINCXX     = x86_64-w64-mingw32-g++
WINNM      = x86_64-w64-mingw32-nm
WINDLLTOOL = x86_64-w64-mingw32-dlltool
VERSION  = $(shell cat VERSION)
CXXFLAGS = -std=c++17 -O2 -Wall -Wextra $(ARCH) -fvisibility=hidden -DX52_VERSION='"$(VERSION)"'

CORE   = src/core/weapons.cpp src/core/profile.cpp src/core/mfd.cpp src/core/pages.cpp src/core/sidepages.cpp src/core/keys.cpp src/core/engine.cpp src/core/catalog.cpp src/core/xpjoy.cpp src/core/pagetree.cpp src/core/pageview.cpp src/core/axes.cpp src/core/update.cpp src/core/manual.cpp src/core/demo.cpp src/core/search.cpp src/core/skin.cpp src/core/refresh.cpp src/core/callouts.cpp src/core/squeeze.cpp
DOCX   = src/core/zipfile.cpp src/core/docxfill.cpp
MAC    = src/platform/x52device.cpp src/mac/usb_mac.cpp src/platform/x52input.cpp src/mac/hid_mac.cpp src/mac/keysend.cpp src/mac/xplane.cpp src/platform/simlink.cpp
PLUGIN = src/plugin/plugin.cpp src/plugin/ui.cpp src/plugin/store.cpp
AGENT  = src/app/agent.cpp src/plugin/store.cpp
SETUP  = src/platform/setup.cpp
KEYBOARD = src/app/keyboard.cpp
HEADERS = $(wildcard src/core/*.h src/platform/*.h src/plugin/*.h src/app/*.h)

XPDEFS = -DXPLM200=1 -DXPLM210=1 -DXPLM300=1 -DXPLM301=1 -DXPLM303=1 -DXPLM400=1 -DAPL=1 -DIBM=0 -DLIN=0 \
         -DGL_SILENCE_DEPRECATION
XPINC  = -I$(SDK)/CHeaders/XPLM -I$(SDK)/CHeaders/Widgets
FRAMEWORKS = -framework IOKit -framework CoreFoundation -framework ApplicationServices
BIN = bin
LSREGISTER = /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
XPL = $(BIN)/X52Pro.xpl

APP = $(BIN)/X52Pro.app
APPBIN = $(APP)/Contents/MacOS/X52Pro
APPSRC = src/app/bridge.cpp $(KEYBOARD) $(AGENT) $(SETUP) $(CORE) $(DOCX) $(MAC)

all: test $(XPL) $(BIN)/x52probe $(BIN)/x52manual app $(if $(shell command -v $(WINCXX)),win)

build/test_core: tests/test_core.cpp tests/check.h $(CORE) $(HEADERS)
	@mkdir -p build
	$(CXX) $(CXXFLAGS) -o $@ tests/test_core.cpp $(CORE)

build/test_manual: tests/test_manual.cpp tests/check.h $(CORE) $(DOCX) $(HEADERS)
	@mkdir -p build
	$(CXX) $(CXXFLAGS) -o $@ tests/test_manual.cpp $(CORE) $(DOCX) -lz

build/test_plugin: tests/test_plugin.cpp tests/fake_xplm.cpp tests/fake_xplm.h tests/check.h $(PLUGIN) $(CORE) $(MAC) $(HEADERS)
	@mkdir -p build
	$(CXX) $(CXXFLAGS) $(XPDEFS) $(XPINC) -DX52_NO_GL -DX52_NO_HID -o $@ tests/test_plugin.cpp tests/fake_xplm.cpp \
		$(PLUGIN) $(CORE) $(MAC) $(FRAMEWORKS)

build/test_agent: tests/test_agent.cpp tests/check.h $(AGENT) $(SETUP) src/app/bridge.cpp $(CORE) $(DOCX) $(MAC) $(HEADERS)
	@mkdir -p build
	$(CXX) $(CXXFLAGS) -o $@ tests/test_agent.cpp $(AGENT) $(SETUP) src/app/bridge.cpp $(CORE) $(DOCX) $(MAC) $(FRAMEWORKS) -lz

build/test_xplane: tests/test_xplane.cpp tests/check.h src/mac/xplane.cpp src/platform/xplane.h
	@mkdir -p build
	$(CXX) $(CXXFLAGS) -o $@ tests/test_xplane.cpp src/mac/xplane.cpp

build/test_simlink: tests/test_simlink.cpp tests/check.h src/platform/simlink.cpp src/platform/simlink.h
	@mkdir -p build
	$(CXX) $(CXXFLAGS) -o $@ tests/test_simlink.cpp src/platform/simlink.cpp

build/test_keyboard: tests/test_keyboard.cpp tests/check.h $(KEYBOARD) src/app/bridge.h
	@mkdir -p build
	$(CXX) $(CXXFLAGS) -o $@ tests/test_keyboard.cpp $(KEYBOARD) -framework AppKit -lobjc

build/test_setup: tests/test_setup.cpp tests/check.h $(SETUP) src/mac/xplane.cpp src/plugin/store.cpp $(CORE) $(HEADERS)
	@mkdir -p build
	$(CXX) $(CXXFLAGS) -o $@ tests/test_setup.cpp $(SETUP) src/mac/xplane.cpp src/plugin/store.cpp $(CORE)

build/test_signature: tests/test_signature.swift src/app/signature.swift
	@mkdir -p build
	swiftc -parse-as-library -o $@ tests/test_signature.swift src/app/signature.swift

# Signs releases for the app's own updater. The private key lives in the login Keychain.
build/x52sign: tools/x52sign.swift
	@mkdir -p build
	swiftc -o $@ tools/x52sign.swift

PUBKEY = assets/update-public-key.txt
signing-key: build/x52sign
	./build/x52sign keygen $(PUBKEY)
signing-key-backup: build/x52sign
	@./build/x52sign backup
signing-key-restore: build/x52sign
	@./build/x52sign restore $(PUBKEY)

build/test_ed25519: tests/test_ed25519.cpp tests/check.h src/platform/ed25519.cpp src/platform/ed25519.h
	@mkdir -p build
	$(CXX) $(CXXFLAGS) -o $@ tests/test_ed25519.cpp src/platform/ed25519.cpp

test: build/test_signature build/test_ed25519 build/x52sign build/test_setup build/test_core build/test_plugin build/test_agent build/test_xplane build/test_simlink build/test_manual build/test_keyboard
	./build/test_signature
	./build/test_ed25519
	sh tests/test_x52sign.sh ./build/x52sign ./build/test_ed25519
	./build/test_simlink
	./build/test_xplane
	./build/test_keyboard
	./build/test_setup
	./build/test_core
	./build/test_manual
	./build/test_plugin
	./build/test_agent

$(BIN)/x52manual: tools/x52manual.cpp $(CORE) $(DOCX) $(HEADERS)
	@mkdir -p $(BIN)
	$(CXX) $(CXXFLAGS) -o $@ tools/x52manual.cpp $(CORE) $(DOCX) -lz

$(BIN)/x52probe: tools/x52probe.cpp $(CORE) $(MAC) $(HEADERS)
	@mkdir -p $(BIN)
	$(CXX) $(CXXFLAGS) -o $@ tools/x52probe.cpp $(CORE) $(MAC) $(FRAMEWORKS)

$(XPL): $(PLUGIN) $(CORE) $(MAC) $(HEADERS) VERSION
	@mkdir -p $(dir $@)
	$(CXX) $(CXXFLAGS) $(XPDEFS) $(XPINC) -bundle -o $@ $(PLUGIN) $(CORE) $(MAC) \
		-F$(SDK)/Libraries/Mac -framework XPLM $(FRAMEWORKS) -framework OpenGL
	codesign --force --sign - $@

# The Windows plugin (x64), cross-built with MinGW-w64. X-Plane's import library is made from the X-Plane functions
# the plugin calls, so no Windows SDK download is needed. The C++ runtime is built in: the plugin needs only
# Windows's own DLLs and X-Plane's XPLM_64.dll.
WINDIR  = build/win
WINXPL   = $(BIN)/win/X52Pro/win_x64/X52Pro.xpl
WINSRC   = $(PLUGIN) $(CORE) src/platform/x52device.cpp src/platform/x52input.cpp \
           src/win/usb_win.cpp src/win/hid_win.cpp src/win/keysend.cpp
WINOBJ   = $(addprefix $(WINDIR)/obj/,$(notdir $(WINSRC:.cpp=.o)))
WINFLAGS = -std=c++17 -O2 -Wall -Wextra -DX52_VERSION='"$(VERSION)"' \
           $(subst -DAPL=1 -DIBM=0,-DAPL=0 -DIBM=1,$(XPDEFS)) $(XPINC)
win: $(WINXPL) $(BIN)/win/x52probe.exe
# The stick check without X-Plane (see tools/x52probe.cpp), for a first test on a Windows PC.
$(BIN)/win/x52probe.exe: tools/x52probe.cpp $(CORE) $(HEADERS) src/platform/x52device.cpp src/platform/x52input.cpp \
		src/win/usb_win.cpp src/win/hid_win.cpp
	@mkdir -p $(dir $@)
	$(WINCXX) -std=c++17 -O2 -static -s -o $@ tools/x52probe.cpp $(CORE) src/platform/x52device.cpp \
		src/platform/x52input.cpp src/win/usb_win.cpp src/win/hid_win.cpp -lhid -lsetupapi
$(WINXPL): $(WINSRC) $(HEADERS) VERSION
	@mkdir -p $(WINDIR)/obj $(dir $@)
	@for f in $(WINSRC); do echo "  windows: $$f"; \
		$(WINCXX) $(WINFLAGS) -c $$f -o $(WINDIR)/obj/$$(basename $$f .cpp).o || exit 1; done
	$(WINNM) -u $(WINOBJ) | grep -oE '__imp_XP[A-Za-z0-9_]+' | sed 's/__imp_//' | sort -u | \
		{ echo 'LIBRARY XPLM_64.dll'; echo EXPORTS; cat; } > $(WINDIR)/XPLM_64.def
	$(WINDLLTOOL) -d $(WINDIR)/XPLM_64.def -l $(WINDIR)/libXPLM_64.a
	$(WINCXX) -shared -static -static-libgcc -static-libstdc++ -s -o $@ $(WINOBJ) $(WINDIR)/libXPLM_64.a \
		-lopengl32 -lhid -lsetupapi

# The unit tests that run on Windows, built and run there (GitHub Actions, MSYS2):
#   make wintest WINCXX=g++ WINNM=nm WINDLLTOOL=dlltool
# On the Mac they can be built but not run. XPLM makes the test's own fake X-Plane functions local, not imported.
WINTESTS  = $(WINDIR)/test_core.exe $(WINDIR)/test_plugin.exe $(WINDIR)/test_manual.exe $(WINDIR)/test_simlink.exe \
            $(WINDIR)/test_winsetup.exe
WINTFLAGS = -std=c++17 -O1 -DX52_VERSION='"$(VERSION)"' -static
WINPLAT   = src/platform/x52device.cpp src/platform/x52input.cpp src/win/usb_win.cpp src/win/hid_win.cpp src/win/keysend.cpp
$(WINDIR)/test_core.exe: tests/test_core.cpp tests/check.h $(CORE) $(HEADERS)
	@mkdir -p $(WINDIR)
	$(WINCXX) $(WINTFLAGS) -o $@ tests/test_core.cpp $(CORE)
$(WINDIR)/test_manual.exe: tests/test_manual.cpp tests/check.h $(CORE) $(DOCX) $(HEADERS)
	@mkdir -p $(WINDIR)
	$(WINCXX) $(WINTFLAGS) -o $@ tests/test_manual.cpp $(CORE) $(DOCX) -lz
$(WINDIR)/test_plugin.exe: tests/test_plugin.cpp tests/fake_xplm.cpp tests/fake_xplm.h tests/check.h $(PLUGIN) $(CORE) $(WINPLAT) $(HEADERS)
	@mkdir -p $(WINDIR)
	$(WINCXX) $(WINTFLAGS) $(subst -DAPL=1 -DIBM=0,-DAPL=0 -DIBM=1,$(XPDEFS)) $(XPINC) -DXPLM -DX52_NO_GL -DX52_NO_HID \
		-o $@ tests/test_plugin.cpp tests/fake_xplm.cpp $(PLUGIN) $(CORE) $(WINPLAT) -lhid -lsetupapi
$(WINDIR)/test_simlink.exe: tests/test_simlink.cpp tests/check.h src/platform/simlink.cpp src/platform/simlink.h
	@mkdir -p $(WINDIR)
	$(WINCXX) $(WINTFLAGS) -o $@ tests/test_simlink.cpp src/platform/simlink.cpp -lws2_32
$(WINDIR)/test_winsetup.exe: tests/test_winsetup.cpp tests/check.h $(SETUP) src/win/xplane.cpp src/plugin/store.cpp $(CORE) $(HEADERS)
	@mkdir -p $(WINDIR)
	$(WINCXX) $(WINTFLAGS) -o $@ tests/test_winsetup.cpp $(SETUP) src/win/xplane.cpp src/plugin/store.cpp $(CORE)
wintest: $(WINTESTS)
	@for t in $(WINTESTS); do echo "== $$t"; ./$$t || exit 1; done

# The menu bar app: C++ compiled to one object, linked with the Swift window code.
app: bundle
build/AppIcon.icns: tools/make_icon.swift assets/AppIcon.png
	@mkdir -p build
	rm -rf build/AppIcon.iconset
	swift tools/make_icon.swift assets/AppIcon.png build/AppIcon.iconset
	iconutil -c icns build/AppIcon.iconset -o $@

SWIFT = src/app/main.swift src/app/setup.swift src/app/search.swift src/app/chrome.swift src/app/skins.swift src/app/picture.swift src/app/focus.swift src/app/glass.swift src/app/home.swift src/app/dashboard.swift src/app/crystalhome.swift src/app/frosthome.swift src/app/cockpithome.swift src/app/navigatorhome.swift src/app/navigator.swift src/app/hangarhome.swift src/app/hangar.swift src/app/military.swift src/app/armament.swift src/app/militaryhome.swift src/app/seethrough.swift src/app/squeeze.swift src/app/signature.swift src/app/updater.swift
$(APPBIN): $(SWIFT) src/app/Info.plist $(APPSRC) $(HEADERS) $(XPL) build/AppIcon.icns VERSION templates/X52-Manual-Template.docx assets/military-camouflage-background.png $(wildcard assets/weapons/*.png) $(wildcard templates/light-icons/*.png)
	@mkdir -p "$(APP)/Contents/MacOS" build/appobj
	cd build/appobj && $(CXX) $(CXXFLAGS) -mmacosx-version-min=13.0 -c $(addprefix ../../,$(APPSRC))
	swiftc -O -target arm64-apple-macos13.0 -import-objc-header src/app/bridge.h $(SWIFT) \
		build/appobj/*.o -lc++ -lz $(FRAMEWORKS) -o "$(APPBIN)"
	mkdir -p "$(APP)/Contents/Resources"
	cp $(XPL) "$(APP)/Contents/Resources/X52Pro.xpl"
	cp build/AppIcon.icns "$(APP)/Contents/Resources/AppIcon.icns"
	cp templates/X52-Manual-Template.docx "$(APP)/Contents/Resources/X52-Manual-Template.docx"
	rm -rf "$(APP)/Contents/Resources/light-icons" && cp -R templates/light-icons "$(APP)/Contents/Resources/light-icons"
	cp src/app/Info.plist "$(APP)/Contents/Info.plist"
	/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $(VERSION)" -c "Set :CFBundleVersion $(VERSION)" "$(APP)/Contents/Info.plist"

# The ready-made profiles and the guides the app installs. Copied every time (their names have spaces, so make
# cannot watch them), then the app is signed.
RES = $(APP)/Contents/Resources
build/%.pdf: docs/install/%.txt tools/make_text_pdf.swift
	@mkdir -p build
	swift tools/make_text_pdf.swift $< $@

bundle: $(APPBIN) build/uninstall-by-hand.pdf
	rm -rf "$(RES)/profiles" "$(RES)/guides" && mkdir -p "$(RES)/profiles" "$(RES)/guides"
	for f in profiles/*.x52; do if grep -q '^standard = 1' "$$f"; then cp "$$f" "$(RES)/profiles/" || exit 1; fi; done
	rm -rf "$(RES)/xplane-profile" && cp -R assets/xplane-profile "$(RES)/xplane-profile"
	cp assets/shipped-files.txt "$(RES)/"
	cp docs/manual/X52-Pro-Manual.docx docs/mapping/*.pdf "$(RES)/guides/"
	cp build/uninstall-by-hand.pdf "$(RES)/guides/Uninstall by hand.pdf"
	rm -rf "$(RES)/skins" && cp -R skins "$(RES)/skins"
	cp assets/military-camouflage-background.png "$(RES)/"
	rm -rf "$(RES)/weapons" && cp -R assets/weapons "$(RES)/weapons"
	cp ui-objects/squeeze-selector/values.json "$(RES)/squeeze-values.json"
	rm -f "$(RES)/update-public-key.txt"; if [ -f assets/update-public-key.txt ]; then cp assets/update-public-key.txt "$(RES)/"; fi
	codesign --force --sign - "$(APP)"
	@# Finder and the Dock keep an app's old icon until the app folder itself is newer and macOS is told about it.
	touch "$(APP)"
	-$(LSREGISTER) -f "$(APP)"

install-app: app
	-pkill -f "X52 Pro.app/Contents/MacOS/X52Pro"
	rm -rf "/Applications/X52 Pro.app"
	cp -R "$(APP)" "/Applications/X52 Pro.app"
	-$(LSREGISTER) -f "/Applications/X52 Pro.app"
	@echo "Installed /Applications/X52 Pro.app"

# Copy next to the old file and swap it in, so a running X-Plane is not disturbed.
install: $(XPL)
	@test -n "$(XPLANE)" -a -d "$(XPLANE)/Resources/plugins" || { echo 'X-Plane 12 not found: run make install XPLANE="/path/to/X-Plane 12"'; exit 1; }
	mkdir -p "$(XPLANE)/Resources/plugins/X52Pro/mac_x64"
	cp $(XPL) "$(XPLANE)/Resources/plugins/X52Pro/mac_x64/X52Pro.xpl.new"
	mv -f "$(XPLANE)/Resources/plugins/X52Pro/mac_x64/X52Pro.xpl.new" "$(XPLANE)/Resources/plugins/X52Pro/mac_x64/X52Pro.xpl"
	@echo "Installed to $(XPLANE)/Resources/plugins/X52Pro"

# The disk image people download: the app (it carries the plugin, profiles and guides), a shortcut to
# Applications to drag it to, and the first steps.
DMG = $(BIN)/X52-Pro-$(VERSION).dmg
release: app build/read-me-first.pdf build/x52sign
	@test -f $(PUBKEY) || { echo 'No signing key yet: run make signing-key first.'; exit 1; }
	rm -rf $(BIN)/X52-Pro*.zip $(BIN)/X52-Pro*.dmg $(BIN)/X52-Pro*.dmg.sig build/dmg && mkdir -p build/dmg
	cp -R $(APP) "build/dmg/X52 Pro.app"
	ln -s /Applications build/dmg/Applications
	cp build/read-me-first.pdf "build/dmg/Read me first.pdf"
	hdiutil create -quiet -volname "X52 Pro $(VERSION)" -srcfolder build/dmg -fs HFS+ -format UDZO -ov $(DMG)
	rm -rf build/dmg
	./build/x52sign sign $(DMG)
	@echo "Made $(DMG) and $(DMG).sig: attach both to the release"

# The Windows installer, made by the Windows CI (installer/X52Pro.iss), fetched from a run and signed here with the
# same key as the disk image, so the Windows app's updater accepts it: make windows-release RUN=<run id>
WINSETUP = $(BIN)/X52-Pro-$(VERSION)-Setup.exe
windows-release: build/x52sign
	@test -n "$(RUN)" || { echo 'Give the Windows CI run that built this version: make windows-release RUN=<run id>'; exit 1; }
	@test -f $(PUBKEY) || { echo 'No signing key yet: run make signing-key first.'; exit 1; }
	rm -rf build/wininstaller $(WINSETUP) $(WINSETUP).sig && mkdir -p build/wininstaller $(BIN)
	gh run download $(RUN) -n X52Pro-windows-installer -D build/wininstaller
	@test -f "build/wininstaller/X52-Pro-$(VERSION)-Setup.exe" || { echo 'That run did not make the $(VERSION) installer.'; exit 1; }
	cp "build/wininstaller/X52-Pro-$(VERSION)-Setup.exe" $(WINSETUP)
	./build/x52sign sign $(WINSETUP)
	./build/x52sign verify $(PUBKEY) $(WINSETUP)
	@echo "Made $(WINSETUP) and $(WINSETUP).sig: attach both to the release"

clean:
	rm -rf build $(BIN)

.PHONY: all test install clean app bundle win wintest install-app release windows-release signing-key signing-key-backup signing-key-restore
