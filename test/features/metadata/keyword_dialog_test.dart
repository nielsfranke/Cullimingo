import 'dart:async';

import 'package:cullimingo/core/cache/preview_cache.dart';
import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/raw/preview_extractor.dart';
import 'package:cullimingo/features/cull/presentation/cull_page.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/filter/presentation/filter_providers.dart';
import 'package:cullimingo/features/metadata/data/metadata_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// No bytes → placeholder cells; keeps the decode isolate out of the test.
class _NullExtractor implements PreviewExtractor {
  @override
  Future<Uint8List?> thumbnail(
    String path, {
    int longEdge = 512,
    CancelToken? cancel,
    JobPriority priority = JobPriority.visible,
  }) async => null;
}

/// Skips sidecar file I/O (can't progress under the tester's fake async).
class _NoopMetadata extends MetadataRepository {
  _NoopMetadata(super.db);

  /// Holds sidecar writes back while set.
  Completer<void>? gate;

  @override
  Future<void> writeSidecarForPhoto(int photoId) async => gate?.future;

  @override
  Future<void> writeSidecarsForPhotos(List<int> photoIds) async {}

  @override
  Future<void> applySidecarsForImport(int importId) async {}
}

/// A database whose lookups by id can be held back.
class _SlowDb extends AppDatabase {
  _SlowDb() : super(NativeDatabase.memory());

  Completer<void>? gate;

  @override
  Future<List<Photo>> photosByIds(List<int> ids) async {
    await gate?.future;
    return super.photosByIds(ids);
  }
}

