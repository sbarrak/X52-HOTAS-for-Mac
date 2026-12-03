#include "weapons.h"

#include <string>

namespace x52 {
namespace {

bool fires(const Action& action, Weapon weapon) {
    for (const Step& s : action) {
        if (s.kind != StepKind::Command) continue;
        const std::string& c = s.text;
        if (weapon == Weapon::Gun && c == "sim/weapons/fire_guns") return true;
        if (weapon == Weapon::Missile && (c == "sim/weapons/fire_any_armed" || c == "laminar/f14/wpns/fwd_weapon_trigger"))
            return true;
        if (weapon == Weapon::Bomb && c == "sim/weapons/fire_air_to_ground") return true;
    }
    return false;
}

}  // namespace

std::vector<int> weaponButtons(const Profile& profile, int layer, Weapon weapon) {
    std::vector<int> out;
    for (int button = 1; button <= kMaxButton; ++button) {
        if (profile.isReserved(button)) continue;
        const Binding* b = profile.find(button, layer);
        if (b && (fires(b->press, weapon) || fires(b->hold, weapon))) out.push_back(button);
    }
    return out;
}

}  // namespace x52
