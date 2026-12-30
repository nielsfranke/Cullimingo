import 'dart:io';

import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:cullimingo/features/handoff/domain/external_editor.dart';
import 'package:flutter_test/flutter_test.dart';
// Test-only transitive deps (via path_provider) for mocking the platform.
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
// Test-only transitive dep (via path_provider) for the mock mixin.
// ignore: depend_on_referenced_packages
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _FakePathProvider(this.dir);
  final String dir;
  @override
  Future<String?> getApplicationSupportPath() async => dir;
}

void main() {
  group('ExternalEditor.fromJson', () {
    test('parses a well-formed map', () {
      final e = ExternalEditor.fromJson({
        'label': 'Capture One',
        'path': '/Applications/Capture One.app',
      });
      expect(e, isNotNull);
      expect(e!.label, 'Capture One');
      expect(e.path, '/Applications/Capture One.app');
    });

    test('rejects missing, empty or wrong-typed fields', () {
      expect(ExternalEditor.fromJson({'label': 'x'}), isNull);
      expect(ExternalEditor.fromJson({'path': '/x'}), isNull);
      expect(ExternalEditor.fromJson({'label': '', 'path': '/x'}), isNull);
      expect(ExternalEditor.fromJson({'label': 'x', 'path': ''}), isNull);
      expect(ExternalEditor.fromJson({'label': 1, 'path': '/x'}), isNull);
    });

    test('round-trips through toJson', () {
      const e = ExternalEditor(label: 'GIMP', path: '/usr/bin/gimp');
      expect(ExternalEditor.fromJson(e.toJson()), e);
    });
  });

  group('editor arguments (#45)', () {
    const dt = ExternalEditor(
      label: 'darktable',
      path: 'darktable',
      args: ['--library', ':memory:'],
    );

    test('round-trip, and compare by content', () {
      final copy = ExternalEditor.fromJson(dt.toJson());
      expect(copy, dt);
      expect(copy.hashCode, dt.hashCode);
      expect(
        dt,
        isNot(const ExternalEditor(label: 'darktable', path: 'darktable')),
      );
    });

    test('entries saved before 1.30 have none and stay unchanged', () {
      const old = {'label': 'GIMP', 'path': '/usr/bin/gimp'};
      final editor = ExternalEditor.fromJson(old)!;
      expect(editor.args, isEmpty);
      expect(editor.toJson(), old);
    });

    test('malformed arguments drop the entry', () {
      for (final args in [
        'x',
        [1],
      ]) {
        expect(
          ExternalEditor.fromJson({'label': 'x', 'path': 'x', 'args': args}),
          isNull,
        );
      }
    });
  });

  group('parseEditorCommand', () {
    List<String>? posix(String s) => parseEditorCommand(s, windows: false);
    List<String>? windows(String s) => parseEditorCommand(s, windows: true);

    test('splits the darktable command on both platforms', () {
      const words = ['darktable', '--library', ':memory:'];
      expect(posix('  darktable  --library :memory: '), words);
      expect(windows('darktable --library :memory:'), words);
    });

    test('POSIX quotes and escapes', () {
      expect(posix(r"'/opt/My App/x' a\ b"), ['/opt/My App/x', 'a b']);
      expect(posix(r'"say \"hi\"" "a\b" ""'), ['say "hi"', r'a\b', '']);
      expect(posix(r"'a\b'"), [r'a\b']);
      expect(posix('--name="My Lib"'), ['--name=My Lib']);
    });

    test('Windows keeps backslashes and apostrophes', () {
      expect(
        windows(r'"C:\Program Files\dt\bin\dt.exe" --dir "D:\My Photos\"'),
        [r'C:\Program Files\dt\bin\dt.exe', '--dir', r'D:\My Photos\'],
      );
      expect(windows(r"C:\Users\O'Brien\x.exe"), [r"C:\Users\O'Brien\x.exe"]);
    });

    test('open quotes are refused, blank text is empty', () {
      expect(posix('"abc'), isNull);
      expect(posix("it's"), isNull);
      expect(posix(r'abc\'), [r'abc\']);
      expect(windows('"abc'), isNull);
      expect(posix('  '), isEmpty);
    });

    test('formatEditorCommand is the inverse', () {
      const cases = [
        (false, ['/opt/My App/x', '', "it's", r'a\b', '"q"', ':memory:']),
        (true, [r'C:\Program Files\x.exe', '', r'D:\a b\', "it's"]),
        (true, ['x.exe', 'say "Hi"', '"', 'a"b']),
      ];
      for (final (win, words) in cases) {
        final editor = ExternalEditor(
          label: 'x',
          path: words.first,
          args: words.sublist(1),
        );
        expect(
          parseEditorCommand(
            formatEditorCommand(editor, windows: win),
            windows: win,
          ),
          words,
        );
      }
    });

    test('isBatchFile sees through case and trailing dots', () {
      expect(isBatchFile('edit.BAT'), isTrue);
      expect(isBatchFile('edit.cmd. '), isTrue);
      expect(isBatchFile('batman.exe'), isFalse);
    });
  });

  group('AppSettings send-to editors', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('cm_editors');
      PathProviderPlatform.instance = _FakePathProvider(tempDir.path);
    });
    tearDown(() => tempDir.deleteSync(recursive: true));

    test('persists and reloads the editor list, skipping bad rows', () async {
      const editors = [
        ExternalEditor(label: 'GIMP', path: '/usr/bin/gimp'),
        ExternalEditor(label: 'Darktable', path: '/usr/bin/darktable'),
      ];
      await (await AppSettings.load()).setSendToEditors([
        for (final e in editors) e.toJson(),
        {'label': 'broken'}, // missing path → dropped on parse
      ]);

      final raw = (await AppSettings.load()).sendToEditors;
      final parsed = [for (final r in raw) ExternalEditor.fromJson(r)];

      expect(parsed.whereType<ExternalEditor>().toList(), editors);
      expect(parsed.contains(null), isTrue); // the broken row survives as null
    });

    test('defaults to an empty list when never set', () async {
      expect((await AppSettings.load()).sendToEditors, isEmpty);
    });
  });
}
