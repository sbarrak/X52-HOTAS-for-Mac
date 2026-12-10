// The Home page of the skins that have one, each skin its own (DashboardTab in dashboard.swift).
import QtQuick

Loader {
    sourceComponent: App.skin.layout === "sidebar" ? navigator : App.skin.layout === "workbench" ? hangar : crystal
    Component { id: crystal; CrystalHome { onOpenPage: page => App.open(page) } }
    Component { id: navigator; NavigatorHome {} }
    Component { id: hangar; HangarHome {} }
}
