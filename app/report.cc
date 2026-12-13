#include "app/report.h"

#include "geometry/shapes.h"
#include "strings/text.h"

namespace app {

std::string FormatAreaReport(const std::string& name, int width, int height) {
  return text::ToUpper(name) + ": area=" +
         std::to_string(geometry::RectangleArea(width, height)) +
         " perimeter=" + std::to_string(geometry::RectanglePerimeter(width, height));
}

}  // namespace app
