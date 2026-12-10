// The X52 Pro app for Windows, in Qt and QML. It also builds on the Mac, where its pages are designed and checked
// against the Swift app; the Mac's own app stays the Swift one.
//
// The QML reaches the stick, the profiles and X-Plane through `X52` (every x52_ call of src/app/bridge.h, made by
// tools/gen_qt_bridge.py) and the system through `Host`; both come from the module X52Native.
#include <QApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQuickWindow>
#include <QtQml>

#include "host.h"
#include "tray.h"
#include "updater.h"
#include "x52bridge.h"

int main(int argc, char** argv) {
    QApplication app(argc, argv);   // widgets only for the tray icon and its menu
    QApplication::setOrganizationName("serbar");
    QApplication::setApplicationName("X52Pro");
    QApplication::setApplicationDisplayName("X52 Pro");
    QApplication::setApplicationVersion(X52_VERSION);
    QApplication::setWindowIcon(QIcon(":/qt/qml/X52Pro/icons/app.png"));
    QApplication::setQuitOnLastWindowClosed(false);   // closing the window leaves the app in the tray, as on the Mac

    static X52Bridge bridge;
    static Host host;
    qmlRegisterSingletonInstance("X52Native", 1, 0, "X52", &bridge);
    qmlRegisterSingletonInstance("X52Native", 1, 0, "Host", &host);
    Tray tray;   // not static: its menu is a widget, gone before the application is
    qmlRegisterSingletonInstance("X52Native", 1, 0, "Tray", &tray);
    Updater updater;   // not static: its network work ends with the app
    qmlRegisterSingletonInstance("X52Native", 1, 0, "Updater", &updater);

    QQmlApplicationEngine engine;
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app, [] { QCoreApplication::exit(1); },
                     Qt::QueuedConnection);
    engine.loadFromModule("X52Pro", "Main");
    if (engine.rootObjects().isEmpty()) return 1;
    const int code = app.exec();
    x52_stop();
    return code;
}
