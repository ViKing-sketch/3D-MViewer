#include "exact_session.hpp"

#include <BinTools.hxx>
#include <BRepAdaptor_Curve.hxx>
#include <BRepExtrema_DistShapeShape.hxx>
#include <BRepGProp.hxx>
#include <BRepPrimAPI_MakeBox.hxx>
#include <BRep_Tool.hxx>
#include <GCPnts_AbscissaPoint.hxx>
#include <GProp_GProps.hxx>
#include <TopExp_Explorer.hxx>
#include <TopoDS.hxx>
#include <TopoDS_Edge.hxx>
#include <TopoDS_Face.hxx>
#include <GeomAbs_CurveType.hxx>
#include <gp_Dir.hxx>

#include <algorithm>
#include <chrono>
#include <cmath>
#include <fstream>
#include <set>
#include <sstream>
#include <string>
#include <vector>

namespace fbv_exact {
namespace {

TopoDS_Shape g_shape;
bool g_held = false;

std::string num(double value) {
  std::ostringstream out;
  out.setf(std::ios::fixed);
  out.precision(6);
  out << value;
  return out.str();
}

std::string join(const std::vector<double>& values) {
  std::ostringstream out;
  for (std::size_t i = 0; i < values.size(); ++i) {
    if (i != 0) out << ',';
    out << num(values[i]);
  }
  return out.str();
}

bool read_shape(const char* path, int max_bytes, int max_ms, TopoDS_Shape& out, std::string& error) {
  if (path == nullptr || path[0] == '\0') {
    error = "read=fail reason=read\n";
    return false;
  }
  std::ifstream in(path, std::ios::binary);
  if (!in) {
    error = "read=fail reason=read\n";
    return false;
  }
  in.seekg(0, std::ios::end);
  const auto size = static_cast<long long>(in.tellg());
  in.seekg(0, std::ios::beg);
  if (size <= 0) {
    error = "read=fail reason=read\n";
    return false;
  }
  if (max_bytes > 0 && size > max_bytes) {
    error = "read=fail reason=memory bytes=" + std::to_string(size) + "\n";
    return false;
  }
  const auto started = std::chrono::steady_clock::now();
  TopoDS_Shape shape;
  try {
    BinTools::Read(shape, in);
  } catch (const std::exception& ex) {
    error = std::string("read=fail reason=read ") + ex.what() + "\n";
    return false;
  } catch (...) {
    error = "read=fail reason=read\n";
    return false;
  }
  const auto elapsed = std::chrono::duration_cast<std::chrono::milliseconds>(
                           std::chrono::steady_clock::now() - started)
                           .count();
  if (shape.IsNull()) {
    error = "read=fail reason=read\n";
    return false;
  }
  if (max_ms > 0 && elapsed > max_ms) {
    error = "read=fail reason=time elapsed_ms=" + std::to_string(elapsed) + "\n";
    return false;
  }
  out = shape;
  error = "read=ok bytes=" + std::to_string(size) + " elapsed_ms=" + std::to_string(elapsed) + "\n";
  return true;
}

std::vector<double> unique_sorted(const std::vector<double>& values) {
  std::set<long long> seen;
  std::vector<double> out;
  for (double value : values) {
    if (!(value > 1e-9)) continue;
    const auto key = static_cast<long long>(std::llround(value * 1e6));
    if (!seen.insert(key).second) continue;
    out.push_back(value);
    if (out.size() == 24) break;
  }
  std::sort(out.begin(), out.end());
  return out;
}

}  // namespace

std::string load_file(const char* path, int max_bytes, int max_ms) {
  TopoDS_Shape shape;
  std::string text;
  if (!read_shape(path, max_bytes, max_ms, shape, text)) return text;
  g_shape = shape;
  g_held = true;
  return text + "held=1\n";
}

std::string drop() {
  g_shape = TopoDS_Shape();
  g_held = false;
  return "held=0\n";
}

std::string measure() {
  if (!g_held || g_shape.IsNull()) return "measure=fail reason=empty\n";
  try {
    GProp_GProps volume;
    BRepGProp::VolumeProperties(g_shape, volume);
    GProp_GProps area;
    BRepGProp::SurfaceProperties(g_shape, area);
    std::vector<double> edges;
    double radius = -1;
    for (TopExp_Explorer exp(g_shape, TopAbs_EDGE); exp.More(); exp.Next()) {
      const TopoDS_Edge edge = TopoDS::Edge(exp.Current());
      BRepAdaptor_Curve curve(edge);
      const double length = GCPnts_AbscissaPoint::Length(curve);
      if (length > 1e-9) edges.push_back(length);
      if (radius < 0 && curve.GetType() == GeomAbs_Circle) {
        radius = curve.Circle().Radius();
      }
      if (edges.size() > 200) break;
    }
    std::vector<double> faces;
    for (TopExp_Explorer exp(g_shape, TopAbs_FACE); exp.More(); exp.Next()) {
      const TopoDS_Face face = TopoDS::Face(exp.Current());
      GProp_GProps face_props;
      BRepGProp::SurfaceProperties(face, face_props);
      if (face_props.Mass() > 1e-12) faces.push_back(face_props.Mass());
      if (faces.size() > 200) break;
    }
    const auto edge_list = unique_sorted(edges);
    const auto face_list = unique_sorted(faces);
    std::ostringstream out;
    out << "measure=ok volume_m3=" << num(volume.Mass()) << " area_m2=" << num(area.Mass())
        << " edges_m=" << join(edge_list) << " faces_m2=" << join(face_list) << " radius_m=";
    if (radius > 0) out << num(radius);
    out << "\n";
    return out.str();
  } catch (...) {
    return "measure=fail reason=read\n";
  }
}

std::string measure_box() {
  g_shape = BRepPrimAPI_MakeBox(1.0, 2.0, 3.0).Shape();
  g_held = true;
  return measure();
}

std::string distance_to(const char* path, int max_bytes, int max_ms) {
  if (!g_held || g_shape.IsNull()) return "distance=fail reason=empty\n";
  TopoDS_Shape other;
  std::string text;
  if (!read_shape(path, max_bytes, max_ms, other, text)) {
    return "distance=fail reason=read\n";
  }
  try {
    BRepExtrema_DistShapeShape dist(g_shape, other);
    dist.Perform();
    if (!dist.IsDone() || dist.NbSolution() < 1) return "distance=fail reason=read\n";
    return "distance_m=" + num(dist.Value()) + "\n";
  } catch (...) {
    return "distance=fail reason=read\n";
  }
}

}  // namespace fbv_exact
