import 'package:field_bim_viewer/src/exact_slot.dart';
import 'package:field_bim_viewer/src/model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only one element is held, and the next choice replaces it', () {
    final cache = ExactCache();
    expect(cache.holds(1), isFalse);
    cache.hold(4);
    expect(cache.holds(4), isTrue);
    expect(cache.holds(5), isFalse);
    cache.hold(5);
    expect(cache.holds(4), isFalse);
    expect(cache.holds(5), isTrue);
    cache.clear();
    expect(cache.holds(5), isFalse);
  });

  test('the element file is used and brep.pack is not', () {
    const rows = [
      ExactGeometry(elementId: 2, path: 'brep.pack', bytes: 40),
      ExactGeometry(
        elementId: 2,
        path: 'geometry/elements/2.brep',
        bytes: 4494,
      ),
      ExactGeometry(elementId: 3, path: '../secret.brep', bytes: 10),
      ExactGeometry(elementId: 4, path: 'geometry/elements/4.brep', bytes: 0),
    ];
    final row = exactRowFor(2, rows);
    expect(row?.path, 'geometry/elements/2.brep');
    expect(exactFilePath('/pkg', row!), '/pkg/geometry/elements/2.brep');
    expect(exactRowFor(3, rows), isNull);
    expect(exactRowFor(4, rows), isNull);
    expect(exactRowFor(9, rows), isNull);
  });

  test('world BinTools coordinates shift onto the mesh origin', () {
    expect(worldToMesh([10, 4, 1], [3, 1, 0]), [7, 3, 1]);
  });
}
