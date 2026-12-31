import 'package:cullimingo/features/naming/domain/name_preset.dart';
import 'package:cullimingo/features/naming/presentation/name_builder.dart';
import 'package:cullimingo/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget host({
    required NamePreset initial,
    required ValueChanged<NamePreset> onChanged,
    List<NamePreset> saved = const [],
    ValueChanged<NamePreset>? onSave,
    ValueChanged<String>? onDelete,
    Locale? locale,
  }) => MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: SingleChildScrollView(
        child: NameBuilder(
          initial: initial,
          savedPresets: saved,
          onChanged: onChanged,
          onSavePreset: onSave ?? (_) {},
          onDeletePreset: onDelete ?? (_) {},
        ),
      ),
    ),
  );

  const empty = NamePreset(name: '', folderPattern: '', filePattern: '');

  testWidgets('clicking a plain element inserts its token into the filename', (
    tester,
  ) async {
    NamePreset? emitted;
    await tester.pumpWidget(
      host(initial: empty, onChanged: (p) => emitted = p),
    );

    await tester.tap(find.text('Original filename'));
    await tester
        .pump(); // insert focuses the field; don't settle (cursor blink)

    expect(emitted?.filePattern, '{origname}');
  });

  testWidgets('German names on screen, English tokens stored', (tester) async {
    NamePreset? emitted;
    const initial = NamePreset(
      name: '',
      folderPattern: '',
      filePattern: '{shoot}_',
    );
    Widget app(String language) => host(
      initial: initial,
      locale: Locale(language),
      onChanged: (p) => emitted = p,
    );
    await tester.pumpWidget(app('de'));
    expect(find.text('{Auftragsname}_'), findsOneWidget);
    await tester.tap(find.text('Zähler ▾'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuItem<int>).at(2));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('{Auftragsname}_{Zähler 3}'), findsOneWidget);
    expect(emitted?.filePattern, '{shoot}_{seq:3}');

    // Changing the language keeps what was typed.
    await tester.pumpWidget(app('fr'));
    await tester.pump();
    expect(find.text('{Nom de la commande}_{Compteur 3}'), findsOneWidget);
    await tester.tap(find.text('Appareil'));
    await tester.pump();
    expect(emitted?.filePattern, '{shoot}_{seq:3}{camera}');
  });

  testWidgets(
    'elements add up on desktop, also from a menu and at the caret',
    (tester) async {
      NamePreset? emitted;
      await tester.pumpWidget(
        host(
          initial: const NamePreset(
            name: '',
            folderPattern: '',
            filePattern: 'x_',
          ),
          onChanged: (p) => emitted = p,
        ),
      );
      Future<void> tap(Finder finder) async {
        await tester.tap(finder);
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await tap(find.text('Camera'));
      await tap(find.text('Counter ▾'));
      await tap(find.byType(PopupMenuItem<int>).at(2));
      expect(emitted?.filePattern, 'x_{camera}{seq:3}');

      tester
          .widget<TextField>(find.byType(TextField).first)
          .controller!
          .selection = const TextSelection.collapsed(
        offset: 1,
      );
      await tap(find.text('Counter ▾'));
      await tap(find.byType(PopupMenuItem<int>).first);
      expect(emitted?.filePattern, 'x{seq:1}_{camera}{seq:3}');
    },
    variant: TargetPlatformVariant.desktop(),
  );

  testWidgets('original counter uses the digits in the preview filename', (
    tester,
  ) async {
    NamePreset? emitted;
    await tester.pumpWidget(
      host(initial: empty, onChanged: (p) => emitted = p),
    );
    await tester.tap(find.text('Original counter'));
    await tester.pump();
    expect(emitted?.filePattern, '{originalcounter}');
    expect(find.text('{Original counter}'), findsOneWidget);
    expect(find.text('0001.NEF'), findsOneWidget);
  });

  testWidgets('shutter count inserts a reusable token with a preview', (
    tester,
  ) async {
    NamePreset? emitted;
    await tester.pumpWidget(
      host(initial: empty, onChanged: (p) => emitted = p),
    );
    await tester.tap(find.text('Shutter count'));
    await tester.pump();
    expect(emitted?.filePattern, '{shuttercount}');
    expect(find.text('{Shutter count}'), findsOneWidget);
    expect(find.text('7177.NEF'), findsOneWidget);
  });

  testWidgets('elements insert at the caret, one after another', (
    tester,
  ) async {
    NamePreset? emitted;
    await tester.pumpWidget(
      host(initial: empty, onChanged: (p) => emitted = p),
    );

    await tester.tap(find.text('Original filename'));
    await tester.pump();
    await tester.tap(find.text('Camera'));
    await tester.pump();

    expect(emitted?.filePattern, '{origname}{camera}');
  });

  testWidgets('the counter element inserts a seq token with chosen digits', (
    tester,
  ) async {
    NamePreset? emitted;
    await tester.pumpWidget(
      host(initial: empty, onChanged: (p) => emitted = p),
    );

    await tester.tap(find.text('Counter ▾'));
    await tester.pumpAndSettle(); // menu opens (no field focus yet)
    await tester.tap(find.text('4 digits').last);
    await tester.pump();

    expect(emitted?.filePattern, '{seq:4}');
  });

  testWidgets('the date element inserts a date token in the chosen format', (
    tester,
  ) async {
    NamePreset? emitted;
    await tester.pumpWidget(
      host(initial: empty, onChanged: (p) => emitted = p),
    );

    await tester.tap(find.text('Date / time ▾'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Year (2026)').last);
    await tester.pump();

    expect(emitted?.filePattern, '{date:year}');
  });

  testWidgets('editing a field emits the new pattern', (tester) async {
    NamePreset? emitted;
    await tester.pumpWidget(
      host(
        initial: const NamePreset(
          name: '',
          folderPattern: '',
          filePattern: '{origname}',
        ),
        onChanged: (p) => emitted = p,
      ),
    );

    // `{origname}` matches the Keep-filenames preset, so the editor starts
    // collapsed — open it first.
    await tester.tap(find.textContaining('Customise'));
    await tester.pump();

    // The first TextField is the filename field; typing replaces its content.
    await tester.enterText(find.byType(TextField).first, '{origname}_v2');
    await tester.pump();

    expect(emitted?.filePattern, '{origname}_v2');
  });

  testWidgets('a preset scheme starts collapsed; the disclosure opens it', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(initial: NamePreset.builtIns.first, onChanged: (_) {}),
    );

    // A known preset needs no pattern editing — the editor is folded away.
    expect(find.text('Filename'), findsNothing);
    expect(find.text('ELEMENTS'), findsNothing);

    await tester.tap(find.text('Customise filename & folders'));
    await tester.pump();

    expect(find.text('Filename'), findsOneWidget);
    expect(find.text('ELEMENTS'), findsOneWidget);
  });

  testWidgets('a custom scheme starts with the pattern editor open', (
    tester,
  ) async {
    await tester.pumpWidget(host(initial: empty, onChanged: (_) {}));

    expect(find.text('Filename'), findsOneWidget);
    expect(find.text('ELEMENTS'), findsOneWidget);
  });

  testWidgets('selecting a preset loads its scheme and shows the example', (
    tester,
  ) async {
    NamePreset? emitted;
    await tester.pumpWidget(
      host(initial: NamePreset.builtIns.first, onChanged: (p) => emitted = p),
    );

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Timestamped').last);
    await tester.pumpAndSettle();

    expect(emitted?.name, 'Timestamped');
    expect(emitted!.filePattern, contains('{seq:4}'));
    // The example is rendered from the engine with the sample data.
    expect(find.textContaining('2026-07-02_143005'), findsOneWidget);
  });
}
