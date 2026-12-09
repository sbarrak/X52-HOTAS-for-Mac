// X52 vendor requests on Windows, through libusb-win32 (libusb0.dll) with its filter driver installed on the X52.
// The filter sits beside Windows's own joystick driver, so X-Plane keeps its axes and buttons while the plugin
// sends the screen and light requests, the same way the Mac does it. libusb0.dll is loaded when first needed:
// without it the plugin still works, only the screen and lights stay dark, and the reason is reported.
#include <windows.h>

#include <cstdint>
#include <cstdio>
#include <mutex>

#include "../platform/usb.h"
#include "../platform/x52device.h"

namespace x52 {

namespace {

// The libusb-win32 0.1 structures (usb.h), only as far as needed to find a device by its ids.
#pragma pack(push, 1)
struct DevDescriptor {
    uint8_t bLength, bDescriptorType;
    uint16_t bcdUSB;
    uint8_t bDeviceClass, bDeviceSubClass, bDeviceProtocol, bMaxPacketSize0;
    uint16_t idVendor, idProduct, bcdDevice;
    uint8_t iManufacturer, iProduct, iSerialNumber, bNumConfigurations;
};
#pragma pack(pop)
const int kPathMax = 512;
struct LuDevice;
struct LuBus {
    LuBus *next, *prev;
    char dirname[kPathMax];
    LuDevice* devices;
    uint32_t location;
    LuDevice* rootDev;
};
struct LuDevice {
    LuDevice *next, *prev;
    char filename[kPathMax];
    LuBus* bus;
    DevDescriptor descriptor;
    void* config;
    void* dev;
    uint8_t devnum, numChildren;
    LuDevice** children;
};
typedef void LuHandle;

struct Api {
    bool tried = false, ok = false;
    void (*init)() = nullptr;
    int (*findBusses)() = nullptr;
    int (*findDevices)() = nullptr;
    LuBus* (*getBusses)() = nullptr;
    LuHandle* (*open)(LuDevice*) = nullptr;
    int (*close)(LuHandle*) = nullptr;
    int (*controlMsg)(LuHandle*, int, int, int, int, char*, int, int) = nullptr;
    char* (*strerror)() = nullptr;
};

// A function of the DLL by name; the second argument only gives the type.
template <class F>
F sym(HMODULE m, const char* name, F) {
    return reinterpret_cast<F>(reinterpret_cast<void*>(GetProcAddress(m, name)));
}

Api& api() {
    static Api a;
    if (a.tried) return a;
    a.tried = true;
    HMODULE m = LoadLibraryA("libusb0.dll");
    if (!m) return a;
    a.init = sym(m, "usb_init", a.init);
    a.findBusses = sym(m, "usb_find_busses", a.findBusses);
    a.findDevices = sym(m, "usb_find_devices", a.findDevices);
    a.getBusses = sym(m, "usb_get_busses", a.getBusses);
    a.open = sym(m, "usb_open", a.open);
    a.close = sym(m, "usb_close", a.close);
    a.controlMsg = sym(m, "usb_control_msg", a.controlMsg);
    a.strerror = sym(m, "usb_strerror", a.strerror);
    a.ok = a.init && a.findBusses && a.findDevices && a.getBusses && a.open && a.close && a.controlMsg;
    if (a.ok) a.init();
    return a;
}

std::mutex enumLock;   // libusb0's device list is not thread safe

std::string lastLibError(const Api& a) {
    return (a.strerror && a.strerror()) ? a.strerror() : "unknown USB error";
}

const int kProducts[] = {kProductX52Pro, kProductX52a, kProductX52b};

}  // namespace

struct UsbLink {
    LuHandle* handle = nullptr;
};

UsbLink* usbOpen(int* productOut, std::string* why) {
    Api& a = api();
    if (!a.ok) {
        if (why) *why = "the USB driver (libusb-win32, libusb0.dll) is not installed, so the screen and lights stay off";
        return nullptr;
    }
    std::lock_guard<std::mutex> lock(enumLock);
    a.findBusses();
    a.findDevices();
    for (LuBus* bus = a.getBusses(); bus; bus = bus->next)
        for (LuDevice* d = bus->devices; d; d = d->next) {
            // A wrong structure layout would show up here as nonsense, so check it is a device descriptor.
            if (d->descriptor.bLength != 18 || d->descriptor.bDescriptorType != 1) continue;
            if (d->descriptor.idVendor != kVendorSaitek) continue;
            for (int pid : kProducts) {
                if (d->descriptor.idProduct != pid) continue;
                LuHandle* h = a.open(d);
                if (!h) {
                    if (why) *why = "the X52 could not be opened: " + lastLibError(a);
                    return nullptr;
                }
                if (productOut) *productOut = pid;
                UsbLink* l = new UsbLink;
                l->handle = h;
                return l;
            }
        }
    if (why) *why = "no X52 is visible to the USB driver (the libusb-win32 filter must be installed on it)";
    return nullptr;
}

bool usbSend(UsbLink* link, const UsbCmd& c, std::string* error) {
    Api& a = api();
    const int kVendorOut = 0x40;   // bmRequestType: host to device, vendor, device
    int r = -1;
    for (int attempt = 0; attempt < 3 && r < 0; ++attempt)
        r = a.controlMsg(link->handle, kVendorOut, 0x91, c.value, c.index, nullptr, 0, 1000);
    if (r >= 0) return true;
    if (error) *error = "USB error: " + lastLibError(a);
    return false;
}

void usbClose(UsbLink* link) {
    if (!link) return;
    api().close(link->handle);
    delete link;
}

}  // namespace x52
