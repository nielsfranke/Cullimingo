import 'dart:io';

import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/core/files/open_external.dart';
import 'package:cullimingo/features/handoff/domain/external_editor.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:cullimingo/shared/widgets/dialog_kit.dart';
import 'package:cullimingo/shared/widgets/escape.dart';
import 'package:flutter/material.dart';

/// Asks for an editor as a typed command with parameters (GitHub #45), or
/// edits [initial]. Returns null when cancelled. A command already in [others]
/// is refused with a message.
Future<ExternalEditor?> showEditorCommandDialog(
  BuildContext context, {
  ExternalEditor? initial,
  List<ExternalEditor> others = const [],
  bool? windows,
}) => showDialog<ExternalEditor>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _EditorCommandDialog(
    initial: initial,
    others: others,
    windows: windows ?? Platform.isWindows,
  ),
);

class _EditorCommandDialog extends StatefulWidget {
  const _EditorCommandDialog({
    required this.initial,
    required this.others,
    required this.windows,
  });

  final ExternalEditor? initial;
  final List<ExternalEditor> others;
  final bool windows;

  @override
  State<_EditorCommandDialog> createState() => _EditorCommandDialogState();
}

class _EditorCommandDialogState extends State<_EditorCommandDialog> {
  late final TextEditingController _command = TextEditingController(
    text: switch (widget.initial) {
      final editor? => formatEditorCommand(editor, windows: widget.windows),
      null => '',
    },
  );
  late final TextEditingController _name = TextEditingController(
    text: widget.initial?.label ?? '',
  );
  final FocusNode _commandFocus = FocusNode();
  String? _error;

  @override
  void dispose() {
    _command.dispose();
    _name.dispose();
    _commandFocus.dispose();
    super.dispose();
  }

  void _save() {
    final l10n = context.l10n;
    final words = parseEditorCommand(_command.text, windows: widget.windows);
    if (words == null) return _fail(l10n.editorCommandOpenQuote);
    if (words.isEmpty || words.first.trim().isEmpty) {
      return _fail(l10n.editorCommandEmpty);
    }
    final program = words.first;
    if (widget.windows && isBatchFile(program)) {
      return _fail(l10n.editorCommandBatchFile);
    }
    if (words.skip(1).where(isPhotoPlaceholder).length > 1) {
      return _fail(l10n.editorCommandTwoPlaceholders);
    }
    final name = _name.text.trim();
    final fallback = editorLabelFor(program, windows: widget.windows);
    final editor = ExternalEditor(
      label: name.isNotEmpty
          ? name
          : fallback.isNotEmpty
          ? fallback
          : program,
      path: program,
      args: words.sublist(1),
    );
    if (widget.others.any(editor.sameCommand)) {
      return _fail(l10n.editorCommandDuplicate);
    }
    Navigator.of(context).pop(editor);
  }

  void _fail(String message) {
    setState(() => _error = message);
    _commandFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fieldStyle = TextStyle(
      color: context.palette.textPrimary,
      fontSize: 14,
    );
    final errorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      borderSide: BorderSide(color: Theme.of(context).colorScheme.error),
    );
    return EscapeCancelsForm(
      snapshot: () => '${_command.text}\n${_name.text}',
      child: AlertDialog(
        backgroundColor: context.palette.surfaceElevated,
        title: Text(l10n.editorCommandTitle),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  key: const ValueKey('editor-command'),
                  controller: _command,
                  focusNode: _commandFocus,
                  autofocus: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  smartQuotesType: SmartQuotesType.disabled,
                  smartDashesType: SmartDashesType.disabled,
                  decoration:
                      dialogInputDecoration(
                        'darktable --library :memory:',
                      ).copyWith(
                        errorText: _error,
                        errorMaxLines: 3,
                        errorBorder: errorBorder,
                        focusedErrorBorder: errorBorder,
                      ),
                  style: fieldStyle,
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  onSubmitted: (_) => _save(),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  key: const ValueKey('editor-name'),
                  controller: _name,
                  decoration: dialogInputDecoration(l10n.editorCommandNameHint),
                  style: fieldStyle,
                  onSubmitted: (_) => _save(),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.editorCommandNote,
                  style: TextStyle(
                    color: context.palette.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(onPressed: _save, child: Text(l10n.commonSave)),
        ],
      ),
    );
  }
}
