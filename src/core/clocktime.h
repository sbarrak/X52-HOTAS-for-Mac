// The time of day in GMT and locally, the same way on macOS and Windows (which has no gmtime_r, localtime_r or
// tm_gmtoff). On the Mac each one is exactly the call it replaces.
#pragma once
#include <ctime>

namespace x52 {

inline bool gmtTime(std::time_t t, std::tm& out) {
#ifdef _WIN32
    return gmtime_s(&out, &t) == 0;
#else
    return gmtime_r(&t, &out) != nullptr;
#endif
}

inline bool localTime(std::time_t t, std::tm& out) {
#ifdef _WIN32
    return localtime_s(&out, &t) == 0;
#else
    return localtime_r(&t, &out) != nullptr;
#endif
}

// How far local time is ahead of GMT at `t`, in seconds (summer time included).
inline long localOffsetSeconds(std::time_t t) {
    std::tm local{};
    if (!localTime(t, local)) return 0;
#ifdef _WIN32
    return (long)(_mkgmtime(&local) - t);
#else
    return local.tm_gmtoff;
#endif
}

}  // namespace x52
