// The squeeze selector's values: how the contour that marks the chosen one of several side-by-side choices moves
// and looks. They come from a values file (see ui-objects/squeeze-selector/RULES.md); anything missing or out of
// range falls back to the standard value here. Pure C++.
#pragma once
#include <string>

namespace x52 {

struct SqueezeValues {
    // Movement.
    double thinness = 0.70;       // share of the height removed at the middle of a squeeze area (0 to 0.95)
    double area = 0.71;           // length of an area, as a share of one step (a choice's width plus the space)
    double fade = 0.48;           // fade distance, as a share of one step
    double duration = 1.50;       // seconds for one movement
    // Glass look.
    std::string frost = "clear";  // "off", "clear" or "regular" (Liquid Glass), "material" (frosted)
    double tint = 0.35;           // strength of the accent tint in the glass
    double border = 2.5;          // thickness of the contour, in points
    double borderOpacity = 1.0;
    double distortion = 0;        // bending of what is behind the contour; not drawn yet
};

// Which entry of the values file a skin layout reads: "Glass Cockpit" for the glass layout (so Crystal, Frost and any
// copy of it follow Glass Cockpit), "Home Base" for the home layout; "" for a layout without the selector.
std::string squeezeKey(const std::string& layout);

// The values for `key`: the standard values in the code, then the file's "standard", then the file's own entry for
// `key`. `local` (the copy in the support folder) replaces `builtIn` when it can be read; an empty or broken one
// falls back to `builtIn`, and a broken `builtIn` to the code's values. A value of the wrong kind or out of range is
// skipped, so one bad value costs only itself.
SqueezeValues squeezeValues(const std::string& builtIn, const std::string& local, const std::string& key);

}  // namespace x52
