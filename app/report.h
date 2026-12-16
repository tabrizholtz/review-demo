#pragma once

#include <string>

namespace app {

// e.g. FormatAreaReport("room", 3, 4) -> "ROOM: area=12 perimeter=14"
std::string FormatAreaReport(const std::string& name, int width, int height);

// e.g. FormatClampedAreaReport("room", 30, 4, 10) -> "ROOM: clamped area=40"
std::string FormatClampedAreaReport(const std::string& name, int width, int height,
                                    int max_side);

}  // namespace app
