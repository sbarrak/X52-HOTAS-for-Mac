// The Windows app's update check and "Update and restart" (UpdateCheck in main.swift and updater.swift).
//
// The check asks GitHub for the releases and takes the newest one that carries the Windows installer
// (X52-Pro-<version>-Setup.exe and its .sig): a release made for the Mac alone is not offered here. "Update and
// restart" downloads both, checks the installer is signed with the project's key (the one the Mac app has) and
// holds the version the release names, then starts it and quits; the installer opens the new app when done.
// Any failure leaves the running app as it is. Nothing is downloaded or installed unless the person asks.
//
// X52_UPDATE_FEED=http://127.0.0.1:port/... stands in for GitHub in a test; only this computer can be named, and
// an update from there must still be signed with the key built into the app.
#pragma once
#include <QObject>
#include <QString>
#include <QVariantMap>

class QNetworkAccessManager;
class QNetworkReply;

class Updater : public QObject {
    Q_OBJECT
public:
    explicit Updater(QObject* parent = nullptr);
    // Asks GitHub. `checked` answers: {outcome: "newer" | "current" | "failed", version, page, installer,
    // signature, why}.
    Q_INVOKABLE void check();
    // Whether this copy can replace itself with that release: an installed app (not a build), the installer and
    // its signature are in the release, and the app has the public key.
    Q_INVOKABLE bool canUpdate(const QVariantMap& release) const;
    Q_INVOKABLE void start(const QVariantMap& release);
    Q_INVOKABLE void cancel();
    // A page or file address from a release is used only on github.com (or this computer in a test).
    Q_INVOKABLE bool trustedAddress(const QString& url) const;
signals:
    void checked(const QVariantMap& result);
    void progress(double fraction, const QString& text, bool cancellable);   // fraction < 0: no measure
    void failed(const QString& why, const QString& page);
    void installing();   // the installer has started; the app quits now
private:
    QNetworkReply* fetch(const QString& url);
    void downloaded(const QString& file, const QByteArray& data);
    QString check(const QString& installerPath, const QString& signatureText, const QString& version) const;
    QNetworkAccessManager* net_;
    QNetworkReply* busy_ = nullptr;
    QVariantMap release_;
    QString signature_;
    QString testFeed_;
};
