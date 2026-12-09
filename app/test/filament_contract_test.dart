import 'dart:io';

import 'package:field_bim_viewer/src/filament_channel.dart';
import 'package:field_bim_viewer/src/walk_stick.dart';
import 'package:field_bim_viewer/src/glb_ids.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('sample glbs store extras.elementId in the JSON chunk', () {
    final root = Directory(
      p.normalize(
        p.join(
          Directory.current.path,
          '..',
          'testdata',
          'sample_model',
          'mesh',
        ),
      ),
    );
    expect(glbElementIds(_bytes(File(p.join(root.path, 'lod0.glb')))), [
      1,
      2,
      3,
    ]);
    expect(
      glbElementIds(_bytes(File(p.join(root.path, 'elements', '1.glb')))),
      [1],
    );
    expect(
      glbElementIds(_bytes(File(p.join(root.path, 'elements', '2.glb')))),
      [2],
    );
    final binOnly = Uint8List(40);
    expect(glbElementIds(binOnly), isEmpty);
  });

  test('filament commands encode selection and visibility', () async {
    const channel = MethodChannel('fbv/filament/test');
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          if (call.method == 'sync') {
            return {
              'code': 'ready',
              'lod0': true,
              'elementFiles': 3,
              'drawn': 3,
            };
          }
          return null;
        });
    final commands = FilamentCommands(channel);
    final status = await commands.sync();
    expect(status?['elementFiles'], 3);
    await commands.setViewState(
      selectedId: 2,
      hidden: const [1],
      isolated: const [2],
      xray: true,
    );
    await commands.setSection(
      const SectionView(
        enabled: true,
        near: 0.4,
        axis: 'view',
        flip: true,
        offset: -0.25,
        box: true,
        inset: 0.3,
      ),
    );
    await commands.fit(selected: true);
    await commands.setCamera('top');
    await commands.release();
    expect(calls.map((call) => call.method).toList(), [
      'sync',
      'setViewState',
      'setSection',
      'fit',
      'setCamera',
      'release',
    ]);
    final view = calls[1].arguments as Map<dynamic, dynamic>;
    expect(view['selected'], 2);
    expect(view['hidden'], [1]);
    expect(view['isolated'], [2]);
    expect(view['xray'], isTrue);
    expect(view['frame'], isFalse);
    final section = calls[2].arguments as Map<dynamic, dynamic>;
    expect(section['enabled'], isTrue);
    expect(section['near'], 0.4);
    expect(section['axis'], 'view');
    expect(section['flip'], isTrue);
    expect(section['offset'], -0.25);
    expect(section['box'], isTrue);
    expect(section['inset'], 0.3);
    expect((calls[3].arguments as Map)['selected'], isTrue);
    expect((calls[4].arguments as Map)['preset'], 'top');
  });

  test('packaged section materials discard in the depth pass', () {
    for (final name in ['section.filamat', 'section_ghost.filamat']) {
      final bytes = File(
        'android/app/src/main/assets/materials/$name',
      ).readAsBytesSync();
      expect(_customDepthFlag(bytes), 1, reason: name);
    }
  });

  test('a scene reload sends the current section after load', () async {
    const channel = MethodChannel('fbv/filament/reload');
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return null;
        });
    final commands = FilamentCommands(channel);
    const section = SectionView(enabled: true, axis: 'z', offset: 0.5);
    await commands.loadWithSection(
      '/tmp/pkg',
      section,
      elements: const [4, 9],
    );
    expect(calls.map((call) => call.method).toList(), ['load', 'setSection']);
    expect((calls[0].arguments as Map)['root'], '/tmp/pkg');
    expect((calls[0].arguments as Map)['elements'], [4, 9]);
    expect((calls[1].arguments as Map)['enabled'], isTrue);
    expect((calls[1].arguments as Map)['axis'], 'z');
    expect((calls[1].arguments as Map)['offset'], 0.5);
  });

  test('walk stick axes are four finite channels', () async {
    const channel = MethodChannel('fbv/filament/sticks');
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return null;
        });
    final commands = FilamentCommands(channel);
    await commands.setWalkAxes(
      const WalkAxes(strafe: 0.25, forward: -0.5, yaw: 1, pitch: -0.2),
    );
    expect(calls.single.method, 'setWalkAxes');
    final args = calls.single.arguments as Map<dynamic, dynamic>;
    expect(args['strafe'], 0.25);
    expect(args['forward'], -0.5);
    expect(args['yaw'], 1);
    expect(args['pitch'], -0.2);
  });
}

/// MAT_CSDP in the filamat package. 0 makes Filament pick with the default
/// depth shader, which does not discard, so a tap hits clipped triangles.
int _customDepthFlag(List<int> bytes) {
  var offset = 0;
  while (offset + 12 <= bytes.length) {
    final name = String.fromCharCodes(bytes.sublist(offset, offset + 8));
    final size =
        bytes[offset + 8] |
        (bytes[offset + 9] << 8) |
        (bytes[offset + 10] << 16) |
        (bytes[offset + 11] << 24);
    if (name == 'PDSC_TAM') return bytes[offset + 12];
    offset += 12 + size;
  }
  fail('MAT_CSDP chunk was not found');
}

Uint8List _bytes(File file) => Uint8List.fromList(file.readAsBytesSync());
