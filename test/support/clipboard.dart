import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Intercepts clipboard writes and returns a reader for the last copied text.
String? Function() captureClipboard(WidgetTester tester) {
  final messenger = tester.binding.defaultBinaryMessenger;
  String? copied;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') {
      copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return () => copied;
}
