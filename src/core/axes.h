// Flight axes processed by the plugin instead of X-Plane: dead zone, response curve and inversion.
// Off by default (X-Plane stays in charge); a profile can switch it on. Pure C++.
#pragma once
#include <map>
#include <string>
#include <vector>

namespace x52 {

struct AxisCurve {
    int deadzone = 5;     // percent of the travel that does nothing (around the centre; at the bottom for the throttle)
    int expo = 0;         // 0 linear .. 100 fully cubic: gentle near the middle, full travel kept at the ends
    bool invert = false;
};

// What a throttle dial does (lower "i" dial 0x33, upper "E" dial 0x34). The plugin drives it from the dial's steady value.
// 3 and up are smooth levers (see LeverJob).
enum class DialUse { None = 0, SpeedBrake = 1, Zoom = 2, Prop = 3, Mixture = 4, RudderTrim = 5, AileronTrim = 6,
                     CowlFlaps = 7, CarbHeat = 8 };
constexpr int kDialUseCount = 9;

struct AxisSettings {
    // true: the plugin writes the stick and twist (roll, pitch, yaw) into X-Plane, replacing its own joystick reading.
    bool overrideXPlane = false;
    // true: the plugin drives the throttle (engine power and the cockpit levers), whatever X-Plane's own axis
    // assignment does. Separate from the stick, so a helicopter's lever (the collective) can stay X-Plane's.
    // A file without its own line takes the value of axis_override (older files drove both with that one switch).
    bool pluginThrottle = false;
    // false: in a helicopter the lever is left to X-Plane even with pluginThrottle on (there it is the collective).
    // The common profile has it off, as it also serves helicopters without a profile of their own.
    bool throttleInHelicopters = true;
    // The stick starts soft around the centre (X-Plane's own default curve is not linear either); the X52's
    // short, light-sprung stick is far too twitchy for the elevator with a straight line. The throttle stays linear.
    AxisCurve roll = {3, 40, false}, pitch = {3, 50, false}, yaw = {3, 30, false}, throttle;
    // While the plugin drives the stick (overrideXPlane), X-Plane's own processing is skipped, so the plugin
    // does its job instead:
    // smoothingMs: small, slow changes (jitter, hand tremor) are smoothed over about this long; big or quick
    // moves, such as letting go of the stick, reach X-Plane at once. 0 = off.
    int smoothingMs = 60;
    // damping 0..100: a light pitch and roll damper, standing in for X-Plane's stability augmentation. It only
    // acts with the stick near the centre and is capped at a few percent of the travel. 0 = off.
    int damping = 30;
    // The dials and the slider: only a "steady" percentage (deadzone field), so a value that flickers by a hair stays put.
    AxisCurve lowerRotary = {2, 0, false}, upperRotary = {2, 0, false}, slider = {2, 0, false};
    // The slider on the throttle sets the flap handle, at the aircraft's own detents (independent of overrideXPlane).
    // A high slider reading is flaps fully deployed, a low one flaps up; slider.invert ("Invert flaps") swaps that.
    // On the X52, with it off (as in the ready-made profiles), the slider pushed away from you deploys the flaps.
    bool sliderFlaps = false;
    // The dials: SpeedBrake sets the speed brake in four steps (armed, retracted, half, full), Zoom zooms the view a
    // step at a time. lowerRotary.invert / upperRotary.invert turn them the other way.
    DialUse lowerUse = DialUse::SpeedBrake, upperUse = DialUse::Zoom;
    // Zoom strength: steps of X-Plane's own zoom (sim/general/zoom_in / zoom_out) per full turn of a dial, 12..480.
    int zoomSteps = 96;
    // The scroll wheel behind the throttle (buttons 17 forward, 18 back): when a notch runs X-Plane's zoom in or zoom
    // out, it zooms this many steps instead of one (1..24; 1 is what it always did).
    int wheelZoomSteps = 1;
    // A dial set to a lever job covers From..To percent of the job's range (after the aircraft's limits) in one full
    // turn. From above To turns it the other way.
    int lowerFrom = 0, lowerTo = 100, upperFrom = 0, upperTo = 100;
};

// The scroll wheel behind the throttle is three buttons (17 forward, 18 back, 19 click), so it has no value of its
// own: the meter remembers the last notch and how many net notches forward it has been turned, for the controls list.
struct WheelMeter {
    int net = 0;                // forward notches minus back notches since it was reset
    int last = 0;               // 17, 18 or 19: the last thing the wheel did (0: nothing yet)
    double at = -1e9;           // when (seconds)
    void notch(int button, double now);   // a press of button 17, 18 or 19 (anything else is ignored)
    bool moving(double now) const { return now - at < 1.5; }
    std::string text() const;   // "forward  net +3", "back  net -1", "click", or "turn it" before anything happened
};

// The X-Plane value a stick axis replaces.
struct AxisTarget {
    int usagePage, usage;
    const char* name;          // "roll", "pitch", "yaw", "throttle"
    const char* dataref;       // written every frame while the override is on
    const char* overrideRef;   // set to 1 so X-Plane stops writing `dataref` itself
    bool centred;              // -1..1 (true) or 0..1 (false)
    int count;                 // values in the dataref: 1, or one per engine for the throttle
};
const AxisTarget* axisTarget(int usagePage, int usage);   // nullptr: not a flight axis
AxisCurve& axisCurve(AxisSettings& s, int usage);          // the curve for a flight axis usage (roll when unknown)
const AxisCurve& axisCurve(const AxisSettings& s, int usage);

// The curve of a dial (0x33 lower rotary, 0x34 upper rotary, 0x36 slider); nullptr for anything else.
AxisCurve* dialCurve(AxisSettings& s, int usage);
// What a dial does (0x33 lower, 0x34 upper); nullptr for anything else.
DialUse* dialUse(AxisSettings& s, int usage);
// The value to show: `shown` stays until `value` is more than pct % of the travel away; the ends are always reached.
long steadyValue(long shown, long value, long min, long max, int pct);

// Raw value -> -1..1 (centred) or 0..1.
double normalizeAxis(long value, long min, long max, bool centred);
// Dead zone, curve and inversion applied to a normalised value.
double shapeAxis(double x, const AxisCurve& c, bool centred);

// The stick's own centre and ends, measured by a calibration (raw stick values). Not part of a profile: it
// belongs to the stick, so it is kept in its own file next to the profiles.
struct AxisCalibration {
    long min = 0, centre = 0, max = 0;
    // What the stick sends hands off, in percent of the travel (-25..25; 0 = exactly zero). X-Plane's own axis
    // reads the middle of the range as zero, so a stick that rests a little off the middle (an X52's pitch often
    // does) used to send that bias to every aircraft, which then flew trimmed for it. Calibration alone makes the
    // resting point zero and takes the bias away; this puts it back (negative: forward, nose down).
    int offset = 0;
    bool valid() const { return min < centre && centre < max; }
};
constexpr int kMaxStickOffset = 25;
// A shaped stick value (-1..1) moved so that hands off (0) becomes offsetPct % of the travel while both ends stay
// at full travel: each side is scaled on its own. 0 changes nothing.
double offsetStick(double y, int offsetPct);
// A new calibration (measured again) keeps the offsets of the one it replaces, for the axes it measured.
void keepStickOffsets(const std::map<int, AxisCalibration>& old, std::map<int, AxisCalibration>& fresh);
// Raw value -> -1..1 with the centre at 0: with a calibration each side is scaled on its own, from the
// measured centre to the measured end (beyond the end stays at full travel); without one, the full HID range.
double normalizeStick(long value, long min, long max, const AxisCalibration* cal);
// usage -> calibration, as kept in the file: "<usage> <min> <centre> <max> [offset]" per line (older versions read
// the first four numbers and ignore the offset). Broken lines are skipped.
std::map<int, AxisCalibration> parseCalibration(const std::string& text);
std::string serializeCalibration(const std::map<int, AxisCalibration>& cal);

// Calibrating: start(), move the stick and twist to every limit (feed() every frame), let go, finish().
// Stick left/right and forward/back must be measured; the twist is measured when it was moved all the way too.
class StickCalibrator {
public:
    void start();
    void cancel() { active_ = false; }
    bool active() const { return active_; }
    void feed(int usage, long value, long min, long max);
    // What has been seen of an axis since start(): the lowest and highest raw values and the HID range. False
    // while the axis has not reported anything.
    bool reached(int usage, long& lo, long& hi, long& min, long& max) const;
    // rest: where each axis is now (the stick let go). False, with `error` saying what to do, when the stick was
    // not moved far enough or is not resting near its middle; `out` is left alone then.
    bool finish(const std::map<int, long>& rest, std::map<int, AxisCalibration>& out, std::string* error);

private:
    struct Seen {
        long lo, hi, min, max;
    };
    std::map<int, Seen> seen_;
    bool active_ = false;
};

// One frame of the stick smoothing: `prev` is what was sent last, `x` the new shaped value, `dt` the frame time.
// Small changes are smoothed over about `ms`; the bigger the change the quicker it follows, and a change of a
// tenth of the travel or more (a quick move, letting go of the stick) is passed on at once. ms <= 0: off.
// dt <= 0 (sim paused, no time passing): `prev` stays.
double smoothStick(double prev, double x, double dt, int ms);

// The damper: `cmd` is the pilot's stick (-1..1, X-Plane's sense), `rateDegS` the aircraft's rate about the
// same axis (pitch rate Q for the elevator, roll rate P for the ailerons), strength 0..100. Adds a small input
// against the rate, fading out as the stick moves away from the centre (none from half travel) and capped at
// 15 % of the travel at full strength. The pilot can always override it.
double dampStick(double cmd, double rateDegS, int strength);

// The dials. kZoomClicksPerTravel: the zoomClicks default (a profile's zoomSteps is what the plugin uses). The kXpAxis values are X-Plane's
// own axis assignments (sim/joystick/joystick_axis_assignments) for the same jobs: with one of them in use, X-Plane
// drives that job itself and the plugin leaves it alone.
constexpr int kZoomClicksPerTravel = 24;
constexpr int kXpAxisSpeedbrakes = 14, kXpAxisViewZoom = 43;
// The speed-brake handle for a dial position 0..1 (after Invert), in four equal steps: -0.5 armed, 0 retracted,
// 0.5 half, 1 full (X-Plane's sim/cockpit2/controls/speedbrake_ratio).
double speedBrakeFor(double x);
// Whole zoom steps between `anchor` and `x` (both 0..1), positive = zoom in. `anchor` moves by the steps returned, so
// what is left over counts towards the next step.
int zoomClicks(double& anchor, double x, int clicksPerTravel = kZoomClicksPerTravel);

// A smooth dial job: the dial sets an X-Plane value anywhere in the game's range, like a knob or lever.
struct LeverJob {
    DialUse use;
    const char* name;          // "Prop", "Rudder trim", ... (window and app labels)
    const char* dataref;
    bool perEngine;            // an array with one value per engine: every engine is written
    double lo, hi;             // the game's range
    const char* limLow;        // aircraft limits (nullptr: none): the range becomes -limLow .. +limHigh,
    const char* limHigh;
    bool limAbsolute;          // or limLow .. limHigh as they are (the prop governor's speeds)
    // X-Plane's own axis assignments for the same job (its joy_use numbers; 0 ends the list): with one in use,
    // X-Plane drives the job itself and the plugin leaves it alone.
    int xpAxis[5];
};
const LeverJob* leverJob(DialUse use);   // nullptr for None, SpeedBrake and Zoom
const char* dialUseName(DialUse use);    // every job; "Nothing" for None
// The lever value for a dial position x (0..1, after Invert): From..To percent of lo..hi.
double leverValue(double x, double lo, double hi, int fromPct, int toPct);
// Soft takeover, one per dial. Waiting (not held), the dial writes nothing until it reaches X-Plane's own value;
// held, it writes every change until X-Plane's value moves away from what it last wrote (a button, the mouse or
// the autopilot, by any amount), and then it waits again. Having let go, it takes over again only when turned across
// X-Plane's value, so a small trim step is not undone by the next turn.
struct LeverPickup {
    bool held = false;
    bool letGo = false;        // something else moved the value since the dial last held it
    double lastWritten = 0;
    double lastTarget = 0;
    bool seen = false;         // lastTarget is set
    double waitingSince = 0;   // From = To: when it last let go (the dial must be turned after this to write)
    std::vector<double> offsets;   // per engine: its lever's distance from engine 0's (split levers)
    std::vector<double> written;   // per engine: what the dial last wrote
};
// How far X-Plane's value may be from what the dial wrote and still count as unmoved, as a share of the pickup
// tolerance (1 % of the range): float rounding only.
constexpr double kLeverMovedShare = 0.01;
// target: the dial's lever value now; sim: X-Plane's value; tol: 1 % of the range. True: write `target` now.
// An empty range (tol 0) never writes.
bool leverMayWrite(LeverPickup& s, double target, double sim, double tol);
// Every engine's value for a lever job: engine 0 gets `target` and the others keep their distance from it (split
// levers stay split), within lo..hi. An engine moved by something else since the dial last wrote it (beyond `eps`)
// keeps its new distance. `sim`: X-Plane's values now, one per engine.
std::vector<double> leverEngines(LeverPickup& s, const std::vector<double>& sim, double target, double lo, double hi,
                                 double eps);

// The plugin's throttle beside X-Plane's autothrottle. While the autothrottle really works, the plugin lets go of the
// throttle so the autothrottle can drive the power. Once it is off, the X52 lever takes over again only when it comes
// within `tol` of the power the autothrottle left, or is moved past it, so the power never jumps to wherever the lever
// happened to be.
struct ThrottleHandover {
    bool waiting = false;      // the autothrottle had the throttle: the lever must reach X-Plane's power first
    bool seen = false;         // lastLever is set (since waiting began)
    double lastLever = 0;
};
constexpr double kThrottlePickup = 0.02;   // 2 % of the throttle's travel
// lever: the X52 lever's power (0..1, after its curve); sim: X-Plane's throttle handle. True: the plugin writes the
// lever's power this frame.
bool throttleMayWrite(ThrottleHandover& s, bool autothrottle, double lever, double sim, double tol = kThrottlePickup);

// The flap handle (0 up .. 1 fully down) for a slider position 0..1: the nearest of the aircraft's `detents` stops
// (0, 1/n, ..., 1), or the position itself when the aircraft reports no detents.
double flapHandleFor(double slider, int detents);

}  // namespace x52
