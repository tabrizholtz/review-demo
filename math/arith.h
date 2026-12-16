#pragma once

namespace math {

int Add(int a, int b);
int Multiply(int a, int b);
int Power(int base, int exponent);

// Limits value to the range [lo, hi].
int Clamp(int value, int lo, int hi);

int Negate(int a);

}  // namespace math
