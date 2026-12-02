// Which buttons of a profile fire which weapon, for the Military skin's armament display. It is told by X-Plane's
// commands (and the F-14's own trigger), so a button that fires by other means is not counted. Pure C++.
#pragma once
#include <vector>

#include "profile.h"

namespace x52 {

enum class Weapon { Missile = 0, Gun = 1, Bomb = 2 };

// The buttons whose press or hold in `layer` (1..3 the mode, 4..6 with the pinkie; Any mode where the layer has
// nothing) fires `weapon`, lowest first.
std::vector<int> weaponButtons(const Profile& profile, int layer, Weapon weapon);

}  // namespace x52
