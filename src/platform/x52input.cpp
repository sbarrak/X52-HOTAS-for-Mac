#include "x52input.h"

#include "../core/mfd.h"
#include "../core/profile.h"
#include "x52device.h"

namespace x52 {

X52Input::X52Input() {}
X52Input::~X52Input() { stop(); }

void X52Input::push(int button, bool down) {
    std::lock_guard<std::mutex> lock(mutex_);
    pending_.push_back({button, down});
}

void X52Input::releaseHat() {
    std::lock_guard<std::mutex> lock(mutex_);
    hatMask_ = 0;
    nubMask_ = 0;
    nubX_ = nubY_ = 0;
}

void X52Input::pushAxis(const AxisEvent& e) {
    bool hat = e.usagePage == 0x01 && e.usage == 0x39;
    std::lock_guard<std::mutex> lock(mutex_);
    axisLatest_[{e.usagePage, e.usage}] = e;
    if (hat) {   // POV 1 is a hat switch, not buttons: make buttons 40..43 of it so profiles can bind it (a diagonal holds two)
        int mask = hatButtonMask(e.value, e.min, e.max);
        for (int i = 0; i < 4; ++i)
            if (((mask ^ hatMask_) >> i) & 1) pending_.push_back({kPov1Up + i, ((mask >> i) & 1) != 0});
        hatMask_ = mask;
    }
    if (e.usagePage == 0x05 && (e.usage == 0x24 || e.usage == 0x26)) {   // the throttle's mouse nub: buttons 44..51 (arrows; far = Shift + arrows)
        (e.usage == 0x24 ? nubX_ : nubY_) = nubAxisFraction(e.value, e.min, e.max);
        int mask = nubButtonMask(nubX_, nubY_, nubMask_);
        for (int i = 0; i < 8; ++i)
            if (((mask ^ nubMask_) >> i) & 1) pending_.push_back({kNubUp + i, ((mask >> i) & 1) != 0});
        nubMask_ = mask;
    }
    if (!wantAxes_ && !hat) return;
    axisPending_.push_back(e);
}

std::vector<AxisEvent> X52Input::latestAxes() const {
    std::lock_guard<std::mutex> lock(mutex_);
    std::vector<AxisEvent> out;
    for (const auto& kv : axisLatest_) out.push_back(kv.second);
    return out;
}

void X52Input::drainAxes(std::vector<AxisEvent>& out) {
    std::lock_guard<std::mutex> lock(mutex_);
    out.insert(out.end(), axisPending_.begin(), axisPending_.end());
    axisPending_.clear();
}

void X52Input::setConnected(bool c, const std::string& name, const std::vector<HidElementInfo>& els) {
    std::lock_guard<std::mutex> lock(mutex_);
    connected_ = c;
    name_ = name;
    elements_ = els;
}

std::string X52Input::productName() const {
    std::lock_guard<std::mutex> lock(mutex_);
    return name_;
}

std::vector<HidElementInfo> X52Input::elements() const {
    std::lock_guard<std::mutex> lock(mutex_);
    return elements_;
}

void X52Input::drain(std::vector<ButtonEvent>& out) {
    std::lock_guard<std::mutex> lock(mutex_);
    out.insert(out.end(), pending_.begin(), pending_.end());
    pending_.clear();
}

}  // namespace x52
