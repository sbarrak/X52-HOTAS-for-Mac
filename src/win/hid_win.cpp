// X52 buttons and axes on Windows, read through hid.dll. Each program that opens a HID device gets its own queue
// of input reports, so reading here does not take anything away from X-Plane. One worker thread finds the stick,
// reads its reports and turns them into the same button and axis events the Mac HID manager produces.
#include <windows.h>

#include <hidsdi.h>
#include <setupapi.h>

#include <chrono>
#include <set>

#include "../core/mfd.h"
#include "../core/profile.h"
#include "../platform/x52device.h"
#include "../platform/x52input.h"

namespace x52 {

namespace {

const int kProducts[] = {kProductX52Pro, kProductX52a, kProductX52b};

struct OpenStick {
    HANDLE file = INVALID_HANDLE_VALUE;
    PHIDP_PREPARSED_DATA prep = nullptr;
    HIDP_CAPS caps{};
    std::vector<HIDP_VALUE_CAPS> values;
    std::vector<HIDP_BUTTON_CAPS> buttons;
    std::set<int> down;                       // buttons held at the last report
    std::map<std::pair<int, int>, long> last;  // last value per axis
    std::vector<BYTE> report;
    OVERLAPPED ov{};
    bool pending = false, first = true;
    std::string path;
};

void closeStick(OpenStick& s) {
    if (s.pending) {
        CancelIoEx(s.file, &s.ov);
        DWORD n;
        GetOverlappedResult(s.file, &s.ov, &n, TRUE);
    }
    if (s.ov.hEvent) CloseHandle(s.ov.hEvent);
    if (s.prep) HidD_FreePreparsedData(s.prep);
    if (s.file != INVALID_HANDLE_VALUE) CloseHandle(s.file);
    s = OpenStick();
}

std::string narrow(const wchar_t* w) {
    char buf[256];
    int n = WideCharToMultiByte(CP_UTF8, 0, w, -1, buf, sizeof buf, nullptr, nullptr);
    return n > 0 ? std::string(buf) : std::string("X52");
}

// Every HID interface of an X52 that has buttons or axes, opened for reading.
std::vector<OpenStick> openSticks(std::string* name) {
    std::vector<OpenStick> out;
    GUID hidGuid;
    HidD_GetHidGuid(&hidGuid);
    HDEVINFO set = SetupDiGetClassDevsW(&hidGuid, nullptr, nullptr, DIGCF_PRESENT | DIGCF_DEVICEINTERFACE);
    if (set == INVALID_HANDLE_VALUE) return out;
    SP_DEVICE_INTERFACE_DATA ifc;
    ifc.cbSize = sizeof ifc;
    for (DWORD i = 0; SetupDiEnumDeviceInterfaces(set, nullptr, &hidGuid, i, &ifc); ++i) {
        DWORD need = 0;
        SetupDiGetDeviceInterfaceDetailW(set, &ifc, nullptr, 0, &need, nullptr);
        if (!need) continue;
        std::vector<BYTE> buf(need);
        auto* detail = reinterpret_cast<SP_DEVICE_INTERFACE_DETAIL_DATA_W*>(buf.data());
        detail->cbSize = sizeof(SP_DEVICE_INTERFACE_DETAIL_DATA_W);
        if (!SetupDiGetDeviceInterfaceDetailW(set, &ifc, detail, need, nullptr, nullptr)) continue;
        HANDLE f = CreateFileW(detail->DevicePath, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr,
                               OPEN_EXISTING, FILE_FLAG_OVERLAPPED, nullptr);
        if (f == INVALID_HANDLE_VALUE) continue;
        HIDD_ATTRIBUTES at;
        at.Size = sizeof at;
        bool mine = false;
        if (HidD_GetAttributes(f, &at) && at.VendorID == kVendorSaitek)
            for (int pid : kProducts) mine = mine || at.ProductID == pid;
        OpenStick s;
        if (mine && HidD_GetPreparsedData(f, &s.prep)) {
            if (HidP_GetCaps(s.prep, &s.caps) == HIDP_STATUS_SUCCESS && s.caps.InputReportByteLength > 0 &&
                (s.caps.NumberInputButtonCaps || s.caps.NumberInputValueCaps)) {
                s.buttons.resize(s.caps.NumberInputButtonCaps);
                USHORT nb = s.caps.NumberInputButtonCaps;
                if (nb) HidP_GetButtonCaps(HidP_Input, s.buttons.data(), &nb, s.prep);
                s.buttons.resize(nb);
                s.values.resize(s.caps.NumberInputValueCaps);
                USHORT nv = s.caps.NumberInputValueCaps;
                if (nv) HidP_GetValueCaps(HidP_Input, s.values.data(), &nv, s.prep);
                s.values.resize(nv);
                s.file = f;
                s.path = std::string();
                s.report.assign(s.caps.InputReportByteLength, 0);
                s.ov.hEvent = CreateEventW(nullptr, TRUE, FALSE, nullptr);
                wchar_t prod[128] = {};
                if (name && name->empty() && HidD_GetProductString(f, prod, sizeof prod)) *name = narrow(prod);
                out.push_back(std::move(s));
                continue;
            }
        }
        closeStick(s);
        if (!s.file || s.file == INVALID_HANDLE_VALUE) CloseHandle(f);
    }
    SetupDiDestroyDeviceInfoList(set);
    return out;
}

std::vector<HidElementInfo> describe(const std::vector<OpenStick>& sticks) {
    std::vector<HidElementInfo> infos;
    for (const OpenStick& s : sticks) {
        for (const HIDP_BUTTON_CAPS& b : s.buttons) {
            HidElementInfo i;
            i.kind = "button";
            i.usagePage = b.UsagePage;
            i.min = 0;
            i.max = 1;
            int from = b.IsRange ? b.Range.UsageMin : b.NotRange.Usage;
            int to = b.IsRange ? b.Range.UsageMax : b.NotRange.Usage;
            for (int u = from; u <= to; ++u) {
                i.usage = u;
                infos.push_back(i);
            }
        }
        for (const HIDP_VALUE_CAPS& v : s.values) {
            HidElementInfo i;
            i.usagePage = v.UsagePage;
            i.min = v.LogicalMin;
            i.max = v.LogicalMax;
            int from = v.IsRange ? v.Range.UsageMin : v.NotRange.Usage;
            int to = v.IsRange ? v.Range.UsageMax : v.NotRange.Usage;
            for (int u = from; u <= to; ++u) {
                i.usage = u;
                i.kind = (i.usagePage == 0x01 && u == 0x39) ? "hat" : (i.usagePage == 0x01 ? "axis" : "other");
                infos.push_back(i);
            }
        }
    }
    return infos;
}

long signedValue(const HIDP_VALUE_CAPS& v, ULONG raw) {
    if (v.LogicalMin < 0 && v.BitSize > 0 && v.BitSize < 32 && (raw & (1UL << (v.BitSize - 1))))
        return (long)raw - (1L << v.BitSize);
    return (long)raw;
}

// One report: what changed since the last one becomes events.
void handleReport(OpenStick& s, X52Input* in) {
    BYTE* rep = s.report.data();
    ULONG len = (ULONG)s.report.size();
    std::set<int> now;
    for (const HIDP_BUTTON_CAPS& b : s.buttons) {
        if (b.UsagePage != 0x09) continue;
        ULONG n = HidP_MaxUsageListLength(HidP_Input, 0x09, s.prep);
        std::vector<USHORT> usages(n ? n : 1);
        if (HidP_GetUsages(HidP_Input, 0x09, b.LinkCollection, usages.data(), &n, s.prep, (PCHAR)rep, len) ==
            HIDP_STATUS_SUCCESS)
            for (ULONG i = 0; i < n; ++i) now.insert(usages[i]);
    }
    if (s.first) {   // where every switch sits now (the mode dial is a held button)
        for (const HIDP_BUTTON_CAPS& b : s.buttons) {
            if (b.UsagePage != 0x09) continue;
            int from = b.IsRange ? b.Range.UsageMin : b.NotRange.Usage;
            int to = b.IsRange ? b.Range.UsageMax : b.NotRange.Usage;
            for (int u = from; u <= to; ++u) in->push(u, now.count(u) != 0);
        }
    } else {
        for (int u : now)
            if (!s.down.count(u)) in->push(u, true);
        for (int u : s.down)
            if (!now.count(u)) in->push(u, false);
    }
    s.down = now;
    for (const HIDP_VALUE_CAPS& v : s.values) {
        int from = v.IsRange ? v.Range.UsageMin : v.NotRange.Usage;
        int to = v.IsRange ? v.Range.UsageMax : v.NotRange.Usage;
        for (int u = from; u <= to; ++u) {
            ULONG raw = 0;
            if (HidP_GetUsageValue(HidP_Input, v.UsagePage, v.LinkCollection, (USAGE)u, &raw, s.prep, (PCHAR)rep,
                                   len) != HIDP_STATUS_SUCCESS)
                continue;
            long val = signedValue(v, raw);
            auto key = std::make_pair((int)v.UsagePage, u);
            auto it = s.last.find(key);
            if (it != s.last.end() && it->second == val) continue;   // an event only when it moves
            s.last[key] = val;
            in->pushAxis({(int)v.UsagePage, u, val, (long)v.LogicalMin, (long)v.LogicalMax});
        }
    }
    s.first = false;
}

}  // namespace

void X52Input::start() {
    if (thread_.joinable()) return;
    stopping_ = false;
    started_ = false;
    thread_ = std::thread([this] { run(); });
    while (!started_) std::this_thread::yield();
}

void X52Input::stop() {
    if (!thread_.joinable()) return;
    stopping_ = true;
    thread_.join();
    connected_ = false;
}

void X52Input::run() {
    started_ = true;
    std::vector<OpenStick> sticks;
    auto lastScan = std::chrono::steady_clock::now() - std::chrono::seconds(10);
    while (!stopping_) {
        if (sticks.empty()) {
            auto now = std::chrono::steady_clock::now();
            if (now - lastScan >= std::chrono::seconds(1)) {
                lastScan = now;
                std::string name;
                sticks = openSticks(&name);
                if (!sticks.empty()) setConnected(true, name.empty() ? "X52" : name, describe(sticks));
            }
            if (sticks.empty()) {
                Sleep(100);
                continue;
            }
        }
        bool lost = false;
        for (OpenStick& s : sticks) {
            if (!s.pending) {
                ResetEvent(s.ov.hEvent);
                DWORD got = 0;
                BOOL ok = ReadFile(s.file, s.report.data(), (DWORD)s.report.size(), &got, &s.ov);
                if (!ok && GetLastError() != ERROR_IO_PENDING) {
                    lost = true;
                    break;
                }
                s.pending = true;
            }
            if (WaitForSingleObject(s.ov.hEvent, 5) == WAIT_OBJECT_0) {
                DWORD got = 0;
                s.pending = false;
                if (!GetOverlappedResult(s.file, &s.ov, &got, FALSE)) {
                    lost = true;
                    break;
                }
                handleReport(s, this);
            }
        }
        if (lost) {   // nothing can still be held on a stick that is gone
            for (OpenStick& s : sticks) closeStick(s);
            sticks.clear();
            for (int b = 1; b <= 64; ++b) push(b, false);
            releaseHat();
            setConnected(false, "", {});
        }
    }
    for (OpenStick& s : sticks) closeStick(s);
}

}  // namespace x52
