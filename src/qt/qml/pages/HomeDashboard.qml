// The Home page of the skins that have one, each skin its own (DashboardTab in dashboard.swift).
import QtQuick

Loader {
    // Navigator, Hangar, Military, Crystal (see-through glass), Frost (see-through frost), Glass Cockpit
    sourceComponent: App.skin.layout === "sidebar" ? navigator : App.skin.layout === "workbench" ? hangar
        : App.skin.seeThrough === "frost" && !App.skin.military ? frost
        : App.skin.military ? military : App.skin.seeThrough === "glass" ? crystal : cockpit
    Component { id: crystal; CrystalHome { onOpenPage: page => App.open(page) } }
    Component { id: navigator; NavigatorHome {} }
    Component { id: hangar; HangarHome {} }
    Component { id: cockpit; CockpitHome {} }
    Component { id: frost; FrostHome {} }
    Component { id: military; MilitaryHome {} }
}
