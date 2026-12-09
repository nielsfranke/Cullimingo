import 'package:cullimingo/core/cache/preview_cache.dart';
import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/raw/preview_extractor.dart';
import 'package:cullimingo/features/cull/presentation/cull_page.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/cull/presentation/widgets/empty_states.dart';
import 'package:cullimingo/features/filter/domain/photo_filter.dart';
import 'package:cullimingo/features/filter/presentation/filter_providers.dart';
import 'package:cullimingo/features/metadata/data/metadata_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Placeholder thumbnails — keeps the decode isolate out of the widget test.
class _NullExtractor implements PreviewExtractor {
  @override
  Future<Uint8List?> thumbnail(
    String path, {
    int longEdge = 512,
    CancelToken? cancel,
    JobPriority priority = JobPriority.visible,
  }) async => null;
}

/// Metadata repo that skips sidecar file I/O (can't progress under fake async).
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
  // Builds a grid over [names] (all in /shoot) and returns the container.
  Future<ProviderContainer> pumpGrid(
    WidgetTester tester,
    List<String> names,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        previewCacheProvider.overrideWithValue(
          PreviewCache(extractor: _NullExtractor()),
        ),
        metadataRepositoryProvider.overrideWithValue(_NoopMetadata(db)),
      ],
    );
    addTearDown(container.dispose);

    final importId = await db.createImport(sourcePath: '/shoot');
    await db.insertPhotos([
      for (final (i, name) in names.indexed)
        PhotosCompanion.insert(
          importId: Value(importId),
          path: '/shoot/$name',
          isRaw: Value(name.endsWith('.NEF')),
          mtime: DateTime(2026, 6, 1, 10, i),
          capturedAt: Value(DateTime(2026, 6, 1, 10)),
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
    await tester.pump(); // photos stream emits
    await tester.pump(); // grid builds its cells
    return container;
  }

  testWidgets('L on a RAW-only shoot empties the grid; L again comes back '
      '(GitHub #33)', (tester) async {
    final container = await pumpGrid(tester, [
      'DSC_0001.NEF',
      'DSC_0002.NEF',
    ]);
    FileTypeFilter type() =>
        container.read(photoFilterControllerProvider).fileType;

    await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
    await tester.pump();
    expect(type(), FileTypeFilter.jpeg);
    expect(find.byType(NoMatchesState), findsOneWidget);

    // The grid is gone, but the keys must still reach the handler.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
    await tester.pump();
    expect(type(), FileTypeFilter.all);
    expect(find.byType(NoMatchesState), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyV); // JPEG → all
    await tester.pump();
    expect(type(), FileTypeFilter.all);

    // Let the notice timers run out before the test ends.
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('JPEG only shows paired JPEGs even with "Hide JPEG" on (#33)', (
    tester,
  ) async {
    final container = await pumpGrid(tester, ['DSC_0001.NEF', 'DSC_0001.JPG']);
    container
        .read(photoFilterControllerProvider.notifier)
        .toggleHideJpegPairs();
    await tester.pump();
    expect(
      [for (final p in container.read(filteredPhotosProvider)) p.path],
      ['/shoot/DSC_0001.NEF'],
      reason: 'Hide JPEG drops the JPEG twin',
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
    await tester.pump();
    expect(
      [for (final p in container.read(filteredPhotosProvider)) p.path],
      ['/shoot/DSC_0001.JPG'],
    );

    await tester.pump(const Duration(seconds: 10));
  });
}
