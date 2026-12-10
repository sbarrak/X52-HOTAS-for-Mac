// The X52 Pro app for Windows, in Qt and QML. It also builds on the Mac, where its pages are designed and checked
// against the Swift app; the Mac's own app stays the Swift one.
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickWindow>

#include "backdrop.h"
#include "stickmodel.h"

int main(int argc, char** argv) {
    QGuiApplication app(argc, argv);
    QGuiApplication::setOrganizationName("serbar");
    QGuiApplication::setApplicationName("X52Pro");

    StickModel stick;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("stick", &stick);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app, [] { QCoreApplication::exit(1); },
                     Qt::QueuedConnection);
    engine.loadFromModule("X52Pro", "Main");
    if (engine.rootObjects().isEmpty()) return 1;

    auto* window = qobject_cast<QQuickWindow*>(engine.rootObjects().first());
    // With the system's glass behind it, the window leaves its background clear; otherwise it paints its own.
    if (window) window->setProperty("systemGlass", applyGlassBackdrop(window));

    stick.start();
    return app.exec();
}
