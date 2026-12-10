#include "host.h"

#include <vector>

#include <QCoreApplication>
#include <QDateTime>
#include <QDesktopServices>
#include <QDir>
#include <QElapsedTimer>
#include <QFile>
#include <QFileInfo>
#include <QImageReader>
#include <QOperatingSystemVersion>
#include <QProcess>
#include <QSettings>
#include <QSysInfo>
#include <QTemporaryDir>
#include <QUrl>
#include <QUuid>
#include <QWindow>

#include "backdrop.h"
#include "bridge.h"

#ifdef _WIN32
#include <windows.h>
#include <tlhelp32.h>
#endif

namespace {

QElapsedTimer& sinceStart() {
    static QElapsedTimer t;
    if (!t.isValid()) t.start();
    return t;
}

// The settings: the system's place normally, a file in the sandbox when trying the app out.
QSettings& store() {
    static QSettings* s = [] {
        QByteArray box = qgetenv("X52_SANDBOX");
        if (!box.isEmpty()) return new QSettings(QString::fromUtf8(box) + "/settings.ini", QSettings::IniFormat);
        return new QSettings();
    }();
    return *s;
}

QString forward(QString p) { return QDir::fromNativeSeparators(p); }

}  // namespace

Host::Host(QObject* parent) : QObject(parent) {
    sinceStart();
    sandbox_ = forward(QString::fromUtf8(qgetenv("X52_SANDBOX")));
    home_ = sandbox_.isEmpty() ? forward(QDir::homePath()) : sandbox_ + "/home";
    // X52_RESOURCES names them while developing; otherwise they sit beside the program (Windows) or in the bundle (Mac).
    QString given = forward(QString::fromUtf8(qgetenv("X52_RESOURCES")));
    if (!given.isEmpty()) {
        resources_ = given;
    } else {
        QString dir = forward(QCoreApplication::applicationDirPath());
#ifdef __APPLE__
        resources_ = QDir(dir + "/../Resources").absolutePath();
#else
        resources_ = dir + "/resources";
#endif
    }
    // Asked once, before anything is saved (as the Mac app does).
    const bool prefs = store().contains("profileKey") || store().contains("xplaneFolder") || store().contains("skin");
    usedBefore_ = x52_used_before(home_.toUtf8().constData(), prefs ? 1 : 0) != 0;
}

QString Host::supportDir() const {
#ifdef _WIN32
    return home_ + "/AppData/Roaming/X52Pro";   // as setup's supportDir() (src/platform/setup.cpp)
#else
    return home_ + "/Library/Application Support/X52Pro";
#endif
}

QString Host::version() const { return QStringLiteral(X52_VERSION); }

QString Host::platform() const {
#ifdef _WIN32
    return "windows";
#else
    return "mac";
#endif
}

// Windows 11 22H2 and newer draw Acrylic behind a window (backdrop.cpp); the Mac build is for designing the pages.
bool Host::glassAvailable() const {
#ifdef _WIN32
    return QOperatingSystemVersion::current() >= QOperatingSystemVersion::Windows11_22H2;
#else
    return true;
#endif
}

QString Host::systemVersion() const { return QSysInfo::prettyProductName(); }

QVariant Host::setting(const QString& key, const QVariant& fallback) const { return store().value(key, fallback); }
void Host::setSetting(const QString& key, const QVariant& value) { store().setValue(key, value); }
void Host::removeSetting(const QString& key) { store().remove(key); }
bool Host::flag(const QString& key, bool fallback) const {
    const QVariant v = store().value(key);
    return v.isValid() ? v.toBool() : fallback;
}

bool Host::exists(const QString& path) const { return !path.isEmpty() && QFileInfo::exists(path); }
bool Host::makeDir(const QString& path) const { return QDir().mkpath(path); }

bool Host::copyFile(const QString& from, const QString& to) const {
    if (QFileInfo::exists(to) && !QFile::remove(to)) return false;
    return QFile::copy(from, to);
}

bool Host::openFolder(const QString& path) const { return QDesktopServices::openUrl(QUrl::fromLocalFile(path)); }

bool Host::showFile(const QString& path) const {
#ifdef _WIN32
    return QProcess::startDetached("explorer.exe", {"/select,", QDir::toNativeSeparators(path)});
#else
    return QProcess::startDetached("open", {"-R", path});
#endif
}

bool Host::openUrl(const QString& url) const { return QDesktopServices::openUrl(QUrl(url)); }

QString Host::urlToPath(const QUrl& url) const { return forward(url.toLocalFile()); }

QString Host::readText(const QString& path) const {
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly)) return QString();
    return QString::fromUtf8(f.readAll());
}

bool Host::loginItem() const {
#ifdef _WIN32
    if (!sandbox_.isEmpty()) return store().value("sandboxLoginItem", false).toBool();
    QSettings run("HKEY_CURRENT_USER\\Software\\Microsoft\\Windows\\CurrentVersion\\Run", QSettings::NativeFormat);
    return run.contains("X52 Pro");
#else
    return false;
#endif
}

