// The page that is open, the same in every skin (PageContent in chrome.swift). `page` -1 is Home.
import QtQuick

Loader {
    id: content
    property int page: App.shownPage
    sourceComponent: {
        switch (page) {
        case -1: return home
        case 6: return buttons
        case 0: return lights
        case 1: return live
        case 2: return alarms
        case 3: return screen
        case 5: return master
        case 7: return axesPage
        case 8: return pages
        case 9: return skins
        default: return test
        }
    }
    Component { id: home; HomeDashboard {} }
    Component { id: buttons; ButtonsPage {} }
    Component { id: lights; LightsPage {} }
    Component { id: live; LivePage {} }
    Component { id: alarms; AlarmsPage {} }
    Component { id: screen; ScreenPage {} }
    Component { id: master; MasterPage {} }
    Component { id: axesPage; AxesPage {} }
    Component { id: pages; PagesPage {} }
    Component { id: skins; SkinsPage {} }
    Component { id: test; TestPage {} }
}
