#include "../platform/usb.h"
#include "../platform/x52device.h"

#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/IOCFPlugIn.h>
#include <IOKit/IOKitLib.h>
#include <IOKit/usb/IOUSBLib.h>

#include <chrono>

namespace x52 {

struct UsbLink {
    IOUSBDeviceInterface182** dev = nullptr;
};

namespace {

typedef IOUSBDeviceInterface182 UsbDev;

const int kProducts[] = {kProductX52Pro, kProductX52a, kProductX52b};

void setNumber(CFMutableDictionaryRef d, CFStringRef key, int v) {
    CFNumberRef n = CFNumberCreate(kCFAllocatorDefault, kCFNumberIntType, &v);
    CFDictionarySetValue(d, key, n);
    CFRelease(n);
}

UsbDev** findDevice(int* productOut) {
    for (const char* cls : {"IOUSBHostDevice", "IOUSBDevice"}) {
        for (int pid : kProducts) {
            CFMutableDictionaryRef match = IOServiceMatching(cls);
            if (!match) continue;
            setNumber(match, CFSTR(kUSBVendorID), kVendorSaitek);
            setNumber(match, CFSTR(kUSBProductID), pid);
            io_iterator_t it = 0;
            if (IOServiceGetMatchingServices(kIOMainPortDefault, match, &it) != KERN_SUCCESS) continue;
            io_service_t svc = IOIteratorNext(it);
            IOObjectRelease(it);
            if (!svc) continue;
            IOCFPlugInInterface** plug = nullptr;
            SInt32 score = 0;
            kern_return_t kr = IOCreatePlugInInterfaceForService(svc, kIOUSBDeviceUserClientTypeID,
                                                                 kIOCFPlugInInterfaceID, &plug, &score);
            IOObjectRelease(svc);
            if (kr != KERN_SUCCESS || !plug) continue;
            UsbDev** dev = nullptr;
            (*plug)->QueryInterface(plug, CFUUIDGetUUIDBytes(kIOUSBDeviceInterfaceID182), (LPVOID*)&dev);
            (*plug)->Release(plug);
            if (!dev) continue;
            if (productOut) *productOut = pid;
            return dev;
        }
    }
    return nullptr;
}

std::string ioError(IOReturn r) {
    char buf[64];
    snprintf(buf, sizeof buf, "USB error 0x%08x", (unsigned)r);
    return buf;
}

// Vendor request on the default control pipe; this does not need the device opened,
// so macOS's own joystick driver (and X-Plane) keep working alongside.
IOReturn sendOne(UsbDev** dev, const UsbCmd& c) {
    IOUSBDevRequestTO req;
    memset(&req, 0, sizeof req);
    req.bmRequestType = USBmakebmRequestType(kUSBOut, kUSBVendor, kUSBDevice);
    req.bRequest = 0x91;
    req.wValue = c.value;
    req.wIndex = c.index;
    req.wLength = 0;
    req.pData = nullptr;
    req.noDataTimeout = 1000;
    req.completionTimeout = 1000;
    IOReturn r = kIOReturnError;
    for (int attempt = 0; attempt < 3; ++attempt) {
        r = (*dev)->DeviceRequestTO(dev, &req);
        if (r == kIOReturnSuccess) return r;
        if (r == kIOReturnNotOpen) {
            if ((*dev)->USBDeviceOpen(dev) != kIOReturnSuccess) return r;
            continue;
        }
        if (r == kIOReturnNoDevice || r == kIOReturnNotAttached) return r;
    }
    return r;
}

void closeDevice(UsbDev** dev) {
    if (!dev) return;
    (*dev)->USBDeviceClose(dev);
    (*dev)->Release(dev);
}

}  // namespace

UsbLink* usbOpen(int* productOut, std::string*) {
    UsbDev** dev = findDevice(productOut);
    if (!dev) return nullptr;
    UsbLink* l = new UsbLink;
    l->dev = dev;
    return l;
}

bool usbSend(UsbLink* link, const UsbCmd& c, std::string* error) {
    IOReturn r = sendOne(link->dev, c);
    if (r == kIOReturnSuccess) return true;
    if (error) *error = ioError(r);
    return false;
}

void usbClose(UsbLink* link) {
    if (!link) return;
    closeDevice(link->dev);
    delete link;
}

}  // namespace x52
