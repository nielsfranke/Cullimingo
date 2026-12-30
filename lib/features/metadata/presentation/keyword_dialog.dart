import 'dart:async';

import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/core/db/database.dart';
import 'package:cullimingo/features/cull/presentation/cull_providers.dart';
import 'package:cullimingo/features/filter/presentation/filter_providers.dart';
import 'package:cullimingo/features/metadata/domain/keyword_text.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:cullimingo/shared/widgets/escape.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opens the keyword editor for the current cull target (`dc:subject`, §4):
/// the Space-selection if any, else the focused photo. The text is prefilled
/// from the focused photo and, on save, replaces the keyword list on every
/// target (mirrored to each XMP sidecar). When no target has keywords yet, the
/// list last saved here is offered instead (GitHub #45). A dialog — not an
/// inline field — so its [TextField] gets keyboard focus without fighting the
/// grid's cull keys.
Future<void> showKeywordEditor(BuildContext context, WidgetRef ref) async {
  if (ref.read(filteredPhotosProvider).isEmpty) return;
  final controller = ref.read(cullControllerProvider.notifier);
  // Like every selection action, only the photos the grid shows (GitHub #28).
  final targetIds = controller.visibleMarkTargets;

  // Resolved against the *unfiltered* set: the focused photo may be hidden by
  // the active filter and is still the target then.
  final rows = [
    for (final photo in ref.read(photosProvider).value ?? const <Photo>[])
      if (targetIds.contains(photo.id)) photo,
  ];
  final targets = await controller.withKeywordLevels(rows);
  if (targets.isEmpty || !context.mounted) return;

  // The filter can hide the focused photo while others of its selection show;
  // its keywords say nothing about the photos being edited then.
  final focusedId = ref.read(cullControllerProvider).focusedId;
  final shown =
      targets.where((p) => p.id == focusedId).firstOrNull ?? targets.first;
  final suggest = targets.every((p) => p.keywords.isEmpty);
  final ids = [for (final photo in targets) photo.id];
  final db = ref.read(appDatabaseProvider);

  final result = await showDialog<List<String>>(
    context: context,
    // A form — an outside click must not discard the keywords being typed.
    barrierDismissible: false,
    builder: (_) => _KeywordDialog(
      initial: suggest ? controller.lastKeywords : shown.keywords,
      suggested: suggest && controller.lastKeywords.isNotEmpty,
      count: targets.length,
      // From the database when saving: sidecars can still be loading while
      // this is open, and another tab can come to the front.
      current: () async => {
        for (final photo in await db.photosByIds(ids)) ...photo.keywords,
      },
    ),
  );
  if (result == null) return;

  // Clearing a photo's keywords doesn't forget the suggestion.
  if (result.isNotEmpty) controller.lastKeywords = result;
  await controller.setKeywordsAll(ids, result);
}

class _KeywordDialog extends StatefulWidget {
  const _KeywordDialog({
    required this.initial,
    required this.suggested,
    required this.count,
    required this.current,
  });

  final List<String> initial;

  /// Whether [initial] is the last used list rather than the photo's own.
  final bool suggested;

  /// How many photos the list is saved to.
  final int count;

  /// Every keyword any of those photos has right now.
  final Future<Set<String>> Function() current;

  @override
  State<_KeywordDialog> createState() => _KeywordDialogState();
}

class _KeywordDialogState extends State<_KeywordDialog> {
  late final TextEditingController _text = _controller();
  final FocusNode _focus = FocusNode();
  bool _saving = false;

  TextEditingController _controller() {
    final text = formatKeywords(widget.initial);
    if (!widget.suggested) return TextEditingController(text: text);
    // Selected, so typing replaces the suggestion.
    return TextEditingController.fromValue(
      TextEditingValue(
        text: text,
        selection: TextSelection(baseOffset: 0, extentOffset: text.length),
      ),
    );
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Saves, but asks first when a photo would lose keywords the field never
  /// showed: it only holds one photo's list. Checked again after the question,
  /// so only keywords it named are removed.
  Future<void> _save() async {
    if (_saving) return;
    _saving = true;
    try {
      final keywords = parseKeywords(_text.text);
      final known = {
        ...keywords,
        if (!widget.suggested) ...widget.initial,
      };
      while (true) {
        final lost = (await widget.current()).difference(known);
        // Cancelled meanwhile: the dialog stays mounted while it fades out,
        // and popping again would close the page below.
        if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
        if (lost.isEmpty) break;
        if (!await _confirmLoss(lost)) {
          if (mounted) _focus.requestFocus();
          return;
        }
        known.addAll(lost);
      }
      if (mounted) Navigator.of(context).pop(keywords);
    } finally {
      _saving = false;
    }
  }

  Future<bool> _confirmLoss(Set<String> lost) async {
    final l10n = context.l10n;
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.keywordsReplaceTitle),
        content: SizedBox(
          width: 360,
          // Every keyword stays readable, however long the list is.
          child: Scrollbar(
            thumbVisibility: true,
            child: SingleChildScrollView(
              primary: true,
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: Text(
                l10n.keywordsReplaceBody(formatKeywords(lost.toList())),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.keywordsReplaceConfirm),
          ),
          // Focused, so a second Enter can't confirm by accident.
          FilledButton(
            autofocus: true,
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.discardChangesKeepEditing),
          ),
        ],
      ),
    );
    return remove ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final count = widget.count;
    final hintStyle = TextStyle(
      color: context.palette.textSecondary,
      fontSize: 12,
    );
    return EscapeCancelsForm(
      snapshot: () => _text.text,
      child: AlertDialog(
        backgroundColor: context.palette.surfaceElevated,
        title: Text(l10n.keywordsDialogTitle),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _text,
                focusNode: _focus,
                autofocus: true,
                // Grows for long lists; Enter still saves.
                maxLines: 4,
                minLines: 1,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.singleLineFormatter,
                ],
                onSubmitted: (_) => unawaited(_save()),
                decoration: InputDecoration(
                  hintText: l10n.keywordsDialogHint,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (widget.suggested)
                Text(
                  l10n.keywordsLastUsed,
                  style: hintStyle.copyWith(color: context.palette.textPrimary),
                ),
              Text(l10n.keywordsCommaSeparated, style: hintStyle),
              if (count > 1)
                Text(l10n.keywordsAppliesToPhotos(count), style: hintStyle),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => unawaited(_save()),
            child: Text(l10n.commonSave),
          ),
        ],
      ),
    );
  }
}
