#pragma once
#include <QWindow>

// Puts the system's glass backdrop behind `window` (Windows 11 Acrylic). False where there is none: then the page
// draws its own background instead.
bool applyGlassBackdrop(QWindow* window);
