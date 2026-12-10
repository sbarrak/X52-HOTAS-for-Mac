// The one thing that differs between the platforms in the X52 screen and light code: how a USB vendor request
// reaches the stick. src/mac/usb_mac.cpp (IOKit) and src/win/usb_win.cpp (libusb-win32) each implement it;
// src/platform/x52device.cpp does everything else.
#pragma once
#include <string>
#include "../core/mfd.h"

namespace x52 {

struct UsbLink;   // an open way to the stick; each platform defines what is in it

// Finds an X52 and opens it for sending. Null when there is none; `why` (optional) then says what is missing,
// in words, when the platform can tell (for example that the USB driver is not installed).
UsbLink* usbOpen(int* productOut, std::string* why);
// Sends one request. False and a message when it failed; the caller then closes the link and looks again.
bool usbSend(UsbLink* link, const UsbCmd& cmd, std::string* error);
void usbClose(UsbLink* link);

}  // namespace x52
