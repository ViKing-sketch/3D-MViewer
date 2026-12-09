#pragma once

#include "math.hpp"

#include <cmath>
#include <cstdint>
#include <map>
#include <tuple>
#include <vector>

namespace fbv {

// Coarser mesh for lod1. Vertices that fall in the same cell become one.
// Degenerate triangles are dropped. A result that is empty or not smaller
// than [mesh] is discarded and [mesh] itself is returned.
inline TriMesh coarse_lod(const TriMesh& mesh, double cell_m) {
  const std::size_t verts = mesh.position.size() / 3;
  if (cell_m < 1e-9 || verts == 0 || mesh.indices.size() < 3) return mesh;
  struct Key {
    int x = 0;
    int y = 0;
    int z = 0;
    bool operator<(const Key& other) const {
      return std::tie(x, y, z) < std::tie(other.x, other.y, other.z);
    }
  };
  std::map<Key, std::uint32_t> cell_index;
  std::vector<std::uint32_t> remap(verts, 0);
  std::vector<Vec3> reps;
  reps.reserve(verts);
  for (std::size_t i = 0; i < verts; ++i) {
    const Key key{
        static_cast<int>(std::floor(mesh.position[i * 3] / cell_m)),
        static_cast<int>(std::floor(mesh.position[i * 3 + 1] / cell_m)),
        static_cast<int>(std::floor(mesh.position[i * 3 + 2] / cell_m)),
    };
    const auto found = cell_index.find(key);
    if (found == cell_index.end()) {
      const auto id = static_cast<std::uint32_t>(reps.size());
      cell_index.emplace(key, id);
      remap[i] = id;
      reps.push_back({mesh.position[i * 3], mesh.position[i * 3 + 1], mesh.position[i * 3 + 2]});
    } else {
      remap[i] = found->second;
    }
  }
  TriMesh out;
  for (std::size_t t = 0; t + 2 < mesh.indices.size(); t += 3) {
    const auto ia = mesh.indices[t];
    const auto ib = mesh.indices[t + 1];
    const auto ic = mesh.indices[t + 2];
    if (ia >= verts || ib >= verts || ic >= verts) continue;
    const auto a = remap[ia];
    const auto b = remap[ib];
    const auto c = remap[ic];
    if (a == b || b == c || a == c) continue;
    add_triangle(out, reps[a], reps[b], reps[c]);
  }
  if (out.indices.size() < 3 || out.indices.size() >= mesh.indices.size()) return mesh;
  return out;
}

// At least 5 cm, and never finer than eight linear-deflection steps.
inline double lod1_cell_m(double linear_deflection_m) {
  const double from_deflection = linear_deflection_m * 8.0;
  return from_deflection > 0.05 ? from_deflection : 0.05;
}

}  // namespace fbv
