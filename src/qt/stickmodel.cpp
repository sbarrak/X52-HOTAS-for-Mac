#include "stickmodel.h"

#include <QCoreApplication>
#include <QDir>
#include <QSettings>
#include <QStandardPaths>

#include "../app/bridge.h"

namespace {

QString str(const char* s) { return QString::fromUtf8(s ? s : ""); }

// Where the app keeps its own files when there is no X-Plane: the same folder as setup's supportDir()
// (src/platform/setup.cpp): <home>/AppData/Roaming/X52Pro on Windows, as on the Mac app there.
QString supportDir() {
#ifdef _WIN32
    return QDir::homePath() + "/AppData/Roaming/X52Pro";
#else
    return QDir::homePath() + "/Library/Application Support/X52Pro";
#endif
}

}  // namespace

StickModel::StickModel(QObject* parent) : QObject(parent) {
    connect(&timer_, &QTimer::timeout, this, &StickModel::tick);
}

StickModel::~StickModel() {
    timer_.stop();
    x52_stop();
}

QString StickModel::version() const {
#ifdef X52_VERSION
    return QStringLiteral(X52_VERSION);
#else
    return QString();
#endif
}

void StickModel::start() {
    QByteArray home = QDir::homePath().toUtf8();
    QByteArray resources = QCoreApplication::applicationDirPath().toUtf8();
    x52_setup_init(home.constData(), resources.constData());
    // X52_SANDBOX=<folder> keeps everything inside that folder (for trying the app out): no X-Plane, no real files.
    QByteArray sandbox = qgetenv("X52_SANDBOX");
    QString xplane, support = supportDir();
    if (!sandbox.isEmpty()) {
        support = QString::fromUtf8(sandbox);
    } else {
        QStringList found = str(x52_find_xplane()).split('\n', Qt::SkipEmptyParts);
        if (!found.isEmpty()) xplane = found.first();
    }
    QSettings settings;
    QByteArray x = xplane.toUtf8(), s = support.toUtf8();
    QByteArray key = settings.value("profileKey", "default").toString().toUtf8();
    x52_start(x.constData(), s.constData(), key.constData());
    x52_test(1);            // Home reports the control moved last
    x52_alarms_watch(1);    // and follows the alarms
    tick();
    timer_.start(qMax(16, int(x52_interval(0, 1, 1) * 1000)));
}

void StickModel::tick() {
    x52_tick();
    refresh();
}

void StickModel::followPress() {
    int seq = x52_press_seq();
    if (seq == pressSeen_) return;
    bool restarted = seq < pressSeen_;   // the counter starts again when the stick is reconnected
    pressSeen_ = seq;
    if (restarted) {
        pressed_ = 0;
        return;
    }
    int b = x52_press_button();
    if (!str(x52_button_name(b)).startsWith("Mode ")) {   // the dial's positions are not presses
        pressed_ = b;
        pressedAt_ = QDateTime::currentMSecsSinceEpoch();
    }
}

void StickModel::refresh() {
    followPress();
    connected_ = x52_connected() != 0;
    pluginActive_ = x52_plugin_active() != 0;
    pluginEnabled_ = x52_plugin_enabled() != 0;
    mode_ = x52_mode();
    shift_ = x52_shift() != 0;
    moved_ = str(x52_moved());
    screen_ = {str(x52_screen(0)), str(x52_screen(1)), str(x52_screen(2))};
    revision_ = x52_revision();
    profileKey_ = str(x52_key());
    profiles_ = str(x52_profiles()).split('\n', Qt::SkipEmptyParts);
    axesText_ = str(x52_axes());
    QVariantList alarms;
    for (int i = 0; i < x52_alarm_count(); ++i) alarms << x52_alarm_state(i);
    alarmStates_ = alarms;
    QVariantList leds;
    for (int i = 0; i < 11; ++i) leds << x52_led_now(i);
    ledsNow_ = leds;
    emit changed();
}

double StickModel::axisPercent(int usage) const {
    if (!connected_) return -1;
    // One line per control: "name<TAB>percent<TAB>value text<TAB>raw<TAB>moving<TAB>usage".
    for (const QString& line : axesText_.split('\n', Qt::SkipEmptyParts)) {
        QStringList f = line.split('\t');
        if (f.size() >= 6 && f[5].toInt() == usage) return f[1].toInt() / 100.0;
    }
    return -1;
}

int StickModel::buttonCount(int mode, int pinkie) const { return x52_button_count(mode, pinkie); }
int StickModel::ledColours(int mode, int led, int pinkie) const { return x52_led_colours(mode, led, pinkie); }
int StickModel::ledState(int mode, int led, int pinkie) const { return x52_get_led(mode, led, pinkie); }
bool StickModel::ledSingle(int led) const { return x52_led_single(led) != 0; }
QString StickModel::ledTitle(int led) const { return str(x52_led_title(led)); }
int StickModel::buttonLed(int button) const { return x52_button_led(button); }
QString StickModel::buttonName(int button) const { return str(x52_button_name(button)); }
int StickModel::alarmCount() const { return x52_alarm_count(); }
QString StickModel::alarmName(int alarm) const { return str(x52_alarm_name(alarm)); }
int StickModel::alarmColour(int alarm) const { return x52_alarm_color(alarm); }
int StickModel::setting(const QString& name) const { return x52_get(name.toUtf8().constData()); }

QString StickModel::profileTitle(const QString& key) const {
    if (key == "default") return "Default (all aircraft)";
    return key.startsWith("aircraft-") ? key.mid(9) : key;
}

void StickModel::showText(const QString& l0, const QString& l1, const QString& l2) {
    x52_text(l0.left(16).toUtf8().constData(), l1.left(16).toUtf8().constData(), l2.left(16).toUtf8().constData());
    tick();
}

void StickModel::clearText() {
    x52_clear_text();
    tick();
}

void StickModel::tryAlarm(int alarm) {
    x52_alarm_try(alarm);
    tick();
}

void StickModel::selectProfile(const QString& key) {
    x52_select(key.toUtf8().constData());
    QSettings().setValue("profileKey", key);
    tick();
}

void StickModel::setPluginEnabled(bool on) {
    x52_set_plugin_enabled(on ? 1 : 0);
    tick();
}
