#pragma once

#include <string>

namespace fbv_exact {

// One BinTools file becomes the only held shape. A later load replaces it.
// Failure leaves the previous shape untouched and does not throw.
std::string load_file(const char* path, int max_bytes, int max_ms);

// Drops the held shape. Safe to call when nothing is held.
std::string drop();

// Measures the held shape. Empty when nothing is held.
std::string measure();

// Distance from the held shape to a second file. The held shape stays.
std::string distance_to(const char* path, int max_bytes, int max_ms);

}  // namespace fbv_exact
