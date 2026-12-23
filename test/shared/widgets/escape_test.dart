import 'package:cullimingo/features/metadata/domain/code_replacements.dart';
import 'package:cullimingo/features/metadata/domain/hot_codes.dart';
import 'package:cullimingo/features/metadata/domain/iptc_core.dart';
import 'package:cullimingo/features/metadata/domain/iptc_template.dart';
import 'package:cullimingo/features/metadata/presentation/code_table_dialog.dart';
import 'package:cullimingo/features/metadata/presentation/hot_codes_dialog.dart';
import 'package:cullimingo/features/metadata/presentation/iptc_template_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Esc cancels the form dialogs that ignore outside clicks (GitHub #41). The
/// settings and keyword dialogs are covered next to their own tests.
void main() {
  const confirm = 'Discard changes?';

  final dialogs = <String, Future<Object?> Function(BuildContext)>{
    'Hot codes': (context) => showHotCodesEditor(
      context,
      initial: const HotCodes(
        codes: {
          'hq': {IptcField.city: 'Bonn'},
        },
      ),
    ),
    'Code replacements': (context) => showCodeTableEditor(
      context,
      initial: const CodeReplacements(
        codes: {
          'ff': ['Fire fighters'],
        },
      ),
    ),
    'Metadata template': (context) => showTemplateEditor(
      context,
      initial: const IptcTemplate(fields: {IptcField.headline: 'News'}),
    ),
  };

  for (final MapEntry(key: title, value: show) in dialogs.entries) {
    Future<bool Function()> open(WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 1100));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var closed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  expect(await show(context), isNull);
                  closed = true;
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      return () => closed;
    }

    Future<void> escape(WidgetTester tester) async {
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    }

    group(title, () {
      testWidgets('Esc closes it right after opening', (tester) async {
        final closed = await open(tester);
        await escape(tester);
        expect(find.text(confirm), findsNothing);
        expect(closed(), isTrue);
      });

      testWidgets('Esc asks once something was typed', (tester) async {
        final closed = await open(tester);
        final field = find.byType(TextField).first;
        final before = tester.widget<TextField>(field).controller!.text;
        await tester.enterText(field, 'x');
        await tester.pump();

        await escape(tester);
        expect(find.text(confirm), findsOneWidget);

        // Esc or Enter on the question goes back to the form.
        await escape(tester);
        expect(find.text(confirm), findsNothing);
        expect(closed(), isFalse);
        expect(tester.widget<TextField>(field).controller!.text, 'x');

        await escape(tester);
        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();
        expect(closed(), isTrue);
        expect(before, isNot('x'));
      });

      testWidgets('Esc does not ask when the edit was undone', (tester) async {
        final closed = await open(tester);
        final field = find.byType(TextField).first;
        // Typing ticks a template field, so start from one that is in use.
        final used = title == 'Metadata template'
            ? find.widgetWithText(TextField, 'News')
            : field;
        final before = tester.widget<TextField>(used).controller!.text;
        final element = tester.element(used).widget as TextField;
        await tester.enterText(used, 'x');
        await tester.pump();
        await tester.enterText(
          find.byWidgetPredicate(
            (w) => w is TextField && w.controller == element.controller,
          ),
          before,
        );
        await tester.pump();
        await escape(tester);
        expect(find.text(confirm), findsNothing);
        expect(closed(), isTrue);
      });
    });
  }

  testWidgets('Esc closes an open dropdown first, not the dialog', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: HotCodesDialog(
            initial: HotCodes(
              codes: {
                'hq': {IptcField.city: 'Bonn'},
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byType(DropdownButtonFormField<IptcField>));
    await tester.pumpAndSettle();
    final entries = find.byType(DropdownMenuItem<IptcField>);
    final open = entries.evaluate().length;
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(entries.evaluate().length, lessThan(open));
    expect(find.text('Hot codes'), findsOneWidget);
  });
}
