#include "tray.h"

#include <QAction>
#include <QApplication>
#include <QIcon>
#include <QMenu>
#include <QSystemTrayIcon>

Tray::Tray(QObject* parent) : QObject(parent) {
    menu_ = new QMenu();
    auto item = [this](const QString& title, const QString& what) {
        QAction* a = menu_->addAction(title);
        connect(a, &QAction::triggered, this, [this, what] { emit chosen(what); });
        return a;
    };
    status_ = menu_->addAction(QString());
    status_->setEnabled(false);
    menu_->addSeparator();
    QAction* version = menu_->addAction("X52 Pro " + QApplication::applicationVersion());
    version->setEnabled(false);
    item("About X52 Pro", "about");
    update_ = item("Check for updates...", "update");
    autoUpdate_ = item("Update automatically", "autoUpdate");
    autoUpdate_->setCheckable(true);
    item("Report a bug or give feedback...", "feedback");
    menu_->addSeparator();
    item("Open settings...", "open");
    item("Open pages editor...", "pages");
    item("Calibrate stick...", "calibrate");
    item("Open guides", "guides");
    item("Setup...", "setup");
    item("Use the Classic skin", "classic");
    item("Uninstall X52 Pro...", "uninstall");
#ifdef _WIN32
    login_ = item("Start with Windows", "login");
    login_->setCheckable(true);
#endif
    menu_->addSeparator();
    item("Quit X52 Pro", "quit");

    if (!QSystemTrayIcon::isSystemTrayAvailable()) return;
    icon_ = new QSystemTrayIcon(QApplication::windowIcon(), this);
    icon_->setToolTip("X52 Pro: click to open, right-click for the menu");
    icon_->setContextMenu(menu_);
    connect(icon_, &QSystemTrayIcon::activated, this, [this](QSystemTrayIcon::ActivationReason why) {
        if (why == QSystemTrayIcon::Trigger || why == QSystemTrayIcon::DoubleClick) emit chosen("open");
    });
    icon_->show();
}

Tray::~Tray() { delete menu_; }

void Tray::setStatus(const QString& text) {
    status_->setText(text);
    if (icon_) icon_->setToolTip("X52 Pro: " + text);
}
void Tray::setUpdateLine(const QString& text, bool on) {
    update_->setText(text);
    update_->setEnabled(on);
}
void Tray::setAutoUpdate(bool on) { autoUpdate_->setChecked(on); }
void Tray::setLoginItem(bool on) {
    if (login_) login_->setChecked(on);
}
bool Tray::available() const { return icon_ != nullptr; }
