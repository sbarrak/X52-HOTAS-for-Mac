// The X52 Pro app for Windows, in Qt and QML. It also builds on the Mac, where its pages are designed and checked
// against the Swift app; the Mac's own app stays the Swift one.
//
// The QML reaches the stick, the profiles and X-Plane through `X52` (every x52_ call of src/app/bridge.h, made by
// tools/gen_qt_bridge.py) and the system through `Host`; both come from the module X52Native.
#include <QApplication>
#include <QCryptographicHash>
#include <QIcon>
#include <QLocalServer>
#include <QLocalSocket>
#include <QMessageBox>
#include <QQmlApplicationEngine>
#include <QQuickWindow>
#include <QtQml>

#include "host.h"
#include "tray.h"
#include "updater.h"
#include "x52bridge.h"

namespace {

// One copy of the app at a time, as on the Mac: two would drive the same stick. A second start asks the first to
// show its window and ends. A test run (X52_SANDBOX) has a name of its own, so it never meets the real app.
QString instanceName() {
    const QByteArray who = qgetenv("USERNAME") + qgetenv("USER") + "|" + qgetenv("X52_SANDBOX");
    return "X52ProQt-" + QString::fromLatin1(QCryptographicHash::hash(who, QCryptographicHash::Sha256).toHex().left(16));
}

bool askRunningCopy(const QString& name) {
    QLocalSocket socket;
    socket.connectToServer(name);
    if (!socket.waitForConnected(500)) return false;
    socket.write("open\n");
    socket.waitForBytesWritten(500);
    return true;
}

}  // namespace

int main(int argc, char** argv) {
    QApplication app(argc, argv);   // widgets only for the tray icon and its menu
    QApplication::setOrganizationName("serbar");
    QApplication::setApplicationName("X52Pro");
    QApplication::setApplicationDisplayName("X52 Pro");
    QApplication::setApplicationVersion(X52_VERSION);
    QApplication::setWindowIcon(QIcon(":/qt/qml/X52Pro/icons/app.png"));
    QApplication::setQuitOnLastWindowClosed(false);   // closing the window leaves the app in the tray, as on the Mac

    const QString name = instanceName();
    if (askRunningCopy(name)) return 0;
    QLocalServer::removeServer(name);   // left behind by a copy that did not end cleanly
    QLocalServer single;
    single.listen(name);

    static X52Bridge bridge;
    static Host host;
    qmlRegisterSingletonInstance("X52Native", 1, 0, "X52", &bridge);
    qmlRegisterSingletonInstance("X52Native", 1, 0, "Host", &host);
    Tray tray;   // not static: its menu is a widget, gone before the application is
    qmlRegisterSingletonInstance("X52Native", 1, 0, "Tray", &tray);
    QObject::connect(&single, &QLocalServer::newConnection, &tray, [&single, &tray] {
        while (QLocalSocket* s = single.nextPendingConnection()) {
            QObject::connect(s, &QLocalSocket::disconnected, s, &QObject::deleteLater);
            emit tray.chosen("open");   // as a click on the tray icon
        }
    });
    Updater updater;   // not static: its network work ends with the app
    qmlRegisterSingletonInstance("X52Native", 1, 0, "Updater", &updater);

    QQmlApplicationEngine engine;
    // Qt's QML modules sit in qml\ beside the program (windeployqt puts them there), but MSYS2's Qt looks for them
    // in share\qt6\qml, which a packed app does not have: without this the window cannot be built.
    engine.addImportPath(QCoreApplication::applicationDirPath() + "/qml");
    // What goes wrong while the window is built, kept to tell the person (the program has no console).
    static QStringList problems;
    static QtMessageHandler previous = qInstallMessageHandler(
        [](QtMsgType type, const QMessageLogContext& context, const QString& message) {
            if (type != QtDebugMsg && type != QtInfoMsg && problems.size() < 12) problems << message;
            if (previous) previous(type, context, message);
        });
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app, [] { QCoreApplication::exit(1); },
                     Qt::QueuedConnection);
    engine.loadFromModule("X52Pro", "Main");
    if (engine.rootObjects().isEmpty()) {
        qInstallMessageHandler(previous);
        // Never end without a word: say why it cannot open.
        QMessageBox::critical(nullptr, "X52 Pro",
                              "X52 Pro could not open its window. Reinstalling it may help.\n\n" +
                                  problems.join("\n"));
        return 1;
    }
    qInstallMessageHandler(previous);
    problems.clear();
    const int code = app.exec();
    x52_stop();
    return code;
}
