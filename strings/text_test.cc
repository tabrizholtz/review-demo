#include "strings/text.h"

#include "gtest/gtest.h"

TEST(TextTest, ToUpper) { EXPECT_EQ(text::ToUpper("bazel"), "BAZEL"); }

TEST(TextTest, Repeat) {
  EXPECT_EQ(text::Repeat("ab", 3), "ababab");
  EXPECT_EQ(text::Repeat("x", 0), "");
}