void main() {
  late _SlowDb db;
  late _NoopMetadata metadata;
  late ProviderContainer container;
  late int importId;

  Future<void> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    db = _SlowDb();
    metadata = _NoopMetadata(db);
    addTearDown(db.close);
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        previewCacheProvider.overrideWithValue(
          PreviewCache(extractor: _NullExtractor()),
        ),
        metadataRepositoryProvider.overrideWithValue(metadata),
      ],
    );
    addTearDown(container.dispose);

    importId = await db.createImport(sourcePath: '/shoot');
    await db.insertPhotos([
      for (var i = 1; i <= 2; i++)
        PhotosCompanion.insert(
          importId: Value(importId),
          path: '/shoot/DSC_000$i.jpg',
          mtime: DateTime(2026, 6, 1, 10, i),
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
    await tester.pump(); // photos stream emits
    await tester.pump(); // grid builds its cells
  }

  testWidgets('K opens the keyword editor and saves to the focused photo', (
    tester,
  ) async {
    await pumpPage(tester);

    // First key press focuses the first photo, then K opens the editor.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.pumpAndSettle();

    expect(find.text('Keywords'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'sunset, beach',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final rows = await tester.runAsync(
      () => db.watchPhotosForImport(importId).first,
    );
    expect(rows!.first.keywords, ['sunset', 'beach']);
  });

  testWidgets('levels are typed with | and shown the same way (#46)', (
    tester,
  ) async {
    await pumpPage(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.pumpAndSettle();
    expect(find.textContaining('use | for levels'), findsOneWidget);
    final field = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    // A pasted line break doesn't end up in a keyword.
    await tester.enterText(field, 'animals|dogs |\n chihuahua, park');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    final rows = await tester.runAsync(
      () => db.watchPhotosForImport(importId).first,
    );
    expect(rows!.first.keywords, ['animals|dogs|chihuahua', 'park']);
    expect(rows.first.keywordsEdited, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(field).controller!.text,
      'animals | dogs | chihuahua, park',
    );
  });

  testWidgets('a click outside the editor does not discard it', (tester) async {
    await pumpPage(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.pumpAndSettle();
    expect(find.text('Keywords'), findsOneWidget);

    // Tap the barrier (top-left corner, outside the dialog). A form dialog is
    // not barrier-dismissible, so it must stay open.
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Keywords'), findsOneWidget);
  });

  testWidgets('Esc closes the editor, but asks after typing (GitHub #41)', (
    tester,
  ) async {
    await pumpPage(tester);
    Future<void> press(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    await press(LogicalKeyboardKey.arrowRight);
    await press(LogicalKeyboardKey.keyK);
    expect(find.text('Keywords'), findsOneWidget);
    await press(LogicalKeyboardKey.escape);
    expect(find.text('Keywords'), findsNothing);

    // The grid has the keyboard again, so K reopens it.
    await press(LogicalKeyboardKey.keyK);
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'sunset',
    );
    await press(LogicalKeyboardKey.escape);
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Keywords'), findsNothing);
  });

  group('last used keywords (#45)', () {
    final field = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    String text(WidgetTester tester) =>
        tester.widget<TextField>(field).controller!.text;

    Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    Future<void> enter(WidgetTester tester) async {
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }

    Future<List<List<String>>> saved(WidgetTester tester) async {
      final rows = await tester.runAsync(
        () => db.watchPhotosForImport(importId).first,
      );
      return [for (final photo in rows!) photo.keywords];
    }

    /// Tags the first photo, then opens the editor on the second.
    Future<void> tagFirstOpenSecond(WidgetTester tester) async {
      await pumpPage(tester);
      await press(tester, LogicalKeyboardKey.arrowRight);
      await press(tester, LogicalKeyboardKey.keyK);
      expect(text(tester), isEmpty);
      expect(find.textContaining('Last used'), findsNothing);
      await tester.enterText(field, 'animals, dogs');
      await enter(tester);
      await press(tester, LogicalKeyboardKey.arrowRight);
      await press(tester, LogicalKeyboardKey.keyK);
    }

    testWidgets('are offered selected, and Enter applies them', (tester) async {
      await tagFirstOpenSecond(tester);
      expect(text(tester), 'animals, dogs');
      expect(find.textContaining('Last used'), findsOneWidget);
      final editable = tester.state<EditableTextState>(
        find.descendant(of: field, matching: find.byType(EditableText)),
      );
      expect(
        editable.textEditingValue.selection,
        const TextSelection(baseOffset: 0, extentOffset: 13),
      );
      await enter(tester);
      expect(await saved(tester), [
        ['animals', 'dogs'],
        ['animals', 'dogs'],
      ]);
    });

    testWidgets('Esc drops them without asking', (tester) async {
      await tagFirstOpenSecond(tester);
      await press(tester, LogicalKeyboardKey.escape);
      expect(find.byType(AlertDialog), findsNothing);
      expect((await saved(tester)).last, isEmpty);
    });

    testWidgets('a photo with its own keywords shows those', (tester) async {
      await tagFirstOpenSecond(tester);
      await tester.enterText(field, 'cat');
      await enter(tester);
      await press(tester, LogicalKeyboardKey.arrowLeft);
      await press(tester, LogicalKeyboardKey.keyK);
      expect(text(tester), 'animals, dogs');
      expect(find.textContaining('Last used'), findsNothing);
    });

    testWidgets('clearing a photo keeps the suggestion', (tester) async {
      await tagFirstOpenSecond(tester);
      await enter(tester);
      await press(tester, LogicalKeyboardKey.keyK);
      await tester.enterText(field, '');
      await enter(tester);
      expect((await saved(tester)).last, isEmpty);
      await press(tester, LogicalKeyboardKey.keyK);
      expect(text(tester), 'animals, dogs');
    });

    testWidgets('a mixed selection gets no suggestion and asks before '
        'keywords are lost', (tester) async {
      await tagFirstOpenSecond(tester);
      await press(tester, LogicalKeyboardKey.escape);
      final ids = [
        for (final photo in container.read(photosProvider).value!) photo.id,
      ];
      // The untagged photo has the focus, the tagged one is only selected.
      container
          .read(cullControllerProvider.notifier)
          .restore(
            CullSelection(focusedId: ids[1], selectedIds: ids.toSet()),
          );
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.keyK);
      expect(text(tester), isEmpty);

      await enter(tester);
      expect(find.text('Remove other keywords?'), findsOneWidget);
      expect(find.textContaining('animals, dogs'), findsOneWidget);
      // A second Enter lands on the safe button.
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.text('Remove other keywords?'), findsNothing);
      expect(find.text('Keywords'), findsOneWidget);
      expect((await saved(tester)).first, ['animals', 'dogs']);
      final editable = find.descendant(
        of: field,
        matching: find.byType(EditableText),
      );
      expect(
        tester.widget<EditableText>(editable).focusNode.hasPrimaryFocus,
        isTrue,
      );

      // Nothing is lost when the new list contains every old keyword.
      await tester.enterText(field, 'animals, dogs, park');
      await enter(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(await saved(tester), [
        ['animals', 'dogs', 'park'],
        ['animals', 'dogs', 'park'],
      ]);
    });

    testWidgets('several photos without keywords get the suggestion', (
      tester,
    ) async {
      await pumpPage(tester);
      final controller = container.read(cullControllerProvider.notifier)
        ..lastKeywords = ['park'];
      final ids = [
        for (final photo in container.read(photosProvider).value!) photo.id,
      ];
      controller.restore(
        CullSelection(focusedId: ids.first, selectedIds: ids.toSet()),
      );
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.keyK);
      expect(text(tester), 'park');
      await enter(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(await saved(tester), [
        ['park'],
        ['park'],
      ]);
    });

    testWidgets('another tab gets the suggestion too', (tester) async {
      await tagFirstOpenSecond(tester);
      await press(tester, LogicalKeyboardKey.escape);
      final other = await tester.runAsync(() async {
        final id = await db.createImport(sourcePath: '/other');
        await db.insertPhotos([
          PhotosCompanion.insert(
            importId: Value(id),
            path: '/other/A.jpg',
            mtime: DateTime(2026, 6, 2),
          ),
        ]);
        return id;
      });
      container
          .read(workspaceProvider.notifier)
          .openImport(importId: other!, sourcePath: '/other', label: 'other');
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.arrowRight);
      await press(tester, LogicalKeyboardKey.keyK);
      expect(text(tester), 'animals, dogs');
      expect(find.textContaining('Last used'), findsOneWidget);
    });

    testWidgets('Remove in the question saves', (tester) async {
      await tagFirstOpenSecond(tester);
      await press(tester, LogicalKeyboardKey.escape);
      final ids = [
        for (final photo in container.read(photosProvider).value!) photo.id,
      ];
      container
          .read(cullControllerProvider.notifier)
          .restore(
            CullSelection(focusedId: ids[1], selectedIds: ids.toSet()),
          );
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.keyK);
      await tester.enterText(field, 'cat');
      await enter(tester);
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(await saved(tester), [
        ['cat'],
        ['cat'],
      ]);
    });

    testWidgets('keywords that arrive while it is open are not lost silently', (
      tester,
    ) async {
      await tagFirstOpenSecond(tester);
      final second = container.read(photosProvider).value![1].id;
      await tester.runAsync(() => db.setKeywords(second, ['late']));
      await tester.pumpAndSettle();
      await enter(tester);
      expect(find.text('Remove other keywords?'), findsOneWidget);
      expect(find.textContaining('late'), findsOneWidget);
      expect((await saved(tester)).last, ['late']);
    });

    testWidgets('keywords that arrive during the question are asked about', (
      tester,
    ) async {
      await tagFirstOpenSecond(tester);
      final second = container.read(photosProvider).value![1].id;
      await tester.runAsync(() => db.setKeywords(second, ['late']));
      await enter(tester);
      expect(find.textContaining('late'), findsOneWidget);
      await tester.runAsync(() => db.setKeywords(second, ['late', 'later']));
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(find.textContaining('shown here: later'), findsOneWidget);
      expect((await saved(tester)).last, ['late', 'later']);
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect((await saved(tester)).last, ['animals', 'dogs']);
    });

    testWidgets('a tab that opens meanwhile does not hide the loss', (
      tester,
    ) async {
      await tagFirstOpenSecond(tester);
      final second = container.read(photosProvider).value![1].id;
      await tester.runAsync(() => db.setKeywords(second, ['late']));
      await tester.pumpAndSettle(); // the photo stream re-queries
      final other = await tester.runAsync(
        () => db.createImport(sourcePath: '/other'),
      );
      container
          .read(workspaceProvider.notifier)
          .openImport(importId: other!, sourcePath: '/other', label: 'other');
      await tester.pumpAndSettle();
      // The new tab took the keyboard, so click.
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Remove other keywords?'), findsOneWidget);
      expect((await saved(tester)).last, ['late']);
    });

    testWidgets('an edit made while sidecars are written survives', (
      tester,
    ) async {
      await pumpPage(tester);
      final ids = [
        for (final photo in container.read(photosProvider).value!) photo.id,
      ];
      final controller = container.read(cullControllerProvider.notifier)
        ..restore(
          CullSelection(focusedId: ids.first, selectedIds: ids.toSet()),
        );
      await tester.pumpAndSettle();
      final gate = metadata.gate = Completer<void>();
      await press(tester, LogicalKeyboardKey.keyK);
      await tester.enterText(field, 'first');
      await enter(tester);

      controller.restore(CullSelection(focusedId: ids[1]));
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.keyK);
      expect(text(tester), 'first');
      await tester.enterText(field, 'second');
      await enter(tester);
      gate.complete();
      await tester.pumpAndSettle();
      expect(await saved(tester), [
        ['first'],
        ['second'],
      ]);
    });

    testWidgets('Cancel during a slow save closes only the dialog', (
      tester,
    ) async {
      await pumpPage(tester);
      await press(tester, LogicalKeyboardKey.arrowRight);
      await press(tester, LogicalKeyboardKey.keyK);
      await tester.enterText(field, 'cat');
      final gate = db.gate = Completer<void>();
      await tester.tap(find.text('Save'));
      await tester.pump();
      await tester.tap(find.text('Cancel'));
      await tester.pump(); // still fading out
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(CullPage), findsOneWidget);
      expect((await saved(tester)).first, isEmpty);
    });

    testWidgets('the question can be scrolled to the last keyword', (
      tester,
    ) async {
      await tagFirstOpenSecond(tester);
      final second = container.read(photosProvider).value![1].id;
      final many = [for (var i = 0; i < 400; i++) 'keyword number $i'];
      await tester.runAsync(() => db.setKeywords(second, many));
      await enter(tester);
      final body = find.textContaining('keyword number 399');
      expect(body, findsOneWidget);
      final view = find.ancestor(
        of: body,
        matching: find.byType(SingleChildScrollView),
      );
      expect(tester.getBottomLeft(body).dy, greaterThan(800));
      await tester.drag(view, const Offset(0, -20000));
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(body).dy,
        lessThanOrEqualTo(tester.getBottomLeft(view).dy),
      );
      expect(find.text('Remove').hitTestable(), findsOneWidget);
    });

    testWidgets('removing keywords that were shown needs no question', (
      tester,
    ) async {
      await tagFirstOpenSecond(tester);
      await enter(tester);
      await press(tester, LogicalKeyboardKey.keyK);
      await tester.enterText(field, 'dogs');
      await enter(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect((await saved(tester)).last, ['dogs']);
    });

    testWidgets('the menu edits a shown photo, not the hidden focus', (
      tester,
    ) async {
      await pumpPage(tester);
      await press(tester, LogicalKeyboardKey.arrowRight);
      final photos = container.read(photosProvider).value!;
      await tester.runAsync(
        () => db.setKeywords(photos.first.id, ['hidden']),
      );
      container.read(photoFilterControllerProvider.notifier).setQuery('0002');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit keywords (K)'));
      await tester.pumpAndSettle();
      expect(text(tester), isEmpty);
      await tester.enterText(field, 'cat');
      await enter(tester);
      expect(await saved(tester), [
        ['hidden'],
        ['cat'],
      ]);
    });
  });
}
