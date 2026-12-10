// What the Qt app's pages show, read from the same C bridge the Mac app uses (src/app/bridge.h), so the stick,
// profile and plugin logic is shared. A timer does the stick work and reads it back as properties for QML.
#pragma once
#include <QDateTime>
#include <QObject>
#include <QStringList>
#include <QTimer>
#include <QVariantList>

class StickModel : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool connected READ connected NOTIFY changed)
    Q_PROPERTY(bool pluginActive READ pluginActive NOTIFY changed)
    Q_PROPERTY(bool pluginEnabled READ pluginEnabled NOTIFY changed)
    Q_PROPERTY(int mode READ mode NOTIFY changed)
    Q_PROPERTY(bool shift READ shift NOTIFY changed)
    Q_PROPERTY(QStringList screen READ screen NOTIFY changed)
    Q_PROPERTY(QString moved READ moved NOTIFY changed)
    Q_PROPERTY(int pressed READ pressed NOTIFY changed)
    Q_PROPERTY(qint64 pressedAt READ pressedAt NOTIFY changed)
    Q_PROPERTY(QVariantList alarmStates READ alarmStates NOTIFY changed)
    Q_PROPERTY(QVariantList ledsNow READ ledsNow NOTIFY changed)
    Q_PROPERTY(QString profileKey READ profileKey NOTIFY changed)
    Q_PROPERTY(QStringList profiles READ profiles NOTIFY changed)
    Q_PROPERTY(int revision READ revision NOTIFY changed)
    Q_PROPERTY(QString version READ version CONSTANT)

public:
    explicit StickModel(QObject* parent = nullptr);
    ~StickModel() override;
    void start();

    bool connected() const { return connected_; }
    bool pluginActive() const { return pluginActive_; }
    bool pluginEnabled() const { return pluginEnabled_; }
    int mode() const { return mode_; }
    bool shift() const { return shift_; }
    QStringList screen() const { return screen_; }
    QString moved() const { return moved_; }
    int pressed() const { return pressed_; }
    qint64 pressedAt() const { return pressedAt_; }
    QVariantList alarmStates() const { return alarmStates_; }
    QVariantList ledsNow() const { return ledsNow_; }
    QString profileKey() const { return profileKey_; }
    QStringList profiles() const { return profiles_; }
    int revision() const { return revision_; }
    QString version() const;

    // Read on request by the pages (cheap calls into the bridge).
    Q_INVOKABLE double axisPercent(int usage) const;   // 0..1, or -1 without a stick or when the stick has no such axis
    Q_INVOKABLE int buttonCount(int mode, int pinkie) const;
    Q_INVOKABLE int ledColours(int mode, int led, int pinkie) const;
    Q_INVOKABLE int ledState(int mode, int led, int pinkie) const;
    Q_INVOKABLE bool ledSingle(int led) const;
    Q_INVOKABLE QString ledTitle(int led) const;
    Q_INVOKABLE int buttonLed(int button) const;
    Q_INVOKABLE QString buttonName(int button) const;
    Q_INVOKABLE int alarmCount() const;
    Q_INVOKABLE QString alarmName(int alarm) const;
    Q_INVOKABLE int alarmColour(int alarm) const;
    Q_INVOKABLE int setting(const QString& name) const;
    Q_INVOKABLE QString profileTitle(const QString& key) const;

    // Actions from the pages.
    Q_INVOKABLE void showText(const QString& l0, const QString& l1, const QString& l2);
    Q_INVOKABLE void clearText();
    Q_INVOKABLE void tryAlarm(int alarm);
    Q_INVOKABLE void selectProfile(const QString& key);
    Q_INVOKABLE void setPluginEnabled(bool on);

signals:
    void changed();

private:
    void tick();
    void refresh();
    void followPress();

    QTimer timer_;
    QVariantList axes_;   // unused for now: axes are read on request
    bool connected_ = false, pluginActive_ = false, pluginEnabled_ = false, shift_ = false;
    int mode_ = 1, pressed_ = 0, pressSeen_ = 0, revision_ = 0;
    qint64 pressedAt_ = 0;
    QStringList screen_, profiles_;
    QString moved_, profileKey_;
    QVariantList alarmStates_, ledsNow_;
    QString axesText_;
};
