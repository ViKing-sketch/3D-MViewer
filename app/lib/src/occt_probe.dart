import 'package:flutter/services.dart';

// Android loads libocct_probe_jni.so from nativeLibraryDir. Desktop and tests
// have no such library; the call fails and the library page shows the error.
class OcctProbeChannel {
  static const _channel = MethodChannel('fbv/occt');

  static Future<String> run() async {
    final text = await _channel.invokeMethod<String>('probe');
    return text ?? '';
  }

  /// Reads one BinTools file. The native side returns a failure line instead
  /// of throwing when the bytes cannot be used.
  static Future<String> readBrep(
    String path,
    int maxBytes,
    int maxMillis,
  ) async {
    final text = await _channel.invokeMethod<String>('readBrep', {
      'path': path,
      'maxBytes': maxBytes,
      'maxMillis': maxMillis,
    });
    return text ?? 'read=fail reason=jni\n';
  }

  /// Replaces the one held exact shape. A failure does not throw.
  static Future<String> loadExact(
    String path,
    int maxBytes,
    int maxMillis,
  ) async {
    try {
      final text = await _channel.invokeMethod<String>('loadExact', {
        'path': path,
        'maxBytes': maxBytes,
        'maxMillis': maxMillis,
      });
      return text ?? 'read=fail reason=jni\n';
    } on MissingPluginException {
      return 'read=fail reason=jni\n';
    }
  }

  static Future<String> dropExact() async {
    try {
      final text = await _channel.invokeMethod<String>('dropExact');
      return text ?? 'held=0\n';
    } on MissingPluginException {
      return 'held=0\n';
    }
  }

  static Future<String> measureBox() async {
    try {
      final text = await _channel.invokeMethod<String>('measureBox');
      return text ?? 'measure=fail reason=jni\n';
    } on MissingPluginException {
      return 'measure=fail reason=jni\n';
    }
  }

  static Future<String> measureExact() async {
    try {
      final text = await _channel.invokeMethod<String>('measureExact');
      return text ?? 'measure=fail reason=jni\n';
    } on MissingPluginException {
      return 'measure=fail reason=jni\n';
    }
  }

  static Future<String> distanceExact(
    String path,
    int maxBytes,
    int maxMillis,
  ) async {
    try {
      final text = await _channel.invokeMethod<String>('distanceExact', {
        'path': path,
        'maxBytes': maxBytes,
        'maxMillis': maxMillis,
      });
      return text ?? 'distance=fail reason=jni\n';
    } on MissingPluginException {
      return 'distance=fail reason=jni\n';
    }
  }
}
