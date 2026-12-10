// The few file operations that differ between macOS and Windows, so the code that stores profiles stays the same
// on both. On the Mac each one is exactly the POSIX call it replaces.
#pragma once
#include <cerrno>
#include <string>
#include <system_error>

#include "../core/paths.h"

#ifdef _WIN32
#include <windows.h>
#include <io.h>
#else
#include <fcntl.h>
#include <sys/file.h>
#include <sys/stat.h>
#include <unistd.h>
#endif

namespace x52 {

inline bool makeDir(const std::string& path) {
#ifdef _WIN32
    return CreateDirectoryW(widen(path).c_str(), nullptr) || GetLastError() == ERROR_ALREADY_EXISTS;
#else
    return mkdir(path.c_str(), 0755) == 0;
#endif
}

// Removes a folder only when it is empty, as rmdir() does.
inline bool removeDir(const std::string& path) {
#ifdef _WIN32
    return RemoveDirectoryW(widen(path).c_str()) != 0;
#else
    return rmdir(path.c_str()) == 0;
#endif
}

// The last system error as a sentence (errno on the Mac, GetLastError() on Windows).
inline std::string lastErrorText() {
#ifdef _WIN32
    return std::system_category().message((int)GetLastError());
#else
    return std::generic_category().message(errno);
#endif
}

// When a file was last written (nanoseconds), its size and its file number (0 on Windows). False if it is not there.
inline bool fileTimes(const std::string& path, long long& ns, long long& size, long long& ino) {
#ifdef _WIN32
    WIN32_FILE_ATTRIBUTE_DATA d;
    if (!GetFileAttributesExW(widen(path).c_str(), GetFileExInfoStandard, &d)) return false;
    ns = (((long long)d.ftLastWriteTime.dwHighDateTime << 32) | d.ftLastWriteTime.dwLowDateTime) * 100LL;
    size = ((long long)d.nFileSizeHigh << 32) | d.nFileSizeLow;
    ino = 0;
    return true;
#else
    struct stat st;
    if (stat(path.c_str(), &st) != 0) return false;
    ns = (long long)st.st_mtimespec.tv_sec * 1000000000LL + st.st_mtimespec.tv_nsec;
    size = st.st_size;
    ino = (long long)st.st_ino;
    return true;
#endif
}

// Puts `from` in the place of `to`, replacing it if it is there (Windows's rename() refuses to replace).
inline bool replaceFile(const std::string& from, const std::string& to) {
#ifdef _WIN32
    std::wstring a = widen(from), b = widen(to);
    return retryWhileBusy([&] { return MoveFileExW(a.c_str(), b.c_str(), MOVEFILE_REPLACE_EXISTING) != 0; });
#else
    return rename(from.c_str(), to.c_str()) == 0;
#endif
}

// A lock that the system drops by itself when its holder ends. -1 when it could not be opened.
inline long long lockOpen(const std::string& path, bool create) {
#ifdef _WIN32
    // Opened without sharing: while one process has it open, nobody else can, which is the lock itself.
    HANDLE h = CreateFileW(widen(path).c_str(), GENERIC_READ | GENERIC_WRITE, 0, nullptr, create ? OPEN_ALWAYS : OPEN_EXISTING,
                           FILE_ATTRIBUTE_NORMAL, nullptr);
    return h == INVALID_HANDLE_VALUE ? -1 : (long long)(intptr_t)h;
#else
    return open(path.c_str(), (create ? O_CREAT : 0) | O_RDWR | O_CLOEXEC, 0644);
#endif
}
// True when this handle now holds the lock. On Windows holding it open already is the lock.
inline bool lockTake(long long h) {
#ifdef _WIN32
    return h >= 0;
#else
    return flock((int)h, LOCK_EX | LOCK_NB) == 0;
#endif
}
inline void lockClose(long long h) {
    if (h < 0) return;
#ifdef _WIN32
    CloseHandle((HANDLE)(intptr_t)h);
#else
    close((int)h);
#endif
}
// Whether the lock file is there but cannot be opened or taken (someone holds it). False if there is no file.
inline bool lockBusy(const std::string& path) {
#ifdef _WIN32
    HANDLE h = CreateFileW(widen(path).c_str(), GENERIC_READ | GENERIC_WRITE, 0, nullptr, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL,
                           nullptr);
    if (h != INVALID_HANDLE_VALUE) {
        CloseHandle(h);
        return false;
    }
    return GetLastError() == ERROR_SHARING_VIOLATION;
#else
    int f = open(path.c_str(), O_RDWR | O_CLOEXEC);
    if (f < 0) return false;
    bool busy = flock(f, LOCK_EX | LOCK_NB) != 0;
    close(f);
    return busy;
#endif
}

}  // namespace x52
