#include "app/report.h"

#include "gtest/gtest.h"

TEST(ReportTest, FormatsAreaAndPerimeter) {
  EXPECT_EQ(app::FormatAreaReport("room", 3, 4), "ROOM: area=12 perimeter=14");
}
