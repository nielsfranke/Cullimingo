import 'dart:async';

import 'package:cullimingo/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Whether the focused text field has an input-method composition in progress
/// (e.g. Japanese or Pinyin). Escape belongs to the input method then.
bool isComposingText() {
  final field = FocusManager.instance.primaryFocus?.context
      ?.findAncestorStateOfType<EditableTextState>();
  final composing = field?.textEditingValue.composing;
  return composing != null && composing.isValid && !composing.isCollapsed;
}

/// Runs [onEscape] when Escape is pressed with the focus inside [child].
///
/// Built on Flutter's own Escape → [DismissIntent] mapping rather than a raw
/// key binding, so an open menu inside [child] still closes first.
class EscapeHandler extends StatelessWidget {
  /// Creates the handler.
  const EscapeHandler({required this.onEscape, required this.child, super.key});

  /// Called on Escape, unless an input-method composition is in progress.
  final VoidCallback onEscape;

  /// The subtree Escape is handled for.
  final Widget child;

  @override
  Widget build(BuildContext context) => Actions(
    actions: {DismissIntent: _EscapeAction(onEscape)},
    child: child,
  );
}

class _EscapeAction extends DismissAction {
  _EscapeAction(this.onEscape);

  final VoidCallback onEscape;

  @override
  bool isEnabled(DismissIntent intent) => !isComposingText();

  @override
  void invoke(DismissIntent intent) => onEscape();
}

/// Makes Escape cancel a form dialog shown with `barrierDismissible: false`
/// (Flutter ignores Escape there). Closes right away while nothing was edited,
/// otherwise asks before discarding (GitHub #41).
class EscapeCancelsForm extends StatefulWidget {
  /// Creates the wrapper around a form dialog.
  const EscapeCancelsForm({
    required this.snapshot,
    required this.child,
    super.key,
  });

  /// Describes the form's current values as a string. Taken once when the
  /// dialog opens and compared on Escape, so typing something and undoing it
  /// doesn't count as an edit.
  final String Function() snapshot;

  /// The dialog.
  final Widget child;

  @override
  State<EscapeCancelsForm> createState() => _EscapeCancelsFormState();
}

class _EscapeCancelsFormState extends State<EscapeCancelsForm> {
  late final String _initial;

  @override
  void initState() {
    super.initState();
    _initial = widget.snapshot();
  }

  Future<void> _cancel() async {
    if (widget.snapshot() != _initial) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(context.l10n.discardChangesTitle),
          content: Text(context.l10n.discardChangesBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(context.l10n.discardChangesDiscard),
            ),
            FilledButton(
              autofocus: true,
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(context.l10n.discardChangesKeepEditing),
            ),
          ],
        ),
      );
      if (discard != true) return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  // The scope takes the focus when no field in the dialog has it (just opened,
  // or after a click beside a field). Without it the focus would sit on the
  // route, above this handler, and Escape would do nothing.
  @override
  Widget build(BuildContext context) => EscapeHandler(
    onEscape: () => unawaited(_cancel()),
    child: FocusScope(autofocus: true, child: widget.child),
  );
}
