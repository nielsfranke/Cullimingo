import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every macOS menu entry has a German and a French title', () {
    final xib = File(
      'macos/Runner/Base.lproj/MainMenu.xib',
    ).readAsStringSync();
    final swift = File('macos/Runner/AppDelegate.swift').readAsStringSync();
    final titles = {
      for (final match in RegExp('<menuItem title="([^"]*)"').allMatches(xib))
        match[1]!,
    }..remove('APP_NAME'); // macOS shows the app's name there.
    expect(titles, isNotEmpty);
    expect([
      for (final title in titles)
        if (!RegExp(
          '"${RegExp.escape(title)}": '
          r'\(\s*"[^"]+", "[^"]+"\s*\)',
        ).hasMatch(swift))
          title,
    ], isEmpty);
  });
}
