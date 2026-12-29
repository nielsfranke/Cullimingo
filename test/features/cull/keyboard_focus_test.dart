import 'package:cullimingo/core/cache/preview_cache.dart';
import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/core/raw/preview_extractor.dart';
import 'package:cullimingo/core/settings/photo_background.dart';
import 'package:cullimingo/features/cull/presentation/cull_page.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/cull/presentation/widgets/compare_view.dart';
import 'package:cullimingo/features/cull/presentation/widgets/grid_cell.dart';
import 'package:cullimingo/features/cull/presentation/widgets/loupe_view.dart';
import 'package:cullimingo/features/cull/presentation/widgets/photo_cell.dart';
import 'package:cullimingo/features/filter/presentation/filter_providers.dart';
import 'package:cullimingo/features/metadata/data/metadata_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/gestures.dart';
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
  Future<void> applySidecarsForImport(int importId) async {}
}

/// The grid keeps (or gets back) the keyboard, and Esc/Home/End work
/// (GitHub #41).
void main() {
  late ProviderContainer container;

  Future<void> pumpGrid(WidgetTester tester, {double width = 1600}) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase(NativeDatabase.memory());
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

    final importId = await db.createImport(sourcePath: '/shoot');
    await db.insertPhotos([
      for (var i = 1; i <= 60; i++)
        PhotosCompanion.insert(
          importId: Value(importId),
          path: '/shoot/nsnews-${'$i'.padLeft(3, '0')}.jpg',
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
    await tester.pump();
    await tester.pump();
  }

  final searchField = find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.hintText == 'Search filename…',
  );

  Future<void> click(WidgetTester tester, Finder finder) async {
    await tester.tap(finder, kind: PointerDeviceKind.mouse);
    // Outlasts the double-click window and any menu animation.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pump();
  }

  String query() => container.read(photoFilterControllerProvider).query;
  int? focusedId() => container.read(cullControllerProvider).focusedId;
  int photoAt(int index) => container.read(filteredPhotosProvider)[index].id;
  double cellWidth() => container.read(gridCellWidthProvider);

  void expectGridHasKeyboard() => expect(
    FocusManager.instance.primaryFocus?.debugLabel,
    'cull-grid',
  );

  /// The arrows move between photos and leave the thumbnail size alone.
  Future<void> expectArrowsMovePhotos(WidgetTester tester) async {
    expectGridHasKeyboard();
    final width = cellWidth();
    await press(tester, LogicalKeyboardKey.home);
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(focusedId(), photoAt(1));
    expect(cellWidth(), width);
  }

  Future<void> search(WidgetTester tester, String text) async {
    await click(tester, searchField);
    await tester.enterText(searchField, text);
    await tester.pump();
    expect(query(), text);
  }

  testWidgets('Enter in the search box keeps the search, arrows move photos', (
    tester,
  ) async {
    await pumpGrid(tester);
    await search(tester, 'nsnews-');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(query(), 'nsnews-');
    await expectArrowsMovePhotos(tester);
  });

  testWidgets('Tab in the search box keeps the search, returns to the grid', (
    tester,
  ) async {
    await pumpGrid(tester);
    await search(tester, 'nsnews-');
    await press(tester, LogicalKeyboardKey.tab);
    expect(query(), 'nsnews-');
    await expectArrowsMovePhotos(tester);
  });

  testWidgets('Shift+Tab in the search box still steps back', (tester) async {
    await pumpGrid(tester);
    await search(tester, 'nsnews-');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await press(tester, LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    final label = FocusManager.instance.primaryFocus?.debugLabel;
    expect(label, isNot('filter-search'));
    expect(label, isNot('cull-grid'));
  });

  testWidgets('clicking a photo leaves the search box for the grid', (
    tester,
  ) async {
    await pumpGrid(tester);
    await search(tester, 'nsnews-');
    await click(tester, find.byType(GridCell).at(2));
    expect(query(), 'nsnews-');
    expect(focusedId(), photoAt(2));
    await expectArrowsMovePhotos(tester);
  });

  testWidgets('Esc in the search box clears it and returns to the grid', (
    tester,
  ) async {
    await pumpGrid(tester);
    await search(tester, 'nsnews-001');
    await press(tester, LogicalKeyboardKey.escape);
    expect(query(), isEmpty);
    await expectArrowsMovePhotos(tester);
  });

  testWidgets('Esc leaves the search alone while an input method composes', (
    tester,
  ) async {
    await pumpGrid(tester);
    await click(tester, searchField);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'にほん',
        selection: TextSelection.collapsed(offset: 3),
        composing: TextRange(start: 0, end: 3),
      ),
    );
    await tester.pump();
    await press(tester, LogicalKeyboardKey.escape);
    expect(query(), 'にほん');
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'filter-search');
  });

  testWidgets('the clear button in the search box returns to the grid', (
    tester,
  ) async {
    await pumpGrid(tester);
    await search(tester, 'nsnews-001');
    await click(tester, find.byTooltip('Clear'));
    expect(query(), isEmpty);
    await expectArrowsMovePhotos(tester);
  });

  testWidgets('dragging the size slider with the mouse returns to the grid', (
    tester,
  ) async {
    await pumpGrid(tester);
    final before = cellWidth();
    await tester.drag(
      find.byType(Slider),
      const Offset(30, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();
    expect(cellWidth(), isNot(before));
    await tester.pump(const Duration(seconds: 1)); // the debounced save
    await expectArrowsMovePhotos(tester);
  });

  testWidgets('the size slider still works with the keyboard', (tester) async {
    await pumpGrid(tester);
    final before = cellWidth();
    // As if reached with Tab.
    Focus.of(
      tester.element(
        find
            .descendant(
              of: find.byType(Slider),
              matching: find.byType(CompositedTransformTarget),
            )
            .first,
      ),
    ).requestFocus();
    await tester.pump();
    await press(tester, LogicalKeyboardKey.arrowRight);
    final once = cellWidth();
    expect(once, greaterThan(before));
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(cellWidth(), greaterThan(once));
    await tester.pump(const Duration(seconds: 1)); // the debounced save
  });

  for (final menu in ['More', 'Metadata', 'Grouping']) {
    testWidgets('closing the $menu menu returns to the grid', (tester) async {
      // Wide enough that the lazily built filter bar reaches its menus.
      await pumpGrid(tester, width: 2600);
      final trigger = menu == 'More' ? find.byTooltip('More') : find.text(menu);
      final entries = find.byWidgetPredicate(
        (w) => w is MenuItemButton || w is CheckboxMenuButton,
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      Future<void> clickTrigger() async {
        await mouse.moveTo(tester.getCenter(trigger));
        await mouse.down(tester.getCenter(trigger));
        await mouse.up();
        await tester.pumpAndSettle();
      }

      await clickTrigger();
      expect(entries, findsWidgets);
      // Hovering an entry moves the focus into the menu.
      await mouse.moveTo(tester.getCenter(entries.first));
      await tester.pumpAndSettle();
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        isNot('cull-grid'),
      );
      await clickTrigger();
      expect(entries, findsNothing);
      await expectArrowsMovePhotos(tester);
    });
  }

  testWidgets('End works as the first key, Home goes back', (tester) async {
    await pumpGrid(tester);
    await press(tester, LogicalKeyboardKey.end);
    expect(focusedId(), photoAt(59));
    expect(find.text('nsnews-060.jpg').hitTestable(), findsOneWidget);
    await press(tester, LogicalKeyboardKey.home);
    expect(focusedId(), photoAt(0));
    expect(find.text('nsnews-001.jpg').hitTestable(), findsOneWidget);
  });

  testWidgets('Page Up and Page Down move by one screen', (tester) async {
    await pumpGrid(tester);
    int index() => container
        .read(filteredPhotosProvider)
        .indexWhere((p) => p.id == focusedId());
    await press(tester, LogicalKeyboardKey.home);
    await press(tester, LogicalKeyboardKey.arrowDown);
    final columns = index();
    await press(tester, LogicalKeyboardKey.home);
    await press(tester, LogicalKeyboardKey.arrowRight);

    await press(tester, LogicalKeyboardKey.pageDown);
    final down = index();
    expect(down, greaterThan(columns + 1)); // more than a single row
    expect(down % columns, 1); // same column
    final name = 'nsnews-${'${down + 1}'.padLeft(3, '0')}.jpg';
    expect(find.text(name).hitTestable(), findsOneWidget);

    await press(tester, LogicalKeyboardKey.pageUp);
    expect(index(), 1);
    expect(find.text('nsnews-002.jpg').hitTestable(), findsOneWidget);
  });

  testWidgets('Page Up and Page Down step one photo in the loupe', (
    tester,
  ) async {
    await pumpGrid(tester);
    await press(tester, LogicalKeyboardKey.home);
    await press(tester, LogicalKeyboardKey.enter);
    await press(tester, LogicalKeyboardKey.pageDown);
    expect(focusedId(), photoAt(1));
    await press(tester, LogicalKeyboardKey.pageUp);
    expect(focusedId(), photoAt(0));
    expect(find.byType(LoupeView), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Home and End work in the loupe', (tester) async {
    await pumpGrid(tester);
    await press(tester, LogicalKeyboardKey.home);
    await press(tester, LogicalKeyboardKey.enter);
    expect(find.byType(LoupeView), findsOneWidget);
    await press(tester, LogicalKeyboardKey.end);
    expect(focusedId(), photoAt(59));
    await press(tester, LogicalKeyboardKey.home);
    expect(focusedId(), photoAt(0));
    expect(find.byType(LoupeView), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('grid scrollbar uses the contrasting photo foreground', (
    tester,
  ) async {
    await pumpGrid(tester);
    for (final shade in PhotoBackground.values) {
      container.read(photoBackgroundSettingProvider.notifier).set(shade);
      await tester.pump();
      final theme = ScrollbarTheme.of(tester.element(find.byType(GridView)));
      for (final states in [
        <WidgetState>{},
        {WidgetState.hovered},
        {WidgetState.dragged},
      ]) {
        expect(theme.thumbColor?.resolve(states), shade.foreground);
        expect(theme.trackColor?.resolve(states), shade.grid);
      }
    }
  });

  testWidgets('N changes the surround in place in grid, loupe and compare', (
    tester,
  ) async {
    await pumpGrid(tester);
    PhotoBackground shade() => container.read(photoBackgroundSettingProvider);
    await press(tester, LogicalKeyboardKey.keyN);
    expect(shade(), PhotoBackground.black);
    expect(
      tester.widget<PhotoCell>(find.byType(PhotoCell).first).background,
      shade(),
    );
    await press(tester, LogicalKeyboardKey.home);
    await press(tester, LogicalKeyboardKey.enter);
    await press(tester, LogicalKeyboardKey.keyN);
    expect(shade(), PhotoBackground.darkGrey);
    expect(find.byType(LoupeView), findsOneWidget);
    expect(focusedId(), photoAt(0));
    Finder surround(Type view) => find.descendant(
      of: find.byType(view),
      matching: find.byWidgetPredicate(
        (w) => w is ColoredBox && w.color == shade().canvas,
      ),
    );
    expect(surround(LoupeView), findsWidgets);
    await press(tester, LogicalKeyboardKey.escape);
    container.read(cullControllerProvider.notifier)
      ..selectOnly(photoAt(0))
      ..toggleSelect(photoAt(1));
    await tester.pump();
    await press(tester, LogicalKeyboardKey.keyC);
    await press(tester, LogicalKeyboardKey.keyN);
    expect(shade(), PhotoBackground.middleGrey);
    expect(surround(CompareView), findsWidgets);
    expect(container.read(cullControllerProvider).selectedIds, {
      photoAt(0),
      photoAt(1),
    });
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('N immediately leaves the black default in the loupe', (
    tester,
  ) async {
    await pumpGrid(tester);
    await press(tester, LogicalKeyboardKey.home);
    await press(tester, LogicalKeyboardKey.enter);
    await press(tester, LogicalKeyboardKey.keyN);
    expect(
      container.read(photoBackgroundSettingProvider),
      PhotoBackground.darkGrey,
    );
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Home and End work in the compare view', (tester) async {
    await pumpGrid(tester);
    container.read(cullControllerProvider.notifier)
      ..selectOnly(photoAt(4))
      ..toggleSelect(photoAt(5))
      ..toggleSelect(photoAt(6));
    await tester.pump();
    await press(tester, LogicalKeyboardKey.keyC);
    int? tile() =>
        tester.widget<CompareView>(find.byType(CompareView)).focusedId;
    await press(tester, LogicalKeyboardKey.home);
    expect(tile(), photoAt(4));
    final first = find.descendant(
      of: find.byType(CompareView),
      matching: find.text('nsnews-005.jpg'),
    );
    final frame = tester.getRect(first);
    await press(tester, LogicalKeyboardKey.end);
    expect(tile(), photoAt(6));
    expect(tester.getRect(first), frame);
    await tester.pump(const Duration(seconds: 5));
  });
}
