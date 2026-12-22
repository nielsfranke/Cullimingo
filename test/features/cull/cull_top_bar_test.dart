import 'package:cullimingo/features/cull/presentation/widgets/cull_top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpBar(
    WidgetTester tester, {
    VoidCallback? onEditKeywords,
    VoidCallback? onEditMetadata,
    VoidCallback? onApplyTemplate,
    VoidCallback? onGeocode,
    int count = 2,
    Future<void> Function()? onFindOrphanedXmps,
  }) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: CullTopBar(
              count: count,
              onFindOrphanedXmps: onFindOrphanedXmps,
              onOpenFolder: () async {},
              onIngest: () async {},
              includeSubfolders: false,
              onIncludeSubfolders: (_) {},
              onSettings: () async {},
              onShortcuts: () {},
              inspectorOpen: false,
              onEditKeywords: onEditKeywords,
              onEditMetadata: onEditMetadata,
              onApplyTemplate: onApplyTemplate,
              onGeocode: onGeocode,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> openMoreMenu(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
  }

  testWidgets('XMP search stays available in a folder with no photos', (
    tester,
  ) async {
    var invoked = false;
    await pumpBar(
      tester,
      count: 0,
      onFindOrphanedXmps: () async {
        invoked = true;
      },
    );
    await openMoreMenu(tester);
    await tester.tap(find.text('Find orphaned XMP files…'));
    await tester.pumpAndSettle();
    expect(invoked, isTrue);
  });

  testWidgets('no folder means no XMP search or More menu', (tester) async {
    await pumpBar(tester, count: 0);
    expect(find.byIcon(Icons.more_vert), findsNothing);
  });

  testWidgets('More menu lists keyword, metadata and template entries with '
      'their shortcut hints', (tester) async {
    await pumpBar(
      tester,
      onEditKeywords: () {},
      onEditMetadata: () {},
      onApplyTemplate: () {},
    );
    await openMoreMenu(tester);

    expect(find.text('Edit keywords (K)'), findsOneWidget);
    expect(find.text('Edit metadata (M)'), findsOneWidget);
    expect(find.text('Apply metadata template (T)'), findsOneWidget);
  });

  testWidgets('selecting Edit metadata / Apply template fires the callbacks', (
    tester,
  ) async {
    var metadata = 0;
    var template = 0;
    await pumpBar(
      tester,
      onEditMetadata: () => metadata++,
      onApplyTemplate: () => template++,
    );

    await openMoreMenu(tester);
    await tester.tap(find.text('Edit metadata (M)'));
    await tester.pumpAndSettle();
    expect(metadata, 1);

    await openMoreMenu(tester);
    await tester.tap(find.text('Apply metadata template (T)'));
    await tester.pumpAndSettle();
    expect(template, 1);
  });

  testWidgets('menu entries hide when their callback is absent', (
    tester,
  ) async {
    await pumpBar(tester, onEditKeywords: () {});
    await openMoreMenu(tester);

    expect(find.text('Edit keywords (K)'), findsOneWidget);
    expect(find.text('Edit metadata (M)'), findsNothing);
    expect(find.text('Apply metadata template (T)'), findsNothing);
    expect(find.text('Fill location from GPS'), findsNothing);
  });

  testWidgets('selecting Fill location from GPS fires the callback', (
    tester,
  ) async {
    var geocoded = 0;
    await pumpBar(tester, onGeocode: () => geocoded++);

    await openMoreMenu(tester);
    await tester.tap(find.text('Fill location from GPS'));
    await tester.pumpAndSettle();
    expect(geocoded, 1);
  });

  testWidgets('clicking the ⋮ button again closes the open menu', (
    tester,
  ) async {
    await pumpBar(tester, onEditMetadata: () {});

    await openMoreMenu(tester);
    expect(find.text('Edit metadata (M)'), findsOneWidget);

    // The ⋮ button stays visible/clickable while the menu is open, so a second
    // tap on it toggles the menu closed (MenuAnchor, not PopupMenuButton).
    await openMoreMenu(tester);
    expect(find.text('Edit metadata (M)'), findsNothing);
  });
}
