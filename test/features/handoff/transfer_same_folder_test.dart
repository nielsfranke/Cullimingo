// A move whose destination is the source folder spelled differently must
// never delete the only copy.
import 'dart:io';

import 'package:cullimingo/features/handoff/data/transfer_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('cm_same_folder'));
  tearDown(() => tmp.deleteSync(recursive: true));

  Future<void> moveInto(String source, String destRoot) async {
    final plan = await buildTransferPlan([source]);
    await runTransfer(
      plan: plan,
      destinationRoot: destRoot,
      mode: TransferMode.move,
    ).drain<void>();
  }

  File photoIn(String folder) {
    final dir = Directory(p.join(tmp.path, folder))..createSync();
    final f = File(p.join(dir.path, 'IMG_1.CR2'))
      ..writeAsBytesSync(List.filled(4096, 7))
      ..setLastModifiedSync(DateTime.now().subtract(const Duration(hours: 1)));
    File(p.join(dir.path, 'IMG_1.xmp')).writeAsStringSync('<x/>');
    return f;
  }

  test('other letter case (case-insensitive volumes)', () async {
    final f = photoIn('Shoot');
    final other = p.join(tmp.path, 'SHOOT');
    if (!Directory(other).existsSync()) return; // case-sensitive volume
    await moveInto(f.path, other);
    expect(f.existsSync(), isTrue);
  });

  test('composed vs decomposed umlaut (macOS)', () async {
    final f = photoIn('Mu\u0308ller');
    final composed = p.join(tmp.path, 'M\u00fcller');
    if (!Directory(composed).existsSync()) return; // not normalising FS
    await moveInto(f.path, composed);
    expect(f.existsSync(), isTrue);
  });

  test(
    'a symlink to the same folder',
    () async {
      final f = photoIn('Shoot');
      final link = Link(p.join(tmp.path, 'alias'))
        ..createSync(p.join(tmp.path, 'Shoot'));
      await moveInto(f.path, link.path);
      expect(f.existsSync(), isTrue);
      expect(File(p.join(tmp.path, 'Shoot', 'IMG_1.xmp')).existsSync(), isTrue);
    },
    skip: Platform.isWindows ? 'symlinks need admin rights' : false,
  );
}
