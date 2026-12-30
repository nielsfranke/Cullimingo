import 'package:cullimingo/core/files/host_command.dart';
import 'package:cullimingo/core/files/open_external.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const paths = ['/a b/1.nef', r'C:\100%f\%F.nef'];

  test('without a placeholder the photos go last', () {
    expect(editorArguments([], paths), paths);
    expect(
      editorArguments(['--library', ':memory:'], paths),
      ['--library', ':memory:', ...paths],
    );
  });

  test('%f and %F are replaced by every photo, wherever they stand', () {
    for (final placeholder in ['%f', '%F']) {
      expect(editorArguments([placeholder, '-x'], paths), [...paths, '-x']);
      expect(
        editorArguments(['-a', placeholder, '-b'], paths),
        ['-a', ...paths, '-b'],
      );
      expect(editorArguments(['-x', placeholder], paths), ['-x', ...paths]);
    }
  });

  test('other percent signs stay literal', () {
    const args = ['--file=%f', '%u', '%U', '%%', '%USERPROFILE%', '%'];
    expect(editorArguments(args, paths), [...args, ...paths]);
  });

  test('under Flatpak the host gets the same order', () {
    final (exe, args) = hostCommand(
      'darktable',
      editorArguments(['%f', '-x'], ['/a.nef']),
      sandboxed: true,
    );
    expect(
      [exe, ...args],
      [
        'flatpak-spawn',
        '--host',
        'darktable',
        '/a.nef',
        '-x',
      ],
    );
  });
}
