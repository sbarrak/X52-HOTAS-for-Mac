// What the QML pages need from the system rather than from the stick: folders, saved settings, opening a folder or a web
// page, starting with Windows, the window's glass. The stick, the profiles and X-Plane go through `x52` (the C bridge,
// tools/gen_qt_bridge.py), as the Mac app's Swift does.
#pragma once
#include <QObject>
#include <QString>
#include <QStringList>
#include <QUrl>
#include <QVariant>

class QWindow;

class Host : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString home READ home CONSTANT)              // the user's folder (the sandbox's "home" in a sandbox)
    Q_PROPERTY(QString resources READ resources CONSTANT)    // what the app carries: X52Pro.xpl, profiles/, guides/, skins/
    Q_PROPERTY(QString supportDir READ supportDir CONSTANT)  // where profiles go when there is no X-Plane
    Q_PROPERTY(QString sandbox READ sandbox CONSTANT)        // X52_SANDBOX, "" normally
    Q_PROPERTY(QString version READ version CONSTANT)
    Q_PROPERTY(QString platform READ platform CONSTANT)      // "windows" or "mac"
    Q_PROPERTY(QString systemVersion READ systemVersion CONSTANT)
    Q_PROPERTY(bool usedBefore READ usedBefore CONSTANT)
    Q_PROPERTY(bool glassAvailable READ glassAvailable CONSTANT)   // the system can draw glass behind a window
public:
    explicit Host(QObject* parent = nullptr);

    QString home() const { return home_; }
    QString resources() const { return resources_; }
    QString supportDir() const;
    QString sandbox() const { return sandbox_; }
    QString version() const;
    QString platform() const;
    QString systemVersion() const;
    bool usedBefore() const { return usedBefore_; }
    bool glassAvailable() const;

    // Saved settings (the registry on Windows). In a sandbox they are kept in a file inside it.
    Q_INVOKABLE QVariant setting(const QString& key, const QVariant& fallback = QVariant()) const;
    Q_INVOKABLE void setSetting(const QString& key, const QVariant& value);
    Q_INVOKABLE void removeSetting(const QString& key);
    Q_INVOKABLE bool flag(const QString& key, bool fallback) const;   // a yes/no setting, whatever the store keeps it as

    Q_INVOKABLE bool exists(const QString& path) const;
    Q_INVOKABLE bool makeDir(const QString& path) const;
    Q_INVOKABLE bool copyFile(const QString& from, const QString& to) const;   // replaces `to`
    Q_INVOKABLE bool openFolder(const QString& path) const;
    Q_INVOKABLE bool showFile(const QString& path) const;    // the folder, with the file selected
    Q_INVOKABLE bool openUrl(const QString& url) const;
    Q_INVOKABLE QUrl fileUrl(const QString& path) const;   // a file as a URL for an Image (spaces, # and drive letters kept)
    Q_INVOKABLE QString urlToPath(const QUrl& url) const;    // from a file dialog
    Q_INVOKABLE QString readText(const QString& path) const;

    // Start with Windows (the Run key); the Mac's start at login belongs to the Swift app.
    Q_INVOKABLE bool loginItem() const;
    Q_INVOKABLE bool setLoginItem(bool on);

    // X-Plane is running (setup asks for a restart; uninstall waits for it to quit).
    Q_INVOKABLE bool xplaneRunning() const;
    // To the Recycle Bin (the Trash); in a sandbox, into its "trash" folder, and nothing outside the sandbox.
    // "" when done, else why not.
    Q_INVOKABLE QString moveToTrash(const QString& path) const;
    // Removes the app's settings; a copy of them goes to the Recycle Bin first. "" when done, else why not.
    Q_INVOKABLE QString forgetSettings() const;
    // The installer's uninstaller beside the program ("" when there is none, as in a build or on the Mac), and
    // starting it once the app has quit.
    Q_INVOKABLE QString uninstaller() const;
    Q_INVOKABLE bool runUninstaller() const;

    // The system's glass behind a window (Windows 11's Acrylic); false where there is none.
    Q_INVOKABLE bool applyGlass(QObject* window) const;
    Q_INVOKABLE bool reduceMotion() const;

    // Seconds since the app started, for the paces of the timer (as the Mac's systemUptime).
    // Where the numbers of a stick picture go, beside the device (x52_callouts): anchors are [x, y, x, y, ...].
    Q_INVOKABLE QVariantList callouts(const QVariantList& anchors, double left, double right, double split,
                                      double height, double radius) const;
    // The size of a picture file, {width, height} (0 when it cannot be read).
    Q_INVOKABLE QVariantMap imageSize(const QString& path) const;
    Q_INVOKABLE double uptime() const;
    Q_INVOKABLE double now() const;   // seconds since 1970

private:
    QString home_, resources_, sandbox_;
    bool usedBefore_ = false;
};
