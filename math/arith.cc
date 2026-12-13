#include "math/arith.h"

namespace math {

// Adding a comment.
// Adding a 2nd comment.
// Adding a 3rd comment.

int Add(int a, int b) { return a + b; }

int Multiply(int a, int b) { return a * b; }

int Power(int base, int exponent) {
  int result = 1;
  for (int i = 0; i < exponent; ++i)
    result = Multiply(result, base);
  return result;
}

int Negate(int a) { return -a; }

int Clamp(int value, int lo, int hi) {
  if (value < lo)
    return lo;
  if (value > hi)
    return hi;
  return value;
}

} // namespace math
