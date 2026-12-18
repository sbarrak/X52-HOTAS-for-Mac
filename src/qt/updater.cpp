#include "updater.h"

#include <QCoreApplication>
#include <QCryptographicHash>
#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QProcess>
#include <QStandardPaths>
#include <QUrl>

#include "../core/update.h"
#include "../platform/ed25519.h"

#ifdef _WIN32
#include <windows.h>
#endif

namespace {

const char* kReleases = "https://api.github.com/repos/sbarrak/X52-HOTAS-for-Mac/releases?per_page=30";

QString resources() {
    QString given = QDir::fromNativeSeparators(QString::fromUtf8(qgetenv("X52_RESOURCES")));
    if (!given.isEmpty()) return given;
    const QString dir = QDir::fromNativeSeparators(QCoreApplication::applicationDirPath());
#ifdef __APPLE__
    return QDir(dir + "/../Resources").absolutePath();
#else
    return dir + "/resources";
#endif
}

QString publicKey() {
    QFile f(resources() + "/update-public-key.txt");
    return f.open(QIODevice::ReadOnly) ? QString::fromUtf8(f.readAll()).trimmed() : QString();
}

QString workDir() {
    return QStandardPaths::writableLocation(QStandardPaths::CacheLocation) + "/update";
}

// The version written into the installer (Inno Setup's VersionInfoVersion), "" when it cannot be read.
QString installerVersion(const QString& path) {
#ifdef _WIN32
    const std::wstring w = QDir::toNativeSeparators(path).toStdWString();
    DWORD ignored = 0;
    const DWORD size = GetFileVersionInfoSizeW(w.c_str(), &ignored);
    if (size == 0) return QString();
    QByteArray block(int(size), 0);
    if (!GetFileVersionInfoW(w.c_str(), 0, size, block.data())) return QString();
    VS_FIXEDFILEINFO* info = nullptr;
    UINT len = 0;
    if (!VerQueryValueW(block.data(), L"\\", reinterpret_cast<void**>(&info), &len) || !info) return QString();
    return QString("%1.%2.%3").arg(HIWORD(info->dwProductVersionMS)).arg(LOWORD(info->dwProductVersionMS))
        .arg(HIWORD(info->dwProductVersionLS));
#else
    (void)path;
    return QString();
#endif
}

}  // namespace

Updater::Updater(QObject* parent) : QObject(parent), net_(new QNetworkAccessManager(this)) {
    const QString feed = QString::fromUtf8(qgetenv("X52_UPDATE_FEED"));
    if (QUrl(feed).host() == "127.0.0.1") testFeed_ = feed;
}

bool Updater::trustedAddress(const QString& text) const {
    const QUrl url(text);
    if (!testFeed_.isEmpty() && url.host() == "127.0.0.1") return true;
    return url.scheme() == "https" && url.host() == "github.com";
}

QNetworkReply* Updater::fetch(const QString& url) {
    QNetworkRequest req{QUrl(url)};
    req.setRawHeader("Accept", "application/vnd.github+json");
    req.setRawHeader("User-Agent", "X52Pro/" + QCoreApplication::applicationVersion().toUtf8());
    req.setTransferTimeout(30000);
    // GitHub sends release files on from its own download host: followed, but only over https.
    req.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    return net_->get(req);
}

void Updater::check() {
    QNetworkReply* reply = fetch(testFeed_.isEmpty() ? QString(kReleases) : testFeed_);
    connect(reply, &QNetworkReply::finished, this, [this, reply] {
        reply->deleteLater();
        QVariantMap out;
        const int code = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        if (reply->error() != QNetworkReply::NoError && code == 0) {
            out["outcome"] = "failed";
            out["why"] = reply->errorString() + ".";
            emit checked(out);
            return;
        }
        if (code != 200) {
            out["outcome"] = "failed";
            out["why"] = QString("GitHub answered %1.").arg(code);
            emit checked(out);
            return;
        }
        const QJsonDocument doc = QJsonDocument::fromJson(reply->readAll());
        const QJsonArray list = doc.isArray() ? doc.array() : QJsonArray{doc.object()};
        const std::string current = QCoreApplication::applicationVersion().toStdString();
        out["outcome"] = "failed";
        out["why"] = "Could not read GitHub's answer.";
        for (const QJsonValue& v : list) {
            const QJsonObject r = v.toObject();
            const QString tag = r.value("tag_name").toString();
            const QString page = r.value("html_url").toString();
            if (tag.isEmpty() || r.value("draft").toBool() || r.value("prerelease").toBool() || !trustedAddress(page)) continue;
            const QString name = "X52-Pro-" + (tag.startsWith('v') ? tag.mid(1) : tag) + "-Setup.exe";   // as the release is made
            QString installer, signature;
            for (const QJsonValue& a : r.value("assets").toArray()) {
                const QString n = a.toObject().value("name").toString();
                const QString url = a.toObject().value("browser_download_url").toString();
                if (!trustedAddress(url)) continue;
                if (n == name) installer = url;
                if (n == name + ".sig") signature = url;
            }
            if (installer.isEmpty()) {   // a release for the Mac alone
                out["outcome"] = "current";
                out["why"] = "";
                continue;
            }
            // The newest release made for Windows decides; GitHub lists the newest first.
            out["outcome"] = x52::isNewerVersion(current, tag.toStdString()) ? "newer" : "current";
            out["why"] = "";
            out["version"] = tag;
            out["page"] = page;
            out["installer"] = installer;
            out["signature"] = signature;
            out["summary"] = QString::fromStdString(x52::releaseSummary(r.value("body").toString().toStdString()));
            break;
        }
        emit checked(out);
    });
}

