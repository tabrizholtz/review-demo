#include "geometry/shapes.h"

#include "math/arith.h"

namespace geometry {

int RectangleArea(int width, int height) { return math::Multiply(width, height); }

int SquareArea(int side) { return math::Power(side, 2); }

int RectanglePerimeter(int width, int height) {
  return math::Multiply(2, math::Add(width, height));
}

}  // namespace geometry
