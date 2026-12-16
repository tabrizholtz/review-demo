#pragma once

namespace geometry {

int RectangleArea(int width, int height);
int SquareArea(int side);
int RectanglePerimeter(int width, int height);

// Area of a rectangle whose sides are each limited to [0, max_side].
int ClampedRectangleArea(int width, int height, int max_side);

}  // namespace geometry
