// The tray icon and its menu: the Mac app's menu bar icon (main.swift, applicationDidFinishLaunching). A click
// opens the window; the menu lists the same things as the Mac's. QML is told what was chosen (`chosen`) and keeps
// the lines that change up to date.
#pragma once
#include <QObject>
#include <QString>

class QAction;
class QMenu;
class QSystemTrayIcon;

class Tray : public QObject {
    Q_OBJECT
public:
    explicit Tray(QObject* parent = nullptr);
    ~Tray() override;
    Q_INVOKABLE void setStatus(const QString& text);                 // the first line: the stick and X-Plane
    Q_INVOKABLE void setUpdateLine(const QString& text, bool on);   // "Check for updates..." or the new version
    Q_INVOKABLE void setAutoUpdate(bool on);
    Q_INVOKABLE void setLoginItem(bool on);
    Q_INVOKABLE bool available() const;
signals:
    // "open", "about", "update", "autoUpdate", "feedback", "pages", "calibrate", "guides", "setup", "classic",
    // "uninstall", "login", "quit"
    void chosen(const QString& what);
private:
    QSystemTrayIcon* icon_ = nullptr;
    QMenu* menu_ = nullptr;
    QAction* status_ = nullptr;
    QAction* update_ = nullptr;
    QAction* autoUpdate_ = nullptr;
    QAction* login_ = nullptr;
};
