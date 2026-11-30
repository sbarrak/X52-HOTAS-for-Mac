// Where to put the numbers around a picture of the stick: near their buttons but not on them, and not on each
// other. A line joins each number to its button. Pure C++.
#pragma once
#include <vector>

namespace x52 {

struct Spot { double x = 0, y = 0; };

// `anchors` are the buttons, `radius` the size of a number's circle, in the units of the picture as shown
// (`width` x `height`). Returns one number position per anchor, inside the picture.
std::vector<Spot> placeCallouts(const std::vector<Spot>& anchors, double width, double height, double radius);

}  // namespace x52
