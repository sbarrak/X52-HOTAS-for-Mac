#include "refresh.h"

namespace x52 {

double stickInterval(const Activity& a) {
    if (a.driving || a.busy || (a.visible && a.live)) return kFast;
    return a.visible ? kVisible : kStickIdle;   // a visible window follows button presses
}

double refreshInterval(const Activity& a) {
    if (!a.visible) return kHidden;
    return a.live ? kFast : kVisible;
}

}  // namespace x52
