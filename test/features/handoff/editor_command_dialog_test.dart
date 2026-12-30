import 'package:cullimingo/features/handoff/domain/external_editor.dart';
import 'package:cullimingo/features/handoff/presentation/editor_command_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _darktable = ExternalEditor(
  label: 'darktable',
  path: 'darktable',
  args: ['--library', ':memory:'],
);

void main() {
  final command = find.byKey(const ValueKey('editor-command'));
  final name = find.byKey(const ValueKey('editor-name'));

  /// Opens the dialog; the returned getter gives its result.
  Future<ExternalEditor? Function()> open(
    WidgetTester tester, {
    ExternalEditor? initial,
    List<ExternalEditor> others = const [],
    bool windows = false,
  }) async {
    ExternalEditor? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await showEditorCommandDialog(
              context,
              initial: initial,
              others: others,
              windows: windows,
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return () => result;
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
  }

  testWidgets('names the editor after the program by default', (tester) async {
    final result = await open(tester);
    await tester.enterText(command, 'darktable --library :memory:');
    await save(tester);
    expect(result(), _darktable);
  });

  testWidgets('edits an existing entry', (tester) async {
    final result = await open(tester, initial: _darktable);
    expect(
      tester.widget<TextField>(command).controller!.text,
      'darktable --library :memory:',
    );
    await tester.enterText(command, 'darktable');
    await tester.enterText(name, 'Plain');
    await save(tester);
    expect(result(), const ExternalEditor(label: 'Plain', path: 'darktable'));
  });

  testWidgets('keeps %f as typed (#45)', (tester) async {
    final result = await open(tester);
    await tester.enterText(command, 'darktable --library :memory: "%f"');
    await save(tester);
    expect(result()?.args, ['--library', ':memory:', '%f']);
  });

  testWidgets('says why a command is refused, and stays open', (tester) async {
    final result = await open(tester, others: [_darktable], windows: true);
    for (final (text, message) in [
      ('', 'Enter a command.'),
      ('"abc', 'A quotation mark is not closed.'),
      (r'C:\x\edit.cmd', 'Batch files'),
      ('darktable %f "%F"', 'Use %f or %F only once.'),
      ('darktable --library :memory:', 'already in the list'),
    ]) {
      await tester.enterText(command, text);
      await save(tester);
      expect(find.textContaining(message), findsOneWidget);
    }
    expect(result(), isNull);

    // The same program with other parameters is a different entry.
    await tester.enterText(command, 'darktable');
    await save(tester);
    expect(result()?.args, isEmpty);
  });

  testWidgets('works from the keyboard', (tester) async {
    final result = await open(tester);
    Future<void> enter() async {
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }

    // An error found from the name field leads back to the command.
    await tester.enterText(name, 'dt');
    await enter();
    expect(find.text('Enter a command.'), findsOneWidget);
    expect(
      tester.widget<TextField>(command).focusNode!.hasPrimaryFocus,
      isTrue,
    );

    await tester.enterText(command, 'darktable');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();

    await tester.showKeyboard(command);
    await enter();
    expect(result(), const ExternalEditor(label: 'dt', path: 'darktable'));
  });

  testWidgets('Esc closes it when nothing was typed', (tester) async {
    await open(tester, initial: _darktable);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });
}
