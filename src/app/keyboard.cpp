// Tab reaches every control (buttons, check boxes, steppers, menus), as with "Keyboard navigation" on in System
// Settings, but in this app only.
//
// AppKit asks each window whether any control may take the keyboard, and macOS answers from the system-wide
// AppleKeyboardUIMode preference alone: a value in the app's own preferences is ignored (seen on macOS 27). So the
// answer is given here, for this process. The method is not documented. If a later macOS drops it, nothing is changed
// and Tab behaves as the system setting says. No preference is written.
#include <objc/runtime.h>

#include "bridge.h"

namespace {
BOOL everyControlMayHaveTheKeyboard(id, SEL) { return YES; }
}  // namespace

int x52_tab_everywhere(void) {
    Class window = objc_getClass("NSWindow");   // nil unless AppKit is loaded
    if (!window) return 0;
    Method check = class_getInstanceMethod(window, sel_registerName("_allowsAnyValidResponder"));
    if (!check) return 0;
    method_setImplementation(check, reinterpret_cast<IMP>(everyControlMayHaveTheKeyboard));
    return 1;
}
