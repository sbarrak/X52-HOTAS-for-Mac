// The Home page of every skin but Classic (which has none) and Home Base (which has its own board). It takes a
// page's place, so each skin keeps its own frame (the dock, the sidebar, the bays) and gets a Home entry first in its
// page list. Each skin draws its own.
import AppKit
import SwiftUI

/// Command-[ goes Home, in the skins that have a Home page. (Home Base has its own button for it.)
struct HomeKey: View {
    @ObservedObject var m: Model
    var body: some View {
        Button("Home") { if m.skin.hasHome && m.skin.layout != "home" { m.showOverview() } }
            .keyboardShortcut("[", modifiers: .command)
            .focusable(false)
            .frame(width: 0, height: 0).opacity(0)
            .accessibilityHidden(true)
    }
}

struct DashboardTab: View {
    @ObservedObject var m: Model

    var body: some View {
        if m.skin.layout == "sidebar" { NavigatorHome(m: m) }
        else if m.skin.layout == "workbench" { HangarHome(m: m) }
        else if m.skin.military { MilitaryHome(m: m) }
        else if m.skin.seeThrough == "glass" { CrystalHome(m: m) }
        else if m.skin.seeThrough == "frost" { FrostHome(m: m) }
        else { CockpitHome(m: m) }
    }
}
