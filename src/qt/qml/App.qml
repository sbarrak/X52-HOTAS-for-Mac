// The app's state, as the Mac app's Model (src/app/main.swift) and its skins (src/app/skins.swift): what the stick and
// the profile in use are doing, which page is open, and the actions the pages call. Everything real is done by the C
// bridge (`X52`, the same calls as the Swift app's); this only keeps what the window shows and when to read it again.
pragma Singleton
import QtQuick
import X52Native

QtObject {
    id: app

    // ---- The stick and the plugin (refresh() reads them)
    property bool connected: false
    property bool isPro: true
    property bool pluginActive: false
    property bool pluginEnabled: true
    property int mode: 1
    property bool shift: false
    property bool lightsPinkie: false   // Lights page: editing the pinkie-held colours
    property int revision: -1
    property string error: ""
    property string held: ""
    property string moved: ""
    property var screen: ["", "", ""]
    property var profiles: ["default"]
    property string key: "default"
    property string folder: ""
    property string xplane: ""          // the X-Plane 12 folder in use ("" when none was found)
    property string lastDeleted: ""
    property string customTemplate: Host.setting("manualTemplate", "")
    property bool isStandard: false
    property bool canUndo: false
    property bool canRedo: false
    property var standardKeys: []
    property int pluginState: 0         // 0 not installed, 1 out of date, 2 up to date
    property string pluginMessage: ""
    property bool loginItem: false
    property bool demoRunning: false
    property int pressed: 0             // the latest button pressed on the stick (0: none yet)
    property double pressedAt: 0        // when (uptime), so a repeated press shows again
    property var alarmStates: []
    property var ledsNow: []
    // The Military Home's armament display: missile, gun, bomb ({buttons, names, action, hold, layer, down, presses})
    property var weapons: []
    property var weaponOrders: []
    property var weaponsAsked: [-1]
    property var axes: []               // {name, percent, text, raw, moving, usage}, while Axes or a live Home shows
    property var calibration: []
    property bool calibrating: false
    property var calLive: ({})          // usage -> {value, lo, hi, min, max}
    property bool calibrationOpen: false
    property var liveStatus: ({})
    property int tried: -1
    property int masterTried: -1
    property int brightTried: -1
    property var pagePreview: ["", "", ""]
    property bool pagePreviewLive: false

    // ---- What the window shows
    property int tab: 6                 // the page: 6 Buttons, 0 Lights, 1 Live, 2 Alarms, 3 Screen, 8 Pages, 5 Master, 7 Axes, 4 Test, 9 Skins
    property bool overview: false       // Home instead of a page
    property bool advanced: false       // Basic or Advanced; the app always opens in Basic
    property bool searchOpen: false
    property string reveal: ""
    property bool slideForward: true
    property bool slides: false
    property int btn: 1                 // the button chosen on the Buttons page
    property int btnLayer: 0            // 0 any mode, 1..3 mode, 4..6 mode + pinkie
    property var liveOpen: []
    property var liveChecked: []
    property string liveNotice: ""
    property var alarmOpen: []
    property var alarmChecked: []
    property string alarmNotice: ""
    property string importNote: ""
    property bool importOpen: false      // the import panel is showing
    property string importFrom: ""       // the X-Plane joystick profile chosen to import from
    property string importName: ""       // name for the new profile
    property int side: 0                 // the photo shown: 0 stick, 1 throttle, 2 throttle top
    property bool pictureView: Host.flag("pictureView", true)
    onPictureViewChanged: Host.setSetting("pictureView", pictureView)
    onTabChanged: clearOpen = false
    property bool clearOpen: false
    property bool inspectorHidden: false   // Navigator: the Buttons page's editor column hidden
    property var testLines: ["", "", ""]
    property string pageSel: ""
    property int wheelMode: 0
    property string pageNote: ""
    property bool pagesOpen: false
    property int calStep: 0
    property bool calTwistSkipped: false
    property string calProblem: ""
    property int slowTick: 0   // goes up every 2 s: for what can change outside the profile (X-Plane's files)
    property bool windowVisible: true   // set by the window: shown and not minimised

    // ---- Skins
    property var skins: []
    property string skinFolder: ""
    property string skinNotice: ""
    property string look: Host.setting("look", "")   // "auto", "light", "dark"; "": the skin's own
    readonly property var skin: skinOf(skinFolder)
    readonly property string lookInUse: skin.military ? "dark" : look === "" ? skin.appearance : look
    readonly property int shownPage: overview ? -1 : tab
    readonly property bool liveHome: overview && skin.liveHome

    // The dialogs the window offers (Main.qml sets it): askName, confirm, tell, chooseFolder, chooseFile, saveFile.
    property var ui: null

    readonly property var tabList: [[6, "Buttons"], [0, "Lights"], [1, "Live lights"], [2, "Alarms"], [3, "Screen & clock"],
        [8, "Pages"], [5, "Master & brightness"], [7, "Axes"], [4, "Test"], [9, "Skins"]]
    function visibleTabs(adv) {
        return adv ? tabList : tabList.filter(t => [6, 0, 2, 3, 7, 4, 9].indexOf(t[0]) >= 0)
    }
    function pageTitle(n) {
        if (n === -1) return "Home"
        const t = tabList.find(e => e[0] === n)
        return t ? t[1] : ""
    }

    // ---- Starting and the timer

    property string sandboxChoice: ""
    property string knownKey: ""
    property bool testOn: false
    property int pressSeen: 0
    property bool askingCopy: false
    property double ignoreCopyUntil: 0
    property double stickDone: 0
    property double refreshDone: 0
    property double listDone: 0
    property bool started: false

    function start() {
        // The folder chosen by hand if it is still an X-Plane, else the first one found.
        const chosen = Host.sandbox === "" ? Host.setting("xplaneFolder", "") : sandboxChoice
        X52.setup_init(Host.home, Host.resources)
        xplane = X52.valid_xplane(chosen) ? chosen : (X52.find_xplane().split("\n").filter(s => s !== "")[0] || "")
        refreshPlugin()
        Host.makeDir(Host.supportDir)
        X52.start(xplane, Host.supportDir, Host.setting("profileKey", "default"))
        knownKey = X52.key()
        folder = X52.dir()
        loginItem = Host.loginItem()
        revision = -1
        testOn = false
        pressSeen = X52.press_seq()
        if (skinFolder === "") {
            const saved = Host.setting("skin", "")
            const first = X52.first_skin(saved, Host.usedBefore ? 1 : 0)
            if (saved === "" && first !== "Classic") Host.setSetting("skin", first)   // a new user's skin is kept at once
            skinFolder = first
        }
        reloadSkins()
        if (!started) { overview = skin.hasHome; tab = 6 }   // opening: Home, or Buttons where the skin has no Home
        started = true
        listDone = 0
        tick()
        timer.interval = 50
        timer.start()
    }

    function stop() {
        timer.stop()
        X52.stop()
    }

    // Whether the window can be seen, and whether what it shows moves with the App.
    function sight() {
        const visible = windowVisible || calibrationOpen || pagesOpen
        return { visible: visible, live: calibrationOpen || (windowVisible && (liveHome || (!overview && (tab === 4 || tab === 7)))) }
    }

    // One turn of the timer: the stick work and the window refresh, each at its own pace (core/refresh.h).
    function turn() {
        const see = sight()
        const stick = X52.interval(0, see.visible ? 1 : 0, see.live ? 1 : 0)
        const win = X52.interval(1, see.visible ? 1 : 0, see.live ? 1 : 0)
        const now = Host.uptime()
        if (now - stickDone >= stick * 0.8) { stickDone = now; X52.tick() }
        if (now - refreshDone >= win * 0.8) { refreshDone = now; refresh() }
        timer.interval = Math.max(16, Math.round(Math.min(stick, win) * 1000))
    }

    // A window appeared, disappeared or the page changed: read everything at once and take up the right pace.
    function sightChanged() {
        if (!timer.running) return
        refreshDone = 0; listDone = 0; stickDone = 0
        turn()
    }

    property Timer timer: Timer { repeat: true; onTriggered: app.turn() }

    function tick() { X52.tick(); refresh() }
    function readPage() { refresh() }

    // A press on the stick picks that button on the Buttons page (the mode dial and the pinkie cannot be programmed).
    function followPress() {
        const seq = X52.press_seq()
        if (seq === pressSeen) return
        const restarted = seq < pressSeen
        pressSeen = seq
        if (restarted) { pressed = 0; return }
        const b = X52.press_button()
        if (!X52.button_name(b).startsWith("Mode ")) { pressed = b; pressedAt = Host.uptime() }
        if ((tab === 6 || (liveHome && skin.layout === "workbench")) && b >= 1 && b <= 51 && !X52.button_reserved(b)) {
            if (btn !== b) btn = b
            const layer = X52.press_layer()
            if (btnLayer !== layer) btnLayer = layer
        }
    }

    // The Test page and a live Home report the control moved last; Home also follows the alarms.
    function watchPage() {
        const on = liveHome || (!overview && tab === 4)
        if (on !== testOn) { testOn = on; X52.test(on ? 1 : 0) }
        X52.alarms_watch(liveHome ? 1 : 0)
    }

    function same(a, b) { return JSON.stringify(a) === JSON.stringify(b) }
    // The weapons (ArmamentReader in armament.swift). Which buttons fire them and what they do can only change with the
    // profile, the stick's mode or the pinkie, so that is looked up then; every other refresh reads the buttons alone.
    function readWeapons() {
        const now = [revision, mode, shift ? 1 : 0]
        if (!same(now, weaponsAsked)) {
            weaponsAsked = now
            weaponOrders = [0, 1, 2].map(w => lookUpWeapon(w))
        }
        return weaponOrders.map(w => Object.assign({}, w, {
            down: w.buttons.some(b => X52.button_down(b) !== 0),
            presses: w.buttons.reduce((n, b) => n + X52.button_presses(b), 0) }))
    }
    function lookUpWeapon(weapon) {
        const found = { buttons: [], names: "", action: "", hold: "", layer: 1, down: false, presses: 0 }
        found.buttons = X52.weapon_buttons(weapon).split(" ").filter(s => s !== "").map(Number)
        found.names = found.buttons.map(b => X52.button_name(b)).join(" · ")
        if (found.buttons.length === 0) return found
        const m = Math.max(1, Math.min(3, mode))
        // With the pinkie held, a mode without a pinkie shift still does its plain action.
        const wanted = shift && X52.button_count(m, 1) >= 0 ? m + 3 : m
        const b = found.buttons[0]
        const layer = X52.bind_layer(b, wanted)
        found.layer = layer >= 0 ? layer : wanted
        if (layer < 0) return found
        found.action = X52.bind_summary(b, layer)
        if (X52.step_count(b, layer, 1) > 0) {
            const held = X52.bind_label(b, layer, 1)
            found.hold = "Hold: " + (held === "" ? "an action" : held)
        }
        return found
    }
    function put(name, value) { if (!same(app[name], value)) app[name] = value }

    // Reads what the window shows. Only what changed is set, so the pages are not redrawn ten times a second.
    function refresh() {
        if (X52.key() !== knownKey) { profileSwitched(); return }   // the plugin's choice was taken over
        followPress()
        watchPage()
        put("connected", X52.connected() !== 0)
        put("isPro", X52.is_pro() !== 0 || X52.connected() === 0)
        put("pluginActive", X52.plugin_active() !== 0)
        put("pluginEnabled", X52.plugin_enabled() !== 0)
        put("mode", X52.mode())
        put("shift", X52.shift() !== 0)
        put("error", X52.error())
        put("held", X52.held())
        put("moved", X52.moved())
        put("screen", [X52.screen(0), X52.screen(1), X52.screen(2)])
        put("revision", X52.revision())
        put("isStandard", X52.standard() !== 0)
        put("canUndo", X52.can_undo() !== 0)
        put("canRedo", X52.can_redo() !== 0)
        if (X52.copy_needed() && !askingCopy) {
            if (Host.uptime() < ignoreCopyUntil) X52.copy_cancel()   // the rest of the gesture just cancelled
            else { askingCopy = true; Qt.callLater(askCopyName) }
        }
        if (tab === 7 || liveHome) put("axes", parseAxes(X52.axes()))
        if (liveHome) {
            const n = X52.alarm_count(), states = []
            for (let i = 0; i < n; ++i) states.push(X52.alarm_state(i))
            put("alarmStates", states)
            const leds = []
            for (let l = 0; l < 11; ++l) leds.push(X52.led_now(l))
            put("ledsNow", leds)
        }
        put("weapons", liveHome && skin.military ? readWeapons() : [])
        if (tab === 7 || calibrationOpen) {
            put("calibration", X52.calibration().split("\n").filter(s => s !== ""))
            put("calibrating", X52.calibrating() !== 0)
        }
        if (calibrationOpen) put("calLive", parseCalLive(X52.calibration_live()))
        put("liveStatus", statusMap())
        put("demoRunning", X52.demo_running() !== 0)
        put("tried", X52.alarm_tried())
        put("masterTried", X52.master_tried())
        put("brightTried", X52.bright_tried())
        if (pagesOpen || tab === 8) {
            if (pageSel.startsWith("#")) {   // a built-in page
                const k = pageSel.slice(1)
                put("pagePreview", [0, 1, 2].map(l => X52.builtin_preview(k, l)))
                put("pagePreviewLive", false)
            } else {
                const i = pageIndex(pageSel)
                put("pagePreview", [0, 1, 2].map(l => X52.page_preview(i, l)))
                put("pagePreviewLive", X52.page_preview_live(i) !== 0)
            }
        }
        const now = Host.uptime()
        if (now - listDone >= 2) {
            listDone = now
            slowTick++
            put("profiles", X52.profiles().split("\n").filter(s => s !== ""))
            put("standardKeys", profiles.filter(k => X52.profile_standard(k) !== 0))
            put("key", X52.key())
            refreshPlugin()
        }
    }

    function parseAxes(text) {
        return text.split("\n").map(line => line.split("\t")).filter(f => f.length >= 6).map(f => ({
            name: f[0], percent: parseInt(f[1]) || 0, text: f[2], raw: f[3], moving: f[4] === "1", usage: parseInt(f[5]) || 0 }))
    }
    function axisPercent(usage) {   // 0..1, -1 without that control
        const a = axes.find(x => x.usage === usage)
        return a ? a.percent / 100 : -1
    }
    function parseCalLive(text) {
        const out = {}
        for (const line of text.split("\n")) {
            const f = line.split("\t").map(Number)
            if (f.length >= 6) out[f[0]] = { value: f[1], lo: f[2], hi: f[3], min: f[4], max: f[5] }
        }
        return out
    }

    // What X-Plane makes of the datarefs of the rows opened on the Live lights, Alarms or Master page.
    function statusKey(kind, index, which) { return kind * 100000 + index * 10 + which }
    function statusMap() {
        const d = {}
        if (tab === 5) {
            for (let i = 0; i < 2; ++i) for (let w = 0; w < 2; ++w) d[statusKey(2, i, w)] = X52.trg_status(2, i, w)
            for (let i = 0; i < 2; ++i) d[statusKey(3, i, 0)] = X52.bright_status(i)
            return d
        }
        if (tab !== 1 && tab !== 2) return d
        const kind = tab === 1 ? 0 : 1
        for (const i of (kind === 0 ? liveOpen : alarmOpen))
            for (let w = 0; w < 2; ++w) d[statusKey(kind, i, w)] = X52.trg_status(kind, i, w)
        return d
    }

    // ---- Actions the pages call

    function led(m, l) { return X52.get_led(m, l, lightsPinkie ? 1 : 0) }
    function setLed(m, l, colour) { X52.set_led(m, l, lightsPinkie ? 1 : 0, colour); tick() }
    function get(name) { return X52.get(name) }
    function set(name, value) {
        if (get(name) === value) return
        X52.set(name, value)
        tick()
    }
    function select(k) { X52.select(k); profileSwitched() }
    // The app got focus: read what the plugin or a text editor changed meanwhile.
    function sync() {
        if (!timer.running) return
        X52.sync()
        listDone = 0
        tick()
    }
    function profileSwitched() {
        knownKey = X52.key()
        Host.setSetting("profileKey", knownKey)
        key = knownKey
        profiles = X52.profiles().split("\n").filter(s => s !== "")
        standardKeys = profiles.filter(k => X52.profile_standard(k) !== 0)
        tick()
    }

    // A change to a ready-made profile: ask for the name of the copy it goes into (or drop it).
    function askCopyName() {
        if (!X52.copy_needed()) { askingCopy = false; return }
        if (!ui) { X52.copy_cancel(); askingCopy = false; return }
        ui.askName({
            title: "Save as a new profile",
            message: "“" + profileTitle(key) + "” is a ready-made profile: it is never changed, so you can always go back to it. "
                     + "Your change goes into a new profile of yours, which is used from now on instead (pick the ready-made one again to go back)."
                     + "\n\nCancel (or Escape) drops the change.",
            text: X52.copy_suggest(), action: "Save",
            accept: name => X52.copy_save(name),
            done: ok => {
                if (!ok) { X52.copy_cancel(); ignoreCopyUntil = Host.uptime() + 0.6 }
                askingCopy = false
                tick()
            }
        })
    }

    function newBlank() {
        ui.askName({
            title: "New blank profile",
            message: "Starts from scratch: no buttons, live lights or alarms, plain green lights and the built-in screen pages. "
                     + "The axis settings of “" + profileTitle(key) + "” are kept so the aircraft still flies. The profile in use now is not changed.",
            text: X52.blank_suggest(), action: "Create",
            accept: name => X52.blank_create(name),
            done: ok => { if (ok) { lastDeleted = ""; profileSwitched() } }
        })
    }
    function saveAsNew() { X52.copy_ask(); tick() }

    readonly property bool canDelete: key !== "default" && standardKeys.indexOf(key) < 0
    function deleteCurrent() {
        const k = key
        ui.confirm("Delete “" + profileTitle(k) + "”?",
                   "The profile goes away from the list. Undo delete brings it back until you delete another one.", "Delete", () => {
            const problem = X52.delete_profile(k)
            if (problem === "") lastDeleted = k
            else ui.tell("Not deleted", problem)
            profileSwitched()
        })
    }
    function undo() { if (X52.undo()) tick() }
    function redo() { if (X52.redo()) tick() }
    function undoDelete() {
        if (X52.restore_profile(lastDeleted)) lastDeleted = ""
        profileSwitched()
    }

    // Export manual: fills the manual template with the profile in use and saves it as a Word file.
    readonly property string builtInTemplate: Host.resources + "/X52-Manual-Template.docx"
    readonly property string manualTemplate: customTemplate !== "" && Host.exists(customTemplate) ? customTemplate : builtInTemplate
    function exportManual() {
        ui.saveFile("Save the manual for “" + profileTitle(key) + "”", profileTitle(key) + " - X52 Pro map.docx", "Word file (*.docx)", path => {
            const ok = X52.export_manual(key, manualTemplate, Host.resources + "/light-icons", path) !== 0
            const note = X52.export_message()
            if (ok) ui.tell("Manual saved", "Open it in Word to check it. For a PDF, use File > Save as PDF in Word." + (note ? "\n\n" + note : ""),
                            "Show in folder", () => Host.showFile(path))
            else ui.tell("The manual was not exported", note)
        })
    }
    function chooseManualTemplate() {
        ui.chooseFile("Choose a manual template (a Word file with tagged content controls)", "Word file (*.docx)", path => {
            customTemplate = path
            Host.setSetting("manualTemplate", path)
        })
    }
    function saveBuiltInTemplateCopy() {
        ui.saveFile("Save a blank copy of the built-in template", "My X52 Pro manual template.docx", "Word file (*.docx)", path => {
            if (Host.copyFile(builtInTemplate, path))
                ui.tell("Blank template copy saved", "Open it in Word and change what you like. The guide “Your own manual template” explains how the fields work.",
                        "Show in folder", () => Host.showFile(path))
            else ui.tell("The copy could not be saved", path)
        })
    }
    function useBuiltInTemplate() { customTemplate = ""; Host.removeSetting("manualTemplate") }

    readonly property string bundledPlugin: Host.resources + "/X52Pro.xpl"
    function refreshPlugin() { put("pluginState", xplane === "" ? 0 : X52.plugin_state(xplane, bundledPlugin)) }
    function installPlugin() {
        pluginMessage = X52.install_plugin(xplane, bundledPlugin)
        if (pluginMessage === "") pluginMessage = "Installed. Restart X-Plane to load it."
        refreshPlugin()
    }
    // The X-Plane folder confirmed in the setup window.
    function useXPlane(path) {
        pluginMessage = ""
        if (Host.sandbox === "") Host.setSetting("xplaneFolder", path); else sandboxChoice = path
        start()
    }
    function chooseXPlaneFolder() {
        ui.chooseFolder("Choose your X-Plane 12 folder", path => {
            if (!X52.valid_xplane(path)) { pluginMessage = "That folder is not an X-Plane 12 install (it has no Resources/plugins)."; return }
            useXPlane(path)
        })
    }
    function openGuides() {
        const dir = X52.setup_guides_dir()
        if (Host.exists(dir)) Host.openFolder(dir); else if (ui) ui.openSetup()
    }
    function openSkinsFolder() {
        const dir = X52.skins_dir()
        if (Host.exists(dir)) Host.openFolder(dir); else if (ui) ui.openSetup()
    }
    function setLoginItem(on) {
        if (!Host.setLoginItem(on)) error = "Start with Windows could not be changed."
        loginItem = Host.loginItem()
    }

    readonly property string layerText: shift ? "Pinkie + " + mode : "Mode " + mode
    readonly property string statusText: !pluginEnabled ? (connected ? "Stick connected, plugin off" : "Stick not connected, plugin off")
        : pluginActive ? "X-Plane is driving the stick (" + layerText + ")"
        : !connected ? "Stick not connected" : "Stick connected, " + layerText

    function profileTitle(k) { return k === "default" ? "Default (all aircraft)" : k.startsWith("aircraft-") ? k.slice(9) : k }
    function plural(n, word) { return n === 1 ? "1 " + word : n + " " + word + "s" }

    // ---- Pages (the screen pages of the profile)
    function pageIndex(id) {
        if (id === "") return -1
        const n = X52.page_count()
        for (let i = 0; i < n; ++i) if (X52.page_id(i) === id) return i
        return -1
    }

    // ---- Skins

    function skinOf(folder) {
        const s = skins.find(k => k.folder === folder && k.error === "")
        return s || classic
    }
    readonly property var classic: makeSkin(["Classic", "Classic", "classic", "auto", "", "", "", ""])
    function makeSkin(f) {
        const layout = f[2]
        return {
            folder: f[0], name: f[1], layout: layout, appearance: f[3], accent: f[4], error: f[5], seeThrough: f[6], theme: f[7],
            military: f[7] === "military",
            hasHome: layout !== "classic",
            liveHome: ["glass", "sidebar", "workbench"].indexOf(layout) >= 0,
            pictures: layout !== "classic",
            minWidth: layout === "classic" ? 900 : layout === "workbench" ? 1220 : 1120,
            minHeight: layout === "classic" ? 600 : layout === "workbench" ? 720 : 700,
            summary: f[7] === "military" ? "Military: camouflage, a head-up display and live weapons."
                : f[6] === "glass" ? (Host.platform === "windows" ? "Windows glass: what is behind the window shows through."
                                                                   : "Apple's glass: what is behind the window shows through.")
                : f[6] === "frost" ? "Frosted: what is behind shows through, softly blurred."
                : layout === "glass" ? "Pages fill the window, with a floating dock below."
                : layout === "sidebar" ? "A sidebar with every page, as in many apps."
                : layout === "workbench" ? "The stick stays on view beside the pages."
                : layout === "home" ? "A board of tiles with live previews; a page opens full window."
                : "The X52 Pro window as it has been."
        }
    }
    // Reads the skins folder again. The chosen skin missing: Classic is shown, and the choice is kept for when it is back.
    function reloadSkins() {
        const found = X52.skins(Host.glassAvailable ? 1 : 0).split("\n").map(l => l.split("\t")).filter(f => f.length === 8).map(makeSkin)
        if (!same(found, skins)) skins = found
        if (skinFolder === "Briefing" && !skins.some(k => k.folder === "Briefing")) {   // Briefing became Navigator
            skinFolder = "Navigator"
            Host.setSetting("skin", skinFolder)
        }
        const missing = skinFolder !== "Classic" && skin.folder !== skinFolder
        skinNotice = missing ? "The skin “" + skinFolder + "” cannot be used now, so Classic is shown." : ""
        if (overview && !skin.hasHome) overview = false
    }
    function chooseSkin(folder) {
        slides = false
        skinFolder = folder
        Host.setSetting("skin", folder)
        skinNotice = ""
        if (overview && !skin.hasHome) overview = false
    }
    function chooseLook(value) { look = value; Host.setSetting("look", value) }
    // How see-through the see-through skins are, in percent (one setting for all of them).
    property int seeThrough: X52.see_through(Number(Host.setting("seeThrough", -1)))
    function chooseSeeThrough(value) {
        const to = X52.see_through(value)
        if (to === seeThrough) return
        seeThrough = to
        Host.setSetting("seeThrough", to)
    }

    function position(n) { return tabList.findIndex(t => t[0] === n) }
    // Opens a page. Skins has a window of its own.
    function open(n) {
        if (n === -1) { showOverview(); return }
        if (n === 9) { if (ui) ui.openSkins(); return }
        slides = true
        slideForward = overview || position(n) >= position(tab)
        overview = false
        tab = n
        readPage()
        sightChanged()
    }
    function showOverview() {
        slides = true
        slideForward = false
        overview = true
        sightChanged()
    }
    function setAdvanced(on) {
        advanced = on
        if (!visibleTabs(on).some(t => t[0] === tab)) tab = 6
    }

    // Buttons 9 to 14 are the base toggles' two ways each: T1 to T6.
    function toggleName(button) { return button >= 9 && button <= 14 ? "T" + (button - 8) : "" }
    // The time or date at Greenwich, as the stick's clock shows it.
    function gmt(date, format) {
        const two = n => String(n).padStart(2, "0")
        const parts = { "HH": two(date.getUTCHours()), "mm": two(date.getUTCMinutes()), "dd": two(date.getUTCDate()),
                        "MM": two(date.getUTCMonth() + 1), "yy": two(date.getUTCFullYear() % 100) }
        return format.replace(/HH|mm|dd|MM|yy/g, k => parts[k])
    }
}
