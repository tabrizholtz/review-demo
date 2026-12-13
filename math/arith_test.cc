#include "math/arith.h"

#include "gtest/gtest.h"

TEST(ArithTest, Add) { EXPECT_EQ(math::Add(2, 3), 5); }

TEST(ArithTest, Multiply) { EXPECT_EQ(math::Multiply(4, 5), 20); }

TEST(ArithTest, Power) {
  EXPECT_EQ(math::Power(2, 10), 1024);
  EXPECT_EQ(math::Power(7, 0), 1);
}

TEST(ArithTest, Clamp) {
  EXPECT_EQ(math::Clamp(5, 0, 10), 5);
  EXPECT_EQ(math::Clamp(-3, 0, 10), 0);
  EXPECT_EQ(math::Clamp(42, 0, 10), 10);
}
