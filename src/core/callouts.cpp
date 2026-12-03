#include "callouts.h"

#include <algorithm>

namespace x52 {

namespace {

// Heights for numbers wanted at `wanted` (already rising): at least `gap` apart, inside [low, high], and each as
// near to what is wanted as that allows (neighbours that would collide share their middle).
std::vector<double> spread(const std::vector<double>& wanted, double gap, double low, double high) {
    struct Block { double sum; int count; };
    std::vector<Block> blocks;
    for (size_t i = 0; i < wanted.size(); ++i) {
        blocks.push_back({wanted[i] - i * gap, 1});
        while (blocks.size() > 1) {
            Block b = blocks.back(), a = blocks[blocks.size() - 2];
            if (a.sum / a.count <= b.sum / b.count) break;
            blocks.pop_back();
            blocks.back() = {a.sum + b.sum, a.count + b.count};
        }
    }
    const double top = high - (wanted.empty() ? 0 : (wanted.size() - 1) * gap);
    std::vector<double> out;
    for (const Block& b : blocks)
        for (int k = 0; k < b.count; ++k) {
            double base = std::max(low, std::min(top, b.sum / b.count));
            out.push_back(base + out.size() * gap);
        }
    return out;
}

double turn(const Spot& a, const Spot& b, const Spot& c) { return (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x); }

bool cross(const Spot& a, const Spot& b, const Spot& c, const Spot& d) {
    return turn(a, b, c) * turn(a, b, d) < 0 && turn(c, d, a) * turn(c, d, b) < 0;
}

}  // namespace

std::vector<Spot> placeCallouts(const std::vector<Spot>& anchors, const Columns& c) {
    std::vector<Spot> out(anchors.size());
    for (bool left : {true, false}) {
        std::vector<size_t> side;
        for (size_t i = 0; i < anchors.size(); ++i)
            if ((anchors[i].x < c.split) == left) side.push_back(i);
        if (side.empty()) continue;
        std::sort(side.begin(), side.end(), [&](size_t a, size_t b) { return anchors[a].y < anchors[b].y; });
        std::vector<double> wanted;
        for (size_t i : side) wanted.push_back(anchors[i].y);
        const double low = c.radius + 1, high = c.height - c.radius - 1;
        double gap = c.radius * 2 + 7;
        if (side.size() > 1) gap = std::min(gap, (high - low) / (side.size() - 1));
        const std::vector<double> ys = spread(wanted, gap, low, high);
        for (size_t k = 0; k < side.size(); ++k) out[side[k]] = {left ? c.left : c.right, ys[k]};
        // Two lines that cross swap their numbers: each swap makes the lines shorter together, so this ends.
        bool again = true;
        for (int round = 0; again && round < 200; ++round) {
            again = false;
            for (size_t k = 0; k < side.size(); ++k)
                for (size_t j = k + 1; j < side.size(); ++j) {
                    const size_t a = side[k], b = side[j];
                    if (cross(anchors[a], out[a], anchors[b], out[b])) {
                        std::swap(out[a], out[b]);
                        again = true;
                    }
                }
        }
    }
    return out;
}

}  // namespace x52
