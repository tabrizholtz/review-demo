#pragma once

#include <string>

namespace app {

// e.g. FormatAreaReport("room", 3, 4) -> "ROOM: area=12 perimeter=14"
std::string FormatAreaReport(const std::string& name, int width, int height);

}  // namespace app
