#include "callouts.h"

#include <algorithm>
#include <cmath>

namespace x52 {

std::vector<Spot> placeCallouts(const std::vector<Spot>& anchors, double width, double height, double radius) {
    const double lead = radius * 3.2;            // how far a number likes to be from its button
    const double apart = radius * 2 + 3;         // between two numbers
    const double clear = radius + 7;             // between a number and any button
    const size_t n = anchors.size();
    std::vector<Spot> out(n);

    // Start away from the buttons nearby: out of the crowd.
    for (size_t i = 0; i < n; ++i) {
        double cx = 0, cy = 0, count = 0;
        for (const Spot& a : anchors)
            if (std::hypot(a.x - anchors[i].x, a.y - anchors[i].y) < lead * 3) cx += a.x, cy += a.y, ++count;
        double dx = anchors[i].x - cx / count, dy = anchors[i].y - cy / count, len = std::hypot(dx, dy);
        if (len < 0.5) dx = anchors[i].x < width / 2 ? -1 : 1, dy = -0.3, len = std::hypot(dx, dy);
        out[i] = {anchors[i].x + dx / len * lead, anchors[i].y + dy / len * lead};
    }
    auto inside = [&](Spot& s) {
        s.x = std::max(radius + 1, std::min(width - radius - 1, s.x));
        s.y = std::max(radius + 1, std::min(height - radius - 1, s.y));
    };
    // Push `s` out to `min` from `from`; `turn` picks a way out when they coincide.
    auto push = [](Spot& s, const Spot& from, double min, double share, size_t turn) {
        double dx = s.x - from.x, dy = s.y - from.y, len = std::hypot(dx, dy);
        if (len >= min) return;
        if (len < 0.01) dx = std::cos(turn * 2.4), dy = std::sin(turn * 2.4), len = 1;
        s.x += dx / len * (min - len) * share;
        s.y += dy / len * (min - len) * share;
    };
    const int rounds = 600;
    for (int round = 0; round < rounds; ++round) {
        const bool settle = round >= rounds / 2;   // the second half only separates
        for (size_t i = 0; i < n; ++i) {
            if (!settle) {
                double dx = out[i].x - anchors[i].x, dy = out[i].y - anchors[i].y, len = std::max(0.01, std::hypot(dx, dy));
                double pull = (len - lead) * 0.05;
                out[i].x -= dx / len * pull;
                out[i].y -= dy / len * pull;
            }
            for (size_t j = i + 1; j < n; ++j) {
                Spot before = out[i];
                push(out[i], out[j], apart, 0.5, i + j);
                push(out[j], before, apart, 0.5, i + j + 3);
            }
            for (size_t j = 0; j < n; ++j) push(out[i], anchors[j], clear, 1, i + j);
            inside(out[i]);
        }
    }
    return out;
}

}  // namespace x52
