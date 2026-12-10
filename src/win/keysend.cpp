// Typing keys on behalf of a joystick button on Windows (SendInput). Profiles store macOS key codes; each is mapped
// here to the Windows key in the same place on the keyboard. The Mac's Command key becomes Ctrl, which is what
// X-Plane's own shortcuts use on Windows. Windows needs no permission for this, so keysAllowed() is always true.
#include <windows.h>

#include <vector>

#include "../platform/keysend.h"

namespace x52 {

namespace {

struct Map {
    int mac;
    WORD vk;
};

const Map kMap[] = {
    {0, 'A'},  {1, 'S'},  {2, 'D'},  {3, 'F'},  {4, 'H'},  {5, 'G'},  {6, 'Z'},  {7, 'X'},  {8, 'C'},  {9, 'V'},
    {11, 'B'}, {12, 'Q'}, {13, 'W'}, {14, 'E'}, {15, 'R'}, {16, 'Y'}, {17, 'T'}, {18, '1'}, {19, '2'}, {20, '3'},
    {21, '4'}, {22, '6'}, {23, '5'}, {24, VK_OEM_PLUS}, {25, '9'}, {26, '7'}, {27, VK_OEM_MINUS}, {28, '8'},
    {29, '0'}, {30, VK_OEM_6}, {31, 'O'}, {32, 'U'}, {33, VK_OEM_4}, {34, 'I'}, {35, 'P'}, {36, VK_RETURN},
    {37, 'L'}, {38, 'J'}, {39, VK_OEM_7}, {40, 'K'}, {41, VK_OEM_1}, {42, VK_OEM_5}, {43, VK_OEM_COMMA},
    {44, VK_OEM_2}, {45, 'N'}, {46, 'M'}, {47, VK_OEM_PERIOD}, {48, VK_TAB}, {49, VK_SPACE}, {50, VK_OEM_3},
    {51, VK_BACK}, {53, VK_ESCAPE}, {65, VK_DECIMAL}, {67, VK_MULTIPLY}, {69, VK_ADD}, {75, VK_DIVIDE},
    {76, VK_RETURN /* keypad enter: extended */}, {78, VK_SUBTRACT}, {82, VK_NUMPAD0}, {83, VK_NUMPAD1},
    {84, VK_NUMPAD2}, {85, VK_NUMPAD3}, {86, VK_NUMPAD4}, {87, VK_NUMPAD5}, {88, VK_NUMPAD6}, {89, VK_NUMPAD7},
    {91, VK_NUMPAD8}, {92, VK_NUMPAD9}, {96, VK_F5}, {97, VK_F6}, {98, VK_F7}, {99, VK_F3}, {100, VK_F8},
    {101, VK_F9}, {103, VK_F11}, {105, VK_F13}, {106, VK_F16}, {107, VK_F14}, {109, VK_F10}, {111, VK_F12},
    {113, VK_F15}, {115, VK_HOME}, {116, VK_PRIOR}, {117, VK_DELETE}, {118, VK_F4}, {119, VK_END}, {120, VK_F2},
    {121, VK_NEXT}, {122, VK_F1}, {123, VK_LEFT}, {124, VK_RIGHT}, {125, VK_DOWN}, {126, VK_UP},
};

// Keys that Windows sends with the "extended" flag (the grey block between the main keys and the keypad).
bool extended(int mac) {
    switch (mac) {
        case 75: case 76: case 115: case 116: case 117: case 119: case 121: case 123: case 124: case 125: case 126:
            return true;
    }
    return false;
}

INPUT keyEvent(WORD vk, bool ext, bool down) {
    INPUT in = {};
    in.type = INPUT_KEYBOARD;
    in.ki.wVk = vk;
    in.ki.wScan = (WORD)MapVirtualKeyW(vk, MAPVK_VK_TO_VSC);
    in.ki.dwFlags = (ext ? KEYEVENTF_EXTENDEDKEY : 0) | (down ? 0 : KEYEVENTF_KEYUP);
    return in;
}

}  // namespace

bool keysAllowed() { return true; }

void requestKeyAccess() {}

void sendKey(const KeyCombo& k, bool down) {
    WORD vk = 0;
    for (const Map& m : kMap)
        if (m.mac == k.keycode) vk = m.vk;
    if (!vk) return;
    std::vector<WORD> mods;
    if (k.ctrl || k.cmd) mods.push_back(VK_CONTROL);   // Command is Ctrl here
    if (k.alt) mods.push_back(VK_MENU);
    if (k.shift) mods.push_back(VK_SHIFT);
    std::vector<INPUT> in;
    if (down) {
        for (WORD m : mods) in.push_back(keyEvent(m, false, true));
        in.push_back(keyEvent(vk, extended(k.keycode), true));
    } else {
        in.push_back(keyEvent(vk, extended(k.keycode), false));
        for (size_t i = mods.size(); i-- > 0;) in.push_back(keyEvent(mods[i], false, false));
    }
    SendInput((UINT)in.size(), in.data(), sizeof(INPUT));
}

}  // namespace x52
