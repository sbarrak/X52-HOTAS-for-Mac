#include "x52device.h"

#include <chrono>

#include "usb.h"

namespace x52 {

X52Device::X52Device() {}
X52Device::~X52Device() { stop(); }

std::string X52Device::lastError() const {
    std::lock_guard<std::mutex> lock(mutex_);
    return lastError_;
}

bool X52Device::sendNow(const std::vector<UsbCmd>& cmds, std::string* error, int* productId) {
    std::string why;
    UsbLink* dev = usbOpen(productId, &why);
    if (!dev) {
        if (error) *error = why.empty() ? "no X52 found on USB" : why;
        return false;
    }
    bool ok = true;
    for (const UsbCmd& c : cmds)
        if (!usbSend(dev, c, error)) {
            ok = false;
            break;
        }
    usbClose(dev);
    return ok;
}

void X52Device::start() {
    if (thread_.joinable()) return;
    quit_ = false;
    leave_ = false;
    thread_ = std::thread([this] { run(); });
}

void X52Device::stop(bool blank) {
    if (!thread_.joinable()) return;
    {
        std::lock_guard<std::mutex> lock(mutex_);
        if (blank) {
            desired_.lines[0] = desired_.lines[1] = desired_.lines[2] = "";
            desired_.shift = false;
            desired_.blink = false;
            dirty_ = true;
        } else {
            leave_ = true;
        }
        quit_ = true;
    }
    wake_.notify_all();
    thread_.join();
}

void X52Device::setState(const DeviceState& s) {
    {
        std::lock_guard<std::mutex> lock(mutex_);
        desired_ = s;
        dirty_ = true;
    }
    wake_.notify_all();
}

void X52Device::run() {
    UsbLink* dev = nullptr;
    DeviceState sent;
    bool fresh = true;   // nothing known about the device's current state

    for (;;) {
        DeviceState want;
        bool quitting;
        {
            std::unique_lock<std::mutex> lock(mutex_);
            if (!dirty_ && !quit_) wake_.wait_for(lock, std::chrono::milliseconds(dev ? 2000 : 1000));
            want = desired_;
            dirty_ = false;
            quitting = quit_;
            if (leave_) break;
        }

        if (!dev) {
            int pid = 0;
            std::string why;
            dev = usbOpen(&pid, &why);
            if (dev) {
                isPro_ = pid == kProductX52Pro;
                connected_ = true;
                fresh = true;
            }
            if (!dev && !why.empty()) {
                std::lock_guard<std::mutex> lock(mutex_);
                lastError_ = why;
            }
        }

        if (dev) {
            std::vector<UsbCmd> cmds;
            if (fresh || want.mfdBrightness != sent.mfdBrightness) cmds.push_back(packMfdBrightness(want.mfdBrightness));
            if (fresh || want.ledBrightness != sent.ledBrightness) cmds.push_back(packLedBrightness(want.ledBrightness));
            for (int i = 0; i < kMfdLines; ++i)
                if (fresh || mfdText(want.lines[i]) != mfdText(sent.lines[i])) {
                    std::vector<UsbCmd> l = packLine(i, want.lines[i]);
                    cmds.insert(cmds.end(), l.begin(), l.end());
                }
            if (fresh || want.shift != sent.shift) cmds.push_back(packShift(want.shift));
            if (isPro_)
                for (int l = 0; l < kLedCount; ++l)
                    if (fresh || want.leds[l] != sent.leds[l]) packLed(l, want.leds[l], cmds);
            if (fresh || want.blink != sent.blink) cmds.push_back(packBlink(want.blink));
            if (want.clockValid) {
                bool first = fresh || !sent.clockValid;
                if (first || want.hour != sent.hour || want.minute != sent.minute || want.h12[0] != sent.h12[0])
                    cmds.push_back(packClock(want.hour, want.minute, !want.h12[0]));
                for (int c = 0; c < 2; ++c)
                    if (first || want.clockOffset[c] != sent.clockOffset[c] || want.h12[c + 1] != sent.h12[c + 1])
                        cmds.push_back(packClockOffset(c + 2, want.clockOffset[c], !want.h12[c + 1]));
                if (first || want.day != sent.day || want.month != sent.month || want.year2 != sent.year2 ||
                    want.dateFormat != sent.dateFormat) {
                    std::vector<UsbCmd> d = packDate(want.day, want.month, want.year2, want.dateFormat);
                    cmds.insert(cmds.end(), d.begin(), d.end());
                }
            }

            std::string failed;
            bool ok = true;
            for (const UsbCmd& c : cmds) {
                ok = usbSend(dev, c, &failed);
                if (!ok) break;
                ++sent_;
            }
            if (ok) {
                sent = want;
                fresh = false;
                if (!cmds.empty()) {
                    std::lock_guard<std::mutex> lock(mutex_);
                    lastError_.clear();
                }
            } else {
                {
                    std::lock_guard<std::mutex> lock(mutex_);
                    lastError_ = failed;
                }
                usbClose(dev);
                dev = nullptr;
                connected_ = false;
            }
        }

        if (quitting) break;
    }
    usbClose(dev);
    connected_ = false;
}

}  // namespace x52
