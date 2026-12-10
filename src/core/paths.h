// Paths in this program are UTF-8 strings. Windows reads a plain (narrow) path in the computer's local code page,
// so a folder such as C:\Users\Sérgio would not be found; these helpers hand Windows the wide form instead.
// On the Mac each one is the plain call it replaces.
#pragma once
#include <filesystem>
#include <string>
#include <vector>
#include <cerrno>

#ifdef _WIN32
#include <windows.h>
#include <io.h>
#else
#include <dirent.h>
#include <unistd.h>
#endif

namespace x52 {

#ifdef _WIN32
inline std::wstring widen(const std::string& s) {
    if (s.empty()) return std::wstring();
    int n = MultiByteToWideChar(CP_UTF8, 0, s.data(), (int)s.size(), nullptr, 0);
    std::wstring w(n, L'\0');
    MultiByteToWideChar(CP_UTF8, 0, s.data(), (int)s.size(), &w[0], n);
    return w;
}
inline std::string narrowUtf8(const std::wstring& w) {
    if (w.empty()) return std::string();
    int n = WideCharToMultiByte(CP_UTF8, 0, w.data(), (int)w.size(), nullptr, 0, nullptr, nullptr);
    std::string s(n, '\0');
    WideCharToMultiByte(CP_UTF8, 0, w.data(), (int)w.size(), &s[0], n, nullptr, nullptr);
    return s;
}
#endif

// For file streams and std::filesystem: std::ifstream f(fsPath(p)).
inline std::filesystem::path fsPath(const std::string& utf8Path) {
#ifdef _WIN32
    return std::filesystem::u8path(utf8Path);
#else
    return std::filesystem::path(utf8Path);
#endif
}

// A std::filesystem path back as a UTF-8 string.
inline std::string utf8(const std::filesystem::path& p) {
#ifdef _WIN32
    return p.u8string();
#else
    return p.string();
#endif
}

inline bool fileExists(const std::string& path) {
#ifdef _WIN32
    return GetFileAttributesW(widen(path).c_str()) != INVALID_FILE_ATTRIBUTES;
#else
    return access(path.c_str(), F_OK) == 0;
#endif
}

inline bool fileReadable(const std::string& path) {
#ifdef _WIN32
    return _waccess(widen(path).c_str(), 4) == 0;
#else
    return access(path.c_str(), R_OK) == 0;
#endif
}

#ifdef _WIN32
// Windows cannot delete or replace a file while another program (the app or the plugin) has it open, which the
// Mac allows. Such a moment is short: try again for up to about 0.2 s.
template <class F>
inline bool retryWhileBusy(F attempt) {
    for (int i = 0;; ++i) {
        if (attempt()) return true;
        DWORD e = GetLastError();
        if (i >= 10 || (e != ERROR_SHARING_VIOLATION && e != ERROR_ACCESS_DENIED && e != ERROR_LOCK_VIOLATION))
            return false;
        Sleep(20);
    }
}
#endif

// 0 when removed; otherwise -1 with errno set, as unlink() does.
inline int removeFile(const std::string& path) {
#ifdef _WIN32
    std::wstring w = widen(path);
    if (retryWhileBusy([&] { return DeleteFileW(w.c_str()) != 0; })) return 0;
    errno = GetLastError() == ERROR_FILE_NOT_FOUND || GetLastError() == ERROR_PATH_NOT_FOUND ? ENOENT : EACCES;
    return -1;
#else
    return unlink(path.c_str());
#endif
}

// The names in a folder, in the order the system gives them, without "." and "..". False if it cannot be read.
inline bool listDir(const std::string& dir, std::vector<std::string>& names) {
#ifdef _WIN32
    WIN32_FIND_DATAW fd;
    HANDLE h = FindFirstFileW(widen(dir + "\\*").c_str(), &fd);
    if (h == INVALID_HANDLE_VALUE) return false;
    do {
        std::string n = narrowUtf8(fd.cFileName);
        if (n != "." && n != "..") names.push_back(n);
    } while (FindNextFileW(h, &fd));
    FindClose(h);
    return true;
#else
    DIR* d = opendir(dir.c_str());
    if (!d) return false;
    while (dirent* e = readdir(d)) {
        std::string n = e->d_name;
        if (n != "." && n != "..") names.push_back(n);
    }
    closedir(d);
    return true;
#endif
}

}  // namespace x52
