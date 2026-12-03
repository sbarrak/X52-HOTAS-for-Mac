// Where to put the numbers of a picture of the stick: in a column on each side, clear of the stick, joined to
// their buttons by straight lines that do not cross. Pure C++.
#pragma once
#include <vector>

namespace x52 {

struct Spot { double x = 0, y = 0; };

struct Columns {
    double left = 0, right = 0;   // where the two columns of numbers are, outside the stick
    double split = 0;             // buttons left of this get their number on the left
    double height = 0;            // the room there is, from 0
    double radius = 0;            // of a number's circle
};

// One number position per button (`anchors`).
std::vector<Spot> placeCallouts(const std::vector<Spot>& anchors, const Columns& c);

}  // namespace x52
