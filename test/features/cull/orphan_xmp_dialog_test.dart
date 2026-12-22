import 'dart:async';

import 'package:cullimingo/core/files/open_external.dart';
import 'package:cullimingo/features/cull/presentation/widgets/orphan_xmp_dialog.dart';
import 'package:cullimingo/features/library/data/folder_scanner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../support/clipboard.dart';

void main() {
  final root = p.join(p.separator, 'shoot');
  Future<void> show(
    WidgetTester tester,
    Future<OrphanXmpScan> scan, {
    bool recursive = true,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: OrphanXmpDialog(root: root, recursive: recursive, scan: scan),
      ),
    );
    await tester.pump();
  }

  testWidgets('checking, then read-only paths with reveal and copy', (
    tester,
  ) async {
    final scan = Completer<OrphanXmpScan>();
    await show(tester, scan.future);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    final path = p.join(root, 'day 2', 'frame_01.ARW.xmp');
    scan.complete((paths: [path], unreadable: <ScanProblem>[]));
    await tester.pumpAndSettle();
    expect(find.text('Folder and subfolders'), findsOneWidget);
    expect(find.text(root), findsOneWidget);
    expect(find.textContaining('moved, renamed'), findsOneWidget);
    expect(find.text('No match for frame_01.ARW or frame.ARW'), findsOneWidget);
    expect(find.text(path), findsOneWidget);
    expect(find.byTooltip(revealInFileManagerLabel), findsOneWidget);
    final copied = captureClipboard(tester);
    final copy = find.byTooltip('Copy file path');
    await tester.ensureVisible(copy);
    await tester.tap(copy);
    await tester.pump(const Duration(seconds: 2));
    expect(copied(), path);
    expect(find.textContaining('Delete'), findsNothing);
  });

  testWidgets('only typical version numbers suggest a second name', (
    tester,
  ) async {
    await show(
      tester,
      Future.value((
        paths: [
          p.join(root, 'IMG_0001.CR2.xmp'),
          p.join(root, 'IMG_100.CR2.xmp'),
        ],
        unreadable: <ScanProblem>[],
      )),
      recursive: false,
    );
    expect(find.text('This folder only'), findsOneWidget);
    expect(find.text('No match for IMG_0001.CR2'), findsOneWidget);
    expect(find.text('No match for IMG_100.CR2 or IMG.CR2'), findsOneWidget);
  });

  testWidgets('a clean folder is distinct from an incomplete scan', (
    tester,
  ) async {
    await show(
      tester,
      Future.value((paths: <String>[], unreadable: <ScanProblem>[])),
    );
    expect(find.text('No orphaned XMP files found.'), findsOneWidget);
    await show(
      tester,
      Future.value((
        paths: ['/shoot/uncertain.ARW.xmp'],
        unreadable: [const ScanProblem('/shoot/locked', 'Permission denied')],
      )),
    );
    expect(find.textContaining('Scan incomplete'), findsOneWidget);
    expect(find.textContaining('Permission denied'), findsOneWidget);
    expect(find.textContaining('uncertain.ARW'), findsNothing);
    expect(find.textContaining('No orphaned'), findsNothing);
  });
}
