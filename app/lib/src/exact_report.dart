/// Numbers from one held BinTools shape. Lengths are metres.
class ExactReport {
  const ExactReport({
    this.volumeM3,
    this.areaM2,
    this.edgesM = const [],
    this.facesM2 = const [],
    this.radiusM,
    this.distanceM,
    this.failed = false,
  });

  final double? volumeM3;
  final double? areaM2;
  final List<double> edgesM;
  final List<double> facesM2;
  final double? radiusM;
  final double? distanceM;
  final bool failed;

  static ExactReport parse(String text) {
    double? one(String name) {
      final match = RegExp('$name=([0-9eE.+-]+)').firstMatch(text);
      if (match == null) return null;
      return double.tryParse(match.group(1)!);
    }

    List<double> many(String name) {
      final match = RegExp('$name=([^\\s]*)').firstMatch(text);
      final raw = match?.group(1) ?? '';
      if (raw.isEmpty) return const [];
      return [
        for (final part in raw.split(','))
          if (double.tryParse(part) != null) double.parse(part),
      ];
    }

    return ExactReport(
      volumeM3: one('volume_m3'),
      areaM2: one('area_m2'),
      edgesM: many('edges_m'),
      facesM2: many('faces_m2'),
      radiusM: one('radius_m'),
      distanceM: one('distance_m'),
      failed: text.contains('measure=fail') || text.contains('distance=fail'),
    );
  }
}

String formatMillimetres(double metres) {
  final mm = metres * 1000;
  if ((mm - mm.round()).abs() < 0.05) return '${mm.round()} мм';
  return '${mm.toStringAsFixed(1)} мм';
}

String formatSquareMillimetres(double squareMetres) {
  final mm2 = squareMetres * 1e6;
  if ((mm2 - mm2.round()).abs() < 0.5) return '${mm2.round()} мм²';
  return '${mm2.toStringAsFixed(1)} мм²';
}
