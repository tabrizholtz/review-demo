#include "strings/text.h"

#include <cctype>

// Let's do a ci smoke test.

namespace text {

std::string ToUpper(const std::string &s) {
  std::string out = s;
  for (char &c : out)
    c = static_cast<char>(std::toupper(static_cast<unsigned char>(c)));
  return out;
}

std::string Repeat(const std::string &s, int times) {
  std::string out;
  for (int i = 0; i < times; ++i)
    out += s;
  return out;
}

} // namespace text
// 104310-3: strings team tidy-up
// 104310-6: strings team tidy-up
// 104310-9: strings team tidy-up
