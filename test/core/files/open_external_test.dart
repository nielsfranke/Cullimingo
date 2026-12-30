// gvfs/dbus-send is the Linux file manager path; POSIX paths only.
@TestOn('mac-os || linux')
library;

import 'dart:io';

import 'package:cullimingo/core/files/host_command.dart';
import 'package:cullimingo/core/files/open_external.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('hostProgramExists finds names and paths, runs nothing', () async {
    expect(await hostProgramExists('sh', sandboxed: false), isTrue);
    expect(await hostProgramExists('/bin/sh', sandboxed: false), isTrue);
    expect(await hostProgramExists('no-such-app', sandboxed: false), isFalse);
    expect(await hostProgramExists('x; true', sandboxed: false), isFalse);
    expect(await hostProgramExists('export', sandboxed: false), isFalse);
    expect(await hostProgramExists('--env=A=b', sandboxed: false), isFalse);
    expect(await hostProgramExists('/tmp', sandboxed: false), isFalse);
  });

  test('macOS: a failing `open` throws', () async {
    await expectLater(
      openInApp('/no/such/App.app', ['/no/such.nef']),
      throwsA(isA<ProcessException>()),
    );
  }, skip: Platform.isMacOS ? null : 'macOS only');

  group('openInApp off macOS', () {
    const paths = ['/a b/1.nef', r'/x/$HOME;2.nef'];
    for (final (name, args, expected) in [
      (
        'after the arguments',
        ['--library', ':memory:'],
        ['--library', ':memory:', ...paths],
      ),
      (
        'in place of %f',
        ['--library', '%f', ':memory:'],
        ['--library', ...paths, ':memory:'],
      ),
    ]) {
      test('passes each path as one word, $name (#45)', () async {
        final dir = Directory.systemTemp.createTempSync('cm_open');
        addTearDown(() => dir.deleteSync(recursive: true));
        final out = File('${dir.path}/out');
        final script = File('${dir.path}/editor')
          ..writeAsStringSync(
            '#!/bin/sh\nprintf "%s\\n" "\$@" > "${out.path}.tmp"\n'
            'mv "${out.path}.tmp" "${out.path}"\n',
          );
        await Process.run('chmod', ['755', script.path]);

        await openInApp(script.path, paths, args: args);
        for (var i = 0; i < 200 && !out.existsSync(); i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
        expect(out.readAsLinesSync(), expected);
      });
    }

    test('a missing program throws', () async {
      await expectLater(
        openInApp('no-such-app', ['/a.nef']),
        throwsA(isA<ProcessException>()),
      );
    });
  }, skip: Platform.isMacOS ? 'uses `open` there' : null);

  test('openErrorText drops the paths and the Dart source position', () {
    const reason = 'The system cannot find the file specified.';
    String text(String message) =>
        openErrorText(ProcessException('tool', ['/a.nef'], message, 2));

    expect(
      text('$reason\r\n (at ../../dart/runtime/bin/process_win.cc:577)\r\n'),
      reason,
    );
    expect(text('No such file (at home)'), 'No such file (at home)');
    expect(text(''), contains('ProcessException'));
    expect(openErrorText(StateError('x')), 'Bad state: x');
  });

  test('a gvfs SMB path stays one URI for dbus-send (#14)', () {
    final uri = showItemsUri(
      '/run/user/1000/gvfs/smb-share:server=nas.local,share=photos/'
      'unsorted/IMG 1.HEIC',
    );

    // dbus-send splits `array:string:` elements on commas.
    expect(uri, isNot(contains(',')));
    expect(
      Uri.parse(uri).toFilePath(),
      '/run/user/1000/gvfs/smb-share:server=nas.local,share=photos/'
      'unsorted/IMG 1.HEIC',
    );
  });
}
