import 'package:field_bim_viewer/src/exact_report.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a box report keeps volume, edges, faces and a later distance', () {
    const text = '''
measure=ok volume_m3=6.000000 area_m2=22.000000 edges_m=1.000000,2.000000,3.000000 faces_m2=2.000000,3.000000,6.000000 radius_m=
distance_m=1.500000
''';
    final report = ExactReport.parse(text);
    expect(report.failed, isFalse);
    expect(report.volumeM3, 6);
    expect(report.areaM2, 22);
    expect(report.edgesM, [1, 2, 3]);
    expect(report.facesM2, [2, 3, 6]);
    expect(report.radiusM, isNull);
    expect(report.distanceM, 1.5);
    expect(formatMillimetres(1), '1000 мм');
    expect(formatMillimetres(0.00125), '1.3 мм');
  });

  test('a failed measure does not invent a length', () {
    final report = ExactReport.parse('measure=fail reason=empty\n');
    expect(report.failed, isTrue);
    expect(report.volumeM3, isNull);
    expect(report.edgesM, isEmpty);
  });
}
