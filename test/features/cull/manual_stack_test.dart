import 'dart:typed_data';

import 'package:cullimingo/core/cache/preview_cache.dart';
import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/raw/preview_extractor.dart';
import 'package:cullimingo/features/cull/presentation/cull_page.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/filter/domain/photo_filter.dart';
import 'package:cullimingo/features/filter/presentation/filter_providers.dart';
import 'package:cullimingo/features/metadata/data/metadata_repository.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _NullExtractor implements PreviewExtractor {
  @override
  Future<Uint8List?> thumbnail(
    String path, {
    int longEdge = 512,
    CancelToken? cancel,
    JobPriority priority = JobPriority.visible,
  }) async => null;
}

class _NoopMetadata extends MetadataRepository {
  _NoopMetadata(super.db);

  @override
  Future<void> writeSidecarForPhoto(int photoId) async {}

  @override
  Future<void> writeSidecarsForPhotos(List<int> photoIds) async {}

  @override
  Future<void> applySidecarsForImport(int importId) async {}
}

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late int importId;

  Future<List<int>> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1600, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        previewCacheProvider.overrideWithValue(
          PreviewCache(extractor: _NullExtractor()),
        ),
        metadataRepositoryProvider.overrideWithValue(_NoopMetadata(db)),
      ],
    );
    addTearDown(container.dispose);

    importId = await db.createImport(sourcePath: '/shoot');
    await db.insertPhotos([
      for (var i = 1; i <= 3; i++)
        PhotosCompanion.insert(
          importId: Value(importId),
          path: '/shoot/IMG_000$i.jpg',
          mtime: DateTime(2026, 6, 1, 10, i),
          // Deliberately no exposure data → detection would never group these.
          capturedAt: Value(DateTime(2026, 6, 1, 10, i)),
        ),
    ]);
    container
        .read(workspaceProvider.notifier)
        .openImport(importId: importId, sourcePath: '/shoot', label: 'shoot');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: CullPage()),
      ),
    );
    await tester.pump();
    await tester.pump();

    final photos = await tester.runAsync(
      () => db.watchPhotosForImport(importId).first,
    );
    return photos!.map((p) => p.id).toList();
  }

  testWidgets('stacking unrelated photos forms one manual bracket', (
    tester,
  ) async {
    final ids = await pumpPage(tester);
    expect(container.read(bracketGroupsProvider).bracketCount, 0);

    container.read(cullControllerProvider.notifier).setSelection(ids.toSet());
    await container.read(cullControllerProvider.notifier).stackSelection();
    await tester.pump();

    final groups = container.read(bracketGroupsProvider);
    expect(groups.bracketCount, 1);
    expect(groups.memberIds, ids.toSet());

    // The override persisted to the DB with a shared non-empty id.
    final rows = await tester.runAsync(
      () => db.watchPhotosForImport(importId).first,
    );
    final stackIds = rows!.map((r) => r.stackId).toSet();
    expect(stackIds, hasLength(1));
    expect(stackIds.single, isNotNull);
    expect(stackIds.single, isNotEmpty);

    // Undo restores the previous (null) override and dissolves the stack.
    await container.read(cullControllerProvider.notifier).undo();
    await tester.pump();
    expect(container.read(bracketGroupsProvider).bracketCount, 0);
    final reverted = await tester.runAsync(
      () => db.watchPhotosForImport(importId).first,
    );
    expect(reverted!.every((r) => r.stackId == null), isTrue);
  });

  testWidgets(
    'applyMarksToBracket copies the focused frame onto its siblings',
    (
      tester,
    ) async {
      final ids = await pumpPage(tester);
      final notifier = container.read(cullControllerProvider.notifier);

      // Form one manual bracket from the three unrelated frames.
      container.read(cullControllerProvider.notifier).setSelection(ids.toSet());
      await notifier.stackSelection();
      await tester.pump();
      expect(container.read(bracketGroupsProvider).bracketCount, 1);

      // Mark only the first frame (propagate-to-stack is off by default, so a
      // batch mark on the lone selection stays on that frame).
      notifier.selectOnly(ids.first);
      await notifier.applyRating(4);
      await notifier.applyFlag(PickFlag.pick);
      await notifier.applyColor(ColorLabel.green);
      await tester.pump();

      // Now push those marks to the rest of the bracket.
      final n = await notifier.applyMarksToBracket();
      await tester.pump();
      expect(n, 2); // two siblings updated

      final rows = await tester.runAsync(
        () => db.watchPhotosForImport(importId).first,
      );
      for (final row in rows!) {
        expect(row.rating, 4);
        expect(row.flag, PickFlag.pick);
        expect(row.colorLabel, ColorLabel.green);
      }
    },
  );

  testWidgets('applyMarksToBracket is a no-op for a lone frame', (
    tester,
  ) async {
    final ids = await pumpPage(tester);
    // No stacking + no exposure data → these frames are not a bracket.
    container.read(cullControllerProvider.notifier).selectOnly(ids.first);
    final n = await container
        .read(cullControllerProvider.notifier)
        .applyMarksToBracket();
    expect(n, 0);
  });

  testWidgets('unstacking removes the override (empty-string sentinel)', (
    tester,
  ) async {
    final ids = await pumpPage(tester);
    container.read(cullControllerProvider.notifier).setSelection(ids.toSet());
    await container.read(cullControllerProvider.notifier).stackSelection();
    await tester.pump();
    expect(container.read(bracketGroupsProvider).bracketCount, 1);

    // Now unstack all three.
    container.read(cullControllerProvider.notifier).setSelection(ids.toSet());
    await container.read(cullControllerProvider.notifier).unstackSelection();
    await tester.pump();

    expect(container.read(bracketGroupsProvider).bracketCount, 0);
    final rows = await tester.runAsync(
      () => db.watchPhotosForImport(importId).first,
    );
    expect(rows!.every((r) => r.stackId == ''), isTrue);
  });

  group('with a filter', () {
    Future<List<String?>> stacks(WidgetTester tester) async => [
      for (final row in (await tester.runAsync(
        () => db.watchPhotosForImport(importId).first,
      ))!)
        row.stackId,
    ];

    testWidgets('selected photos it hides are left alone', (tester) async {
      final ids = await pumpPage(tester);
      final notifier = container.read(cullControllerProvider.notifier);
      final filter = container.read(photoFilterControllerProvider.notifier);
      await tester.runAsync(() => db.setRatingAll(ids.take(2).toList(), 3));
      await tester.pumpAndSettle();

      filter.setQuery('0001');
      notifier.setSelection(ids.toSet());
      await tester.pumpAndSettle();
      expect(await notifier.stackSelection(), 0); // one shown photo only
      expect(await stacks(tester), [null, null, null]);

      filter
        ..setQuery('')
        ..toggleMinRating(3);
      notifier.setSelection(ids.toSet());
      await tester.pumpAndSettle();
      expect(await notifier.stackSelection(), 2);
      await tester.pumpAndSettle();
      final stacked = await stacks(tester);
      expect(stacked.first, isNotEmpty);
      expect(stacked, [stacked.first, stacked.first, null]);

      filter.setQuery('0002');
      notifier.setSelection({ids[1], ids[0], ids[2]});
      await tester.pumpAndSettle();
      expect(await notifier.unstackSelection(), 1);
      expect(await stacks(tester), [stacked.first, '', null]);
    });

    testWidgets('the frames of a collapsed stack still come along', (
      tester,
    ) async {
      final ids = await pumpPage(tester);
      final notifier = container.read(cullControllerProvider.notifier)
        ..setSelection({ids[0], ids[1]});
      await notifier.stackSelection();
      container.read(photoFilterControllerProvider.notifier)
        ..toggleCollapseBrackets()
        ..setQuery('IMG_000');
      await tester.pumpAndSettle();
      expect(container.read(filteredPhotosProvider), hasLength(2));

      final cell = container.read(filteredPhotosProvider).first.id;
      notifier.setSelection({cell, ids[0], ids[1]});
      await tester.pumpAndSettle();
      expect(await notifier.unstackSelection(), 2);
      expect(await stacks(tester), ['', '', null]);
    });

    testWidgets('the hidden JPEG of a selected pair comes along', (
      tester,
    ) async {
      final ids = await pumpPage(tester);
      await tester.runAsync(
        () => db.insertPhotos([
          PhotosCompanion.insert(
            importId: Value(importId),
            path: '/shoot/IMG_0003.nef',
            mtime: DateTime(2026, 6, 1, 10, 3),
            capturedAt: Value(DateTime(2026, 6, 1, 10, 3)),
            isRaw: const Value(true),
          ),
        ]),
      );
      container
          .read(photoFilterControllerProvider.notifier)
          .toggleHideJpegPairs();
      await tester.pumpAndSettle();
      final shown = container.read(filteredPhotosProvider);
      expect(shown.map((p) => p.id), isNot(contains(ids[2])));

      final notifier = container.read(cullControllerProvider.notifier)
        ..setSelection({for (final p in shown) p.id, ids[2]});
      await tester.pumpAndSettle();
      expect(await notifier.stackSelection(), 4);
      expect((await stacks(tester)).toSet(), hasLength(1));

      // "JPEG only" hides the RAW itself, so it stays as it is.
      container
          .read(photoFilterControllerProvider.notifier)
          .setFileType(FileTypeFilter.jpeg);
      notifier.setSelection({...ids, for (final p in shown) p.id});
      await tester.pumpAndSettle();
      expect(await notifier.unstackSelection(), 3);
      expect((await stacks(tester)).where((s) => s != ''), hasLength(1));
    });
  });
}
