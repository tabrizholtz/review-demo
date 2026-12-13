#include "math/arith.h"

#include "gtest/gtest.h"

TEST(ArithTest, Add) { EXPECT_EQ(math::Add(2, 3), 5); }

TEST(ArithTest, Multiply) { EXPECT_EQ(math::Multiply(4, 5), 20); }

TEST(ArithTest, Power) {
  EXPECT_EQ(math::Power(2, 10), 1024);
  EXPECT_EQ(math::Power(7, 0), 1);
}