bool Updater::canUpdate(const QVariantMap& r) const {
    if (r.value("installer").toString().isEmpty() || r.value("signature").toString().isEmpty() || publicKey().isEmpty())
        return false;
#ifdef _WIN32
    // Installed by the installer (its uninstaller is beside the program): a copy built or kept elsewhere is not replaced.
    if (!qgetenv("X52_SANDBOX").isEmpty() && testFeed_.isEmpty()) return false;
    return QFile::exists(QCoreApplication::applicationDirPath() + "/unins000.exe");
#else
    // The Mac's own app updates itself; this one is a design copy. A test run goes as far as the checks.
    return !testFeed_.isEmpty() && !qgetenv("X52_SANDBOX").isEmpty();
#endif
}

void Updater::start(const QVariantMap& r) {
    if (busy_) return;
    if (!canUpdate(r)) return;
    release_ = r;
    QDir(workDir()).removeRecursively();
    QDir().mkpath(workDir());
    emit progress(0, "Downloading X52 Pro " + r.value("version").toString() + "...", true);
    busy_ = fetch(r.value("signature").toString());
    connect(busy_, &QNetworkReply::finished, this, [this] {
        QNetworkReply* reply = busy_;
        busy_ = nullptr;
        reply->deleteLater();
        if (release_.isEmpty()) return;   // cancelled
        if (reply->error() != QNetworkReply::NoError) {
            emit failed("The signature could not be downloaded: " + reply->errorString() + ".", release_.value("page").toString());
            release_.clear();
            return;
        }
        signature_ = QString::fromUtf8(reply->readAll());
        busy_ = fetch(release_.value("installer").toString());
        connect(busy_, &QNetworkReply::downloadProgress, this, [this](qint64 got, qint64 total) {
            if (total > 0) emit progress(double(got) / double(total), "Downloading X52 Pro " + release_.value("version").toString() + "...", true);
        });
        connect(busy_, &QNetworkReply::finished, this, [this] {
            QNetworkReply* r2 = busy_;
            busy_ = nullptr;
            r2->deleteLater();
            if (release_.isEmpty()) return;
            if (r2->error() != QNetworkReply::NoError) {
                emit failed("The download did not finish: " + r2->errorString() + ".", release_.value("page").toString());
                release_.clear();
                return;
            }
            downloaded(workDir() + "/X52-Pro-Setup.exe", r2->readAll());
        });
    });
}

QString Updater::check(const QString& path, const QString& signatureText, const QString& version) const {
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly)) return "The download could not be read.";
    const QByteArray data = f.readAll();
    std::string key, sig;
    if (!x52::base64Decode(publicKey().toStdString(), &key) || key.size() != 32 ||
        !x52::base64Decode(signatureText.toStdString(), &sig) || sig.size() != 64)
        return "The download is not signed by X52 Pro, so it was not installed.";
    const auto* s = reinterpret_cast<const uint8_t*>(sig.data());
    const auto* k = reinterpret_cast<const uint8_t*>(key.data());
    const std::string input = x52::ed25519HashInput(s, k, data.toStdString());
    const QByteArray digest = QCryptographicHash::hash(QByteArray::fromStdString(input), QCryptographicHash::Sha512);
    if (!x52::ed25519Verify(s, k, reinterpret_cast<const uint8_t*>(digest.constData())))
        return "The download is not signed by X52 Pro, so it was not installed.";
    // The installer holds the version the release names, and it is newer: an old installer cannot pass as new.
    const std::string id = "X52Pro.Windows";
    if (!x52::acceptableUpdate(QCoreApplication::applicationVersion().toStdString(), version.toStdString(), id, id,
                               installerVersion(path).toStdString()))
        return "The download does not hold the version it names, so it was not installed.";
    return QString();
}

void Updater::downloaded(const QString& file, const QByteArray& data) {
    emit progress(-1, "Checking and installing...", false);   // from here on it runs to the end
    const QString page = release_.value("page").toString();
    QFile out(file);
    if (!out.open(QIODevice::WriteOnly) || out.write(data) != data.size()) {
        emit failed("The download could not be saved.", page);
        release_.clear();
        return;
    }
    out.close();
    const QString problem = check(file, signature_, release_.value("version").toString());
    if (!problem.isEmpty()) {
        QFile::remove(file);
        emit failed(problem, page);
        release_.clear();
        return;
    }
    // Quiet: the questions were answered here. The installer closes this app, puts the new one in place and opens it.
    const bool started = QProcess::startDetached(QDir::toNativeSeparators(file),
                                                 {"/SILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/CLOSEAPPLICATIONS"});
    release_.clear();
    if (!started) {
        emit failed("The installer could not be started.", page);
        return;
    }
    emit installing();
}

void Updater::cancel() {
    release_.clear();
    if (busy_) busy_->abort();
    QDir(workDir()).removeRecursively();
}
