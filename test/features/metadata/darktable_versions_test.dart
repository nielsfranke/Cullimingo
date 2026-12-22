import 'dart:io';

import 'package:cullimingo/features/cull/presentation/widgets/delete_rejects_dialog.dart';
import 'package:cullimingo/features/library/data/folder_scanner.dart';
import 'package:cullimingo/features/metadata/data/darktable_versions.dart';
import 'package:cullimingo/features/metadata/data/xmp_codec.dart';
import 'package:cullimingo/features/metadata/domain/xmp_data.dart';
import 'package:cullimingo/features/metadata/presentation/darktable_badge.dart';
import 'package:cullimingo/features/metadata/presentation/darktable_index.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

import '../../support/clipboard.dart';

String _packet({
  String history = 'dt:history_current_hash="abcd"',
  String owner = 'frame.ARW',
  int stars = 2,
}) =>
    '''
<rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">
 <rdf:Description xmlns:dt="http://darktable.sf.net/"
 xmlns:xmp="http://ns.adobe.com/xap/1.0/"
 xmlns:mm="http://ns.adobe.com/xap/1.0/mm/"
 xmlns:dc="http://purl.org/dc/elements/1.1/"
 mm:DerivedFrom="$owner" xmp:Rating="$stars" $history>
 <dt:history_end>11</dt:history_end>
 <dt:history><rdf:Seq><rdf:li dt:operation="exposure"/></rdf:Seq></dt:history>
 <dc:subject><rdf:Bag><rdf:li>holiday</rdf:li></rdf:Bag></dc:subject>
 <dt:colorlabels><rdf:Seq><rdf:li>1</rdf:li><rdf:li>3</rdf:li></rdf:Seq></dt:colorlabels>
 </rdf:Description>
</rdf:RDF>''';

