#include "geometry/shapes.h"

#include "gtest/gtest.h"

TEST(ShapesTest, RectangleArea) { EXPECT_EQ(geometry::RectangleArea(3, 4), 12); }

TEST(ShapesTest, SquareArea) { EXPECT_EQ(geometry::SquareArea(5), 25); }

TEST(ShapesTest, RectanglePerimeter) {
  EXPECT_EQ(geometry::RectanglePerimeter(3, 4), 14);
}
