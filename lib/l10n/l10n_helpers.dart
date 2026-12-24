import 'package:cullimingo/core/files/destination_check.dart';
import 'package:cullimingo/core/settings/filmstrip_position.dart';
import 'package:cullimingo/core/settings/performance_preset.dart';
import 'package:cullimingo/core/update/update_installer.dart';
import 'package:cullimingo/l10n/app_localizations.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';

/// Localization helpers for [ColorLabel].
extension ColorLabelL10n on ColorLabel {
  /// Localized display name for tooltips, filters, and overlays.
  String localizedName(AppLocalizations l10n) => switch (this) {
    ColorLabel.none => l10n.colorLabelNone,
    ColorLabel.red => l10n.colorLabelRed,
    ColorLabel.yellow => l10n.colorLabelYellow,
    ColorLabel.green => l10n.colorLabelGreen,
    ColorLabel.blue => l10n.colorLabelBlue,
    ColorLabel.purple => l10n.colorLabelPurple,
  };
}

/// Localization helpers for [FilmstripPosition].
extension FilmstripPositionL10n on FilmstripPosition {
  /// Localized display label for the Settings dropdown.
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    FilmstripPosition.bottom => l10n.filmstripPositionBottom,
    FilmstripPosition.left => l10n.filmstripPositionLeft,
    FilmstripPosition.right => l10n.filmstripPositionRight,
  };
}

/// Localization helpers for [PerformancePreset].
extension PerformancePresetL10n on PerformancePreset {
  /// Localized short display name.
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    PerformancePreset.lean => l10n.perfPresetLeanLabel,
    PerformancePreset.balanced => l10n.perfPresetBalancedLabel,
    PerformancePreset.max => l10n.perfPresetMaxLabel,
  };

  /// Localized one-line description.
  String localizedBlurb(AppLocalizations l10n) => switch (this) {
    PerformancePreset.lean => l10n.perfPresetLeanBlurb,
    PerformancePreset.balanced => l10n.perfPresetBalancedBlurb,
    PerformancePreset.max => l10n.perfPresetMaxBlurb,
  };
}

/// Localization helpers for [UpdateFailure].
extension UpdateFailureL10n on UpdateFailure {
  /// Localized user-facing error sentence.
  String localizedMessage(AppLocalizations l10n) => switch (this) {
    UpdateFailure.network => l10n.updateFailureNetwork,
    UpdateFailure.manifest => l10n.updateFailureManifest,
    UpdateFailure.noPackage => l10n.updateFailureNoPackage,
    UpdateFailure.signature => l10n.updateFailureSignature,
    UpdateFailure.disk => l10n.updateFailureDisk,
    UpdateFailure.permission => l10n.updateFailurePermission,
  };
}

/// Localization helpers for [DestinationCheck].
extension DestinationCheckL10n on DestinationCheck {
  /// Localized problem lines, falling back to [problems] when only plain
  /// strings were provided (e.g. in tests).
  List<String> localizedProblems(AppLocalizations l10n) {
    if (issues.isEmpty) return problems;
    return [for (final issue in issues) issue.localizedMessage(l10n)];
  }
}

/// Localization helpers for [DestinationProblem].
extension DestinationProblemL10n on DestinationProblem {
  /// Localized user-facing problem line.
  String localizedMessage(AppLocalizations l10n) => switch (this) {
    DestinationNotResponding() => l10n.destCheckNotResponding,
    DestinationDriveDisconnectedRechoose(
      :final folderName,
      :final mountPoint,
    ) =>
      l10n.destCheckDriveDisconnectedRechoose(folderName, mountPoint),
    DestinationDriveDisconnectedRetry(:final folderName, :final mountPoint) =>
      l10n.destCheckDriveDisconnectedRetry(folderName, mountPoint),
    DestinationFolderNotFound(:final folderName, :final fullPath) =>
      l10n.destCheckFolderNotFound(folderName, fullPath),
    DestinationNotEnoughSpace(
      :final mountPoint,
      :final neededBytes,
      :final availableBytes,
    ) =>
      l10n.destCheckNotEnoughSpace(
        mountPoint,
        formatBytes(neededBytes),
        formatBytes(availableBytes),
      ),
  };
}
