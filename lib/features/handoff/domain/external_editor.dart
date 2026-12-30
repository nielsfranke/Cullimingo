import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

/// A user-configured external editor to hand photos to — the "Send to" menu and
/// the ⌘E "open in primary editor" shortcut (`BUILD_PLAN.md` §7, the generic
/// "open with" path; app-specific scripting is deliberately out of scope).
@immutable
class ExternalEditor {
  /// Creates an editor entry.
  const ExternalEditor({
    required this.label,
    required this.path,
    this.args = const [],
  });

  /// Display name shown in the menu (e.g. "Capture One").
  final String label;

  /// Launch target: an `.app` bundle on macOS (opened via `open -a`), an
  /// executable elsewhere (invoked with the file paths as arguments).
  final String path;

  /// Arguments passed before the photo paths, e.g. `--library :memory:` for
  /// darktable (GitHub #45). A `%f` among them marks where the paths go.
  final List<String> args;

  /// Whether [other] launches the same thing, whatever it is called.
  bool sameCommand(ExternalEditor other) =>
      other.path == path && listEquals(other.args, args);

  /// Parses a persisted map, or null when it's missing fields / malformed (so a
  /// hand-edited settings file can't crash the list).
  static ExternalEditor? fromJson(Map<String, dynamic> json) {
    final label = json['label'];
    final path = json['path'];
    final args = json['args'] ?? const <String>[];
    if (label is! String || path is! String || label.isEmpty || path.isEmpty) {
      return null;
    }
    if (args is! List || args.any((a) => a is! String)) return null;
    return ExternalEditor(label: label, path: path, args: args.cast<String>());
  }

  /// The persisted form.
  Map<String, dynamic> toJson() => {
    'label': label,
    'path': path,
    if (args.isNotEmpty) 'args': args,
  };

  @override
  bool operator ==(Object other) =>
      other is ExternalEditor && other.label == label && sameCommand(other);

  @override
  int get hashCode => Object.hash(label, path, Object.hashAll(args));
}

/// Splits a typed [command] into the program and its arguments, or null when a
/// quote is left open. Nothing is run through a shell, so `~`, variables and
/// pipes stay literal.
///
/// On [windows] only double quotes group, `""` inside them is a literal quote
/// and a backslash is always literal: it separates folders there. Elsewhere
/// the usual shell quoting applies.
List<String>? parseEditorCommand(String command, {required bool windows}) {
  final words = <String>[];
  final word = StringBuffer();
  var inWord = false;
  String? quote;
  for (var i = 0; i < command.length; i++) {
    final c = command[i];
    final escapes = !windows && quote != "'" && i + 1 < command.length;
    if (escapes && c == r'\') {
      final next = command[++i];
      // Inside double quotes a backslash only escapes these.
      if (quote == '"' && !r'"\$`'.contains(next)) word.write(c);
      word.write(next);
      inWord = true;
    } else if (quote != null) {
      if (c == quote) {
        if (windows && i + 1 < command.length && command[i + 1] == c) {
          word.write(c);
          i++;
        } else {
          quote = null;
        }
      } else {
        word.write(c);
      }
    } else if (c == '"' || (!windows && c == "'")) {
      quote = c;
      inWord = true;
    } else if (c.trim().isEmpty) {
      if (inWord) words.add(word.toString());
      word.clear();
      inWord = false;
    } else {
      word.write(c);
      inWord = true;
    }
  }
  if (quote != null) return null;
  if (inWord) words.add(word.toString());
  return words;
}

/// The inverse of [parseEditorCommand]: [editor]'s program and arguments as
/// one editable line.
String formatEditorCommand(ExternalEditor editor, {required bool windows}) {
  String quoted(String word) {
    if (windows) {
      return word.isEmpty || word.contains(RegExp(r'[\s"]'))
          ? '"${word.replaceAll('"', '""')}"'
          : word;
    }
    if (RegExp(r'^[^\s\x27"\\]+$').hasMatch(word)) return word;
    return "'${word.replaceAll("'", r"'\''")}'";
  }

  return [editor.path, ...editor.args].map(quoted).join(' ');
}

/// Whether [program] is a batch file. Windows runs those through `cmd.exe`
/// even without a shell, which would interpret characters in photo names.
bool isBatchFile(String program) => RegExp(
  r'\.(bat|cmd)[. ]*$',
  caseSensitive: false,
).hasMatch(program);

/// The menu name for [program] when the user gives none.
String editorLabelFor(String program, {required bool windows}) =>
    (windows ? p.windows : p.posix).basenameWithoutExtension(program);
