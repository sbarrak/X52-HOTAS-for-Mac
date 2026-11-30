// Tab reaches every control: in a window of this process a push button and a check box can take the keyboard,
// whatever "Keyboard navigation" says in System Settings. Needs the window server (a logged-in Mac).
#include <CoreGraphics/CGGeometry.h>
#include <objc/message.h>
#include <objc/runtime.h>

#include "../src/app/bridge.h"
#include "check.h"

namespace {

template <typename R = id, typename... A>
R msg(id target, const char* selector, A... args) {
    return reinterpret_cast<R (*)(id, SEL, A...)>(objc_msgSend)(target, sel_registerName(selector), args...);
}
id cls(const char* name) { return reinterpret_cast<id>(objc_getClass(name)); }

id makeWindow(const char* className) {
    msg(cls("NSApplication"), "sharedApplication");
    id w = msg(cls(className), "alloc");
    return msg<id, CGRect, unsigned long, unsigned long, bool>(w, "initWithContentRect:styleMask:backing:defer:",
                                                               CGRectMake(0, 0, 200, 100), 1UL, 2UL, false);
}

// A push button (type 7) or a check box (type 3), placed in the window.
id addButton(id window, long type) {
    id b = msg(cls("NSButton"), "alloc");
    b = msg<id, CGRect>(b, "initWithFrame:", CGRectMake(10, 10, 100, 24));
    msg<void, long>(b, "setButtonType:", type);
    msg<void, id>(msg(window, "contentView"), "addSubview:", b);
    return b;
}

}  // namespace

TEST(tab_reaches_buttons_and_check_boxes) {
    CHECK_EQ(x52_tab_everywhere(), 1);
    for (const char* kind : {"NSWindow", "NSPanel"}) {   // the app's windows, and panels such as alerts
        id w = makeWindow(kind);
        CHECK(w != nullptr);
        CHECK(msg<bool>(addButton(w, 7), "canBecomeKeyView"));
        CHECK(msg<bool>(addButton(w, 3), "canBecomeKeyView"));
    }
}

TEST(asking_twice_is_harmless) {
    CHECK_EQ(x52_tab_everywhere(), 1);
    CHECK_EQ(x52_tab_everywhere(), 1);
}

int main() { return runAllTests(); }