bool Host::setLoginItem(bool on) {
#ifdef _WIN32
    if (!sandbox_.isEmpty()) {   // a trial never changes what Windows starts
        store().setValue("sandboxLoginItem", on);
        return true;
    }
    QSettings run("HKEY_CURRENT_USER\\Software\\Microsoft\\Windows\\CurrentVersion\\Run", QSettings::NativeFormat);
    if (on)
        run.setValue("X52 Pro", "\"" + QDir::toNativeSeparators(QCoreApplication::applicationFilePath()) + "\" --hidden");
    else
        run.remove("X52 Pro");
    run.sync();
    return run.status() == QSettings::NoError;
#else
    (void)on;
    return false;
#endif
}

bool Host::applyGlass(QObject* window) const { return applyGlassBackdrop(qobject_cast<QWindow*>(window)); }

bool Host::reduceMotion() const {
#ifdef _WIN32
    BOOL animate = TRUE;
    SystemParametersInfoW(SPI_GETCLIENTAREAANIMATION, 0, &animate, 0);
    return !animate;
#else
    return false;
#endif
}

double Host::uptime() const { return sinceStart().elapsed() / 1000.0; }
double Host::now() const { return QDateTime::currentMSecsSinceEpoch() / 1000.0; }

QVariantList Host::callouts(const QVariantList& anchors, double left, double right, double split, double height,
                            double radius) const {
    std::vector<double> in, out(anchors.size());
    in.reserve(anchors.size());
    for (const QVariant& v : anchors) in.push_back(v.toDouble());
    QVariantList result;
    if (in.size() < 2) return result;
    x52_callouts(in.data(), int(in.size() / 2), left, right, split, height, radius, out.data());
    for (double d : out) result.append(d);
    return result;
}

QVariantMap Host::imageSize(const QString& path) const {
    QImageReader r(path);
    const QSize s = r.size();
    return {{"width", s.isValid() ? s.width() : 0}, {"height", s.isValid() ? s.height() : 0}};
}

QUrl Host::fileUrl(const QString& path) const { return path.isEmpty() ? QUrl() : QUrl::fromLocalFile(path); }

bool Host::xplaneRunning() const {
#ifdef _WIN32
    HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if (snap == INVALID_HANDLE_VALUE) return false;
    PROCESSENTRY32W e;
    e.dwSize = sizeof(e);
    bool found = false;
    for (BOOL ok = Process32FirstW(snap, &e); ok && !found; ok = Process32NextW(snap, &e))
        found = QString::fromWCharArray(e.szExeFile).startsWith("X-Plane", Qt::CaseInsensitive);
    CloseHandle(snap);
    return found;
#else
    QProcess p;
    p.start("/usr/bin/pgrep", {"-f", "X-Plane.app/Contents/MacOS"});
    return p.waitForFinished(2000) && p.exitCode() == 0;
#endif
}

QString Host::moveToTrash(const QString& path) const {
    if (!QFileInfo::exists(path)) return QString();
    if (sandbox_.isEmpty()) {
        QFile f(path);
        return f.moveToTrash() ? QString() : path + ": could not be moved to the Recycle Bin";
    }
    const QString tmp = forward(QDir::tempPath());
    if (!path.startsWith(sandbox_ + "/") && !path.startsWith(tmp + "/")) return path + ": outside the sandbox";
    const QString bin = sandbox_ + "/trash";
    QDir().mkpath(bin);
    const QString to = bin + "/" + QUuid::createUuid().toString(QUuid::WithoutBraces) + " " + QFileInfo(path).fileName();
    return QDir().rename(path, to) ? QString() : path + ": could not be moved";
}

QString Host::forgetSettings() const {
    QSettings& s = store();
    const QString copy = forward(QDir::tempPath()) + "/X52 Pro settings.ini";
    QFile::remove(copy);
    {
        QSettings out(copy, QSettings::IniFormat);
        for (const QString& k : s.allKeys()) out.setValue(k, s.value(k));
        out.sync();
    }
    QString problem = moveToTrash(copy);
    s.clear();
    s.sync();
    return problem.isEmpty() ? QString() : "Settings: " + problem;
}

QString Host::uninstaller() const {
#ifdef _WIN32
    if (!sandbox_.isEmpty()) return QString();
    const QString path = forward(QCoreApplication::applicationDirPath()) + "/unins000.exe";
    return QFileInfo::exists(path) ? path : QString();
#else
    return QString();
#endif
}

bool Host::runUninstaller() const {
    const QString path = uninstaller();
    if (path.isEmpty()) return false;
    // It waits for this app to quit (the installer closes it otherwise); /SILENT: the questions were asked already.
    return QProcess::startDetached(QDir::toNativeSeparators(path), {"/SILENT"});
}
