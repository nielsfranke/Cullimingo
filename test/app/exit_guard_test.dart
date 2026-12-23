import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:cullimingo/app/app.dart';
import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/metadata/data/metadata_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _TrackedDatabase extends AppDatabase {
  _TrackedDatabase() : super(NativeDatabase.memory());

  bool closed = false;

  @override
  Future<void> close() {
    closed = true;
    return super.close();
  }
}

/// Reports its writes like the real one, without touching files (file I/O can't
/// progress under fake async).
class _RecordingMetadata extends MetadataRepository {
  _RecordingMetadata(this.db, {super.onSync}) : super(db);

  final AppDatabase db;
  final List<int> written = [];

  @override
  Future<void> writeSidecarForPhoto(int photoId) =>
      writeSidecarsForPhotos([photoId]);

  @override
  Future<void> writeSidecarsForPhotos(List<int> photoIds) async {
    await db.photosByIds(photoIds);
    onSync?.call(photoIds.length);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    written.addAll(photoIds);
    onSync?.call(-photoIds.length);
  }
}

void main() {
  testWidgets('a mark made right before quitting still reaches its sidecar', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    late _RecordingMetadata metadata;
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        metadataRepositoryProvider.overrideWith(
          (ref) => metadata = _RecordingMetadata(
            db,
            onSync: ref.read(sidecarSyncProvider.notifier).add,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    final importId = await db.createImport(sourcePath: '/shoot');
    await db.insertPhotos([
      PhotosCompanion.insert(
        importId: Value(importId),
        path: '/shoot/a.jpg',
        mtime: DateTime(2026),
      ),
    ]);
    final id = (await db.photosForImport(importId)).single.id;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const CullimingoApp(),
      ),
    );
    await tester.pump();

    unawaited(container.read(cullControllerProvider.notifier).setRating(id, 3));
    AppExitResponse? response;
    unawaited(
      WidgetsBinding.instance.handleRequestAppExit().then((r) => response = r),
    );
    for (var i = 0; i < 40 && response == null; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(response, AppExitResponse.exit);
    expect(metadata.written, [id]);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('quitting closes the database first (GitHub #41)', (
    tester,
  ) async {
    final db = _TrackedDatabase();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const CullimingoApp(),
      ),
    );
    await tester.pump();
    expect(db.closed, isFalse);

    final response = await WidgetsBinding.instance.handleRequestAppExit();
    expect(response, AppExitResponse.exit);
    expect(db.closed, isTrue);
    await tester.pump(const Duration(seconds: 5));
  });
}
