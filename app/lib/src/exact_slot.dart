import 'model.dart';

/// At most one exact shape is held. Choosing another element replaces it.
class ExactCache {
  int? elementId;

  bool holds(int? id) => id != null && elementId == id;

  void hold(int id) => elementId = id;

  void clear() => elementId = null;
}

/// BinTools row for one element. `brep.pack` and a path with `..` are refused.
ExactGeometry? exactRowFor(int elementId, List<ExactGeometry> rows) {
  for (final row in rows) {
    if (row.elementId != elementId) continue;
    if (row.bytes <= 0 || row.path.isEmpty) continue;
    if (!_safeRelative(row.path)) continue;
    return row;
  }
  return null;
}

String? exactFilePath(String root, ExactGeometry row) {
  if (row.bytes <= 0 || !_safeRelative(row.path)) return null;
  final norm = row.path.replaceAll('\\', '/');
  final slash = root.endsWith('/') ? '' : '/';
  return '$root$slash$norm';
}

bool _safeRelative(String path) {
  if (path.isEmpty || path.contains('..') || path.contains('\\')) return false;
  if (path.startsWith('/') || path.contains('//')) return false;
  final norm = path.replaceAll('\\', '/');
  if (norm == 'brep.pack' || norm.endsWith('/brep.pack')) return false;
  return true;
}

/// BinTools is in the iterator's world. The mesh is shifted by [origin].
List<double> worldToMesh(List<double> world, List<double> origin) {
  return [world[0] - origin[0], world[1] - origin[1], world[2] - origin[2]];
}
