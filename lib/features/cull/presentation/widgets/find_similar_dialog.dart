import 'dart:async';

import 'package:cullimingo/app/theme/tokens.dart';
import 'package:cullimingo/core/settings/app_settings.dart';
import 'package:cullimingo/features/cull/domain/similarity_sensitivity.dart';
import 'package:cullimingo/l10n/l10n.dart';
import 'package:cullimingo/l10n/l10n_helpers.dart';
import 'package:flutter/material.dart';

/// Asks how aggressively "Find similar photos" should group (`BUILD_PLAN.md`
/// §8) and returns the chosen [SimilaritySensitivity], or null on cancel. The
/// choice is persisted (background) so it pre-selects next time.
Future<SimilaritySensitivity?> showFindSimilarDialog(
  BuildContext context,
) async {
  // Load the remembered choice BEFORE building so a late async load can't reset
  // the user's pick mid-dialog (see the Settings dialog for the same fix).
  final settings = await AppSettings.load();
  final initial = SimilaritySensitivity.fromName(
    settings.similaritySensitivity,
  );
  if (!context.mounted) return null;
  return showDialog<SimilaritySensitivity>(
    context: context,
    builder: (_) => _FindSimilarDialog(initial: initial),
  );
}

class _FindSimilarDialog extends StatefulWidget {
  const _FindSimilarDialog({required this.initial});

  final SimilaritySensitivity initial;

  @override
  State<_FindSimilarDialog> createState() => _FindSimilarDialogState();
}

class _FindSimilarDialogState extends State<_FindSimilarDialog> {
  late SimilaritySensitivity _selected = widget.initial;

  void _run() {
    final chosen = _selected;
    unawaited(
      updateSettings((s) => s.setSimilaritySensitivity(chosen.name)),
    );
    Navigator.of(context).pop(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.moreFindSimilar),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.findSimilarSensitivityLabel,
              style: TextStyle(
                color: context.palette.textSecondary,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final s in SimilaritySensitivity.values)
              _SensitivityRow(
                sensitivity: s,
                selected: _selected == s,
                onTap: () => setState(() => _selected = s),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _run,
          child: Text(l10n.findSimilarConfirmButton),
        ),
      ],
    );
  }
}

class _SensitivityRow extends StatelessWidget {
  const _SensitivityRow({
    required this.sensitivity,
    required this.selected,
    required this.onTap,
  });

  final SimilaritySensitivity sensitivity;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: context.palette.surfaceElevated,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(
              color: selected ? context.palette.accent : context.palette.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 18,
                color: selected
                    ? context.palette.accent
                    : context.palette.textSecondary,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sensitivity.localizedLabel(context.l10n),
                      style: TextStyle(
                        color: context.palette.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sensitivity.localizedBlurb(context.l10n),
                      style: TextStyle(
                        color: context.palette.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
