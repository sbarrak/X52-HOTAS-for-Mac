// The see-through window of the glass skins (Crystal, Glass Cockpit). On Windows 11 the system draws its Acrylic
// backdrop behind the window, the closest it has to the Mac's Liquid Glass; elsewhere nothing happens and the page
// paints its own background. This is the only Windows-specific file of the Qt app's look.
#include "backdrop.h"

#ifdef _WIN32
#include <windows.h>
#include <dwmapi.h>
#endif

bool applyGlassBackdrop(QWindow* window) {
#ifdef _WIN32
    if (!window) return false;
    HWND hwnd = reinterpret_cast<HWND>(window->winId());
    // DWMWA_SYSTEMBACKDROP_TYPE (38) and DWMSBT_TRANSIENTWINDOW (3, Acrylic): Windows 11 22H2 and newer.
    const DWORD kBackdropType = 38;
    int acrylic = 3;
    if (FAILED(DwmSetWindowAttribute(hwnd, kBackdropType, &acrylic, sizeof acrylic))) return false;
    // Let the backdrop show through the whole window, title bar included.
    MARGINS whole = {-1, -1, -1, -1};
    DwmExtendFrameIntoClientArea(hwnd, &whole);
    return true;
#else
    (void)window;
    return false;
#endif
}