void main() {
  late Directory dir;
  late String photo;
  late File base;
  late File copy;
  late ProviderContainer container;
  late DarktableIndex index;

  DarktableInfo? info() => container.read(darktableIndexProvider)[photo];
  Future<void> scan() async => index.scan((await scanFolder(dir.path)).files);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('cm_dt');
    photo = p.join(dir.path, 'frame.ARW');
    File(photo).writeAsStringSync('raw');
    base = File('$photo.xmp')..writeAsStringSync(_packet());
    copy = File(p.join(dir.path, 'frame_03.ARW.xmp'))
      ..writeAsStringSync(_packet(stars: 3));
    container = ProviderContainer();
    index = container.read(darktableIndexProvider.notifier);
  });

  tearDown(() {
    container.dispose();
    dir.deleteSync(recursive: true);
  });

  test(
    'history status distinguishes automatic steps, edits and legacy XMP',
    () {
      for (final type in ['basic', 'auto']) {
        final xml = _packet(
          history:
              'dt:history_current_hash="abc" dt:history_${type}_hash="abc"',
        );
        expect(darktableEdit(XmlDocument.parse(xml)), DarktableEdit.none);
      }
      expect(darktableEdit(XmlDocument.parse(_packet())), DarktableEdit.edited);
      expect(
        darktableEdit(XmlDocument.parse(_packet(history: ''))),
        DarktableEdit.unknown,
      );
      expect(
        darktableEdit(
          XmlDocument.parse(
            encodeXmp(const XmpData(rating: 3), darktable: true),
          ),
        ),
        DarktableEdit.none,
      );
    },
  );

  test(
    'refresh reflects removed XMP, gaps and newly added real siblings',
    () async {
      File(p.join(dir.path, 'frame_100.ARW.xmp')).writeAsStringSync(_packet());
      await scan();
      expect(info()!.edit, DarktableEdit.edited);
      expect(info()!.variants.map((v) => v.number), [3, 100]);
      base.deleteSync();
      copy.deleteSync();
      await scan();
      expect(info()!.edit, DarktableEdit.none);
      expect(info()!.variants.single.number, 100);
      File(p.join(dir.path, 'frame_100.ARW')).writeAsStringSync('raw');
      await scan();
      expect(info(), isNull);
    },
  );

  test(
    'marks save independently and preserve metadata and extra labels',
    () async {
      final original = base.readAsStringSync();
      await scan();
      Future<void> save(XmpData marks) => index.save(
        photo,
        info()!.variants.single,
        marks,
      );
      final v = info()!.variants.single;
      expect(v.rating, 3);
      expect(v.color, ColorLabel.yellow);
      await save(
        const XmpData(
          rating: 4,
          flag: PickFlag.pick,
          color: ColorLabel.yellow,
        ),
      );
      final packet = copy.readAsStringSync();
      expect(packet, contains('dt:operation="exposure"'));
      expect(packet, contains('dt:history_current_hash="abcd"'));
      expect(packet, contains('mm:DerivedFrom="frame.ARW"'));
      expect(packet, contains('<rdf:li>3</rdf:li>'));
      expect(decodeXmp(packet).keywords, ['holiday']);
      expect(info()!.variants.single.flag, PickFlag.pick);
      expect(info()!.variants.single.rating, 4);
      await save(const XmpData(flag: PickFlag.reject, color: ColorLabel.green));
      expect(copy.readAsStringSync(), contains('xmp:Rating="-1"'));
      await scan();
      expect(info()!.variants.single.flag, PickFlag.reject);
      expect(info()!.variants.single.color, ColorLabel.green);
      await save(const XmpData(rating: 5));
      expect(info()!.variants.single.rating, 5);
      expect(info()!.variants.single.color, ColorLabel.none);
      expect(info()!.variants.single.flag, PickFlag.none);
      expect(base.readAsStringSync(), original);
      expect(File(photo).readAsStringSync(), 'raw');
    },
  );

  test('a leftover temp file neither blocks a save nor gets reused', () async {
    final old = File('${copy.path}.culltmp')..writeAsStringSync('leftover');
    await scan();
    await index.save(photo, info()!.variants.single, const XmpData(rating: 4));
    expect(decodeXmp(copy.readAsStringSync()).rating, 4);
    expect(old.readAsStringSync(), 'leftover');
    expect(dir.listSync(), hasLength(4));
  });

  test('never overwrites a damaged, foreign, changed or missing XMP', () async {
    await scan();
    final v = info()!.variants.single;
    Future<void> save() => index.save(photo, v, const XmpData(rating: 1));
    for (final packet in [
      '<bad',
      _packet(owner: 'someone.else.ARW'),
      _packet(stars: 5),
    ]) {
      copy.writeAsStringSync(packet);
      await expectLater(save(), throwsA(anything));
      expect(copy.readAsStringSync(), packet);
    }
    copy.writeAsStringSync('<bad');
    await scan();
    expect(info()!.variants.single.writable, isFalse);
    copy.deleteSync();
    await expectLater(save(), throwsA(isA<FileSystemException>()));
    expect(copy.existsSync(), isFalse);
    copy.writeAsStringSync(_packet(stars: 3));
    File(p.withoutExtension(copy.path)).writeAsStringSync('a real image');
    await expectLater(save(), throwsA(isA<FileSystemException>()));
    expect(copy.readAsStringSync(), _packet(stars: 3));
  });

  test('XMP sync finds changes and keeps renamed variants editable', () async {
    base.writeAsStringSync(
      _packet(
        history: 'dt:history_current_hash="abc" dt:history_auto_hash="abc"',
      ),
    );
    await scan();
    expect(info()!.edit, DarktableEdit.none);
    final path = p.join(dir.path, 'new.ARW');
    File(photo).renameSync(path);
    base.renameSync('$path.xmp');
    final renamed = copy.renameSync(p.join(dir.path, 'new_03.ARW.xmp'));
    await index.renamed({photo: path});
    expect(info(), isNull);
    photo = path;
    expect(info()!.variants.single.writable, isTrue);
    expect(info()!.variants.single.path, renamed.path);
    renamed.deleteSync();
    await index.resync([path]);
    expect(info(), isNull);
  });

  testWidgets('trash confirmation identifies shared originals', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              await showDeleteRejectsDialog(context, count: 1, duplicates: 2);
            },
            child: const Text('Review'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 duplicates'), findsOneWidget);
    expect(find.textContaining('stay in the folder'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('badge opens controls for numbered versions only', (
    tester,
  ) async {
    await tester.runAsync(scan);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: Center(child: DarktableBadge(path: photo)),
          ),
        ),
      ),
    );
    await tester.tap(find.text('dt ✓ +1'));
    await tester.pumpAndSettle();
    expect(find.text(photo), findsOneWidget);
    final copied = captureClipboard(tester);
    await tester.tap(find.byTooltip('Copy file path'));
    await tester.pump();
    expect(copied(), photo);
    expect(find.byTooltip(copy.path), findsOneWidget);
    expect(find.text('Duplicate 3 · Edited in darktable'), findsOneWidget);
    expect(find.byTooltip('Rate 5'), findsOneWidget);
    expect(find.byTooltip('Pick'), findsOneWidget);
    expect(find.byTooltip('Reject'), findsOneWidget);
    expect(find.byTooltip('green'), findsOneWidget);
    expect(find.text('Delete'), findsNothing);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
  });
}
