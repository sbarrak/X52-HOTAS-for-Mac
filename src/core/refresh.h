// How often the app does its two jobs: the work for the stick (reading it, its lights and screen) and refreshing
// the window. Pure C++.
#pragma once

namespace x52 {

constexpr double kFast = 0.05, kVisible = 0.2, kStickIdle = 1.0, kHidden = 2.0;   // seconds

struct Activity {
    bool driving = false;       // a stick is connected and this app, not X-Plane's plugin, drives it
    bool busy = false;          // calibrating, or the Demo is playing
    bool visible = false;       // a window of the app can be seen
    bool live = false;          // what can be seen moves with the stick: Test, Axes, calibration
};

// Seconds between two turns of the stick work. Hidden or not, driving the stick stays at full speed.
double stickInterval(const Activity& a);
// Seconds between two window refreshes.
double refreshInterval(const Activity& a);

}  // namespace x52
