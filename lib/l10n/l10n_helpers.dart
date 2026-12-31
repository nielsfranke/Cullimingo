import 'dart:io';

import 'package:cullimingo/core/files/destination_check.dart';
import 'package:cullimingo/core/files/move_to_trash.dart';
import 'package:cullimingo/core/files/verified_copy.dart';
import 'package:cullimingo/core/format/shortcut_labels.dart';
import 'package:cullimingo/core/settings/filmstrip_position.dart';
import 'package:cullimingo/core/settings/performance_preset.dart';
import 'package:cullimingo/core/settings/photo_background.dart';
import 'package:cullimingo/core/update/update_installer.dart';
import 'package:cullimingo/features/cull/domain/cull_shortcuts.dart';
import 'package:cullimingo/features/cull/domain/mark_undo.dart';
import 'package:cullimingo/features/cull/domain/similarity_sensitivity.dart';
import 'package:cullimingo/features/delivery/data/delivery_client.dart';
import 'package:cullimingo/features/delivery/domain/delivery_server.dart';
import 'package:cullimingo/features/filter/domain/photo_sort.dart';
import 'package:cullimingo/features/handoff/data/contactsheet_client.dart';
import 'package:cullimingo/features/handoff/domain/pull_marks.dart';
import 'package:cullimingo/features/library/data/folder_scanner.dart';
import 'package:cullimingo/features/metadata/data/darktable_versions.dart';
import 'package:cullimingo/features/metadata/data/template_file.dart';
import 'package:cullimingo/features/metadata/domain/iptc_core.dart';
import 'package:cullimingo/features/metadata/domain/iptc_template.dart';
import 'package:cullimingo/features/naming/domain/name_element.dart';
import 'package:cullimingo/features/naming/domain/name_preset.dart';
import 'package:cullimingo/l10n/app_localizations.dart';
import 'package:cullimingo/shared/models/cull_marks.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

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

/// Localization helpers for [PhotoBackground].
extension PhotoBackgroundL10n on PhotoBackground {
  /// Neutral shade shown in the settings menu.
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    PhotoBackground.standard => l10n.photoBackgroundStandard,
    PhotoBackground.black => l10n.photoBackgroundBlack,
    PhotoBackground.darkGrey => l10n.photoBackgroundDarkGrey,
    PhotoBackground.middleGrey => l10n.photoBackgroundMiddleGrey,
    PhotoBackground.lightGrey => l10n.photoBackgroundLightGrey,
    PhotoBackground.white => l10n.photoBackgroundWhite,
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
        localizedBytes(l10n, neededBytes),
        localizedBytes(l10n, availableBytes),
      ),
  };
}

/// Platform-native localized label for revealing a file in the OS file manager.
String revealInFileManagerLocalizedLabel(AppLocalizations l10n) {
  if (Platform.isMacOS) return l10n.revealInFinder;
  if (Platform.isWindows) return l10n.showInExplorer;
  return l10n.showInFileManager;
}

/// Localization helpers for [PhotoSortKey].
extension PhotoSortKeyL10n on PhotoSortKey {
  /// Localized sort menu label.
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    PhotoSortKey.captureTime => l10n.sortCaptureTime,
    PhotoSortKey.modificationTime => l10n.sortModificationTime,
    PhotoSortKey.filename => l10n.sortFilename,
    PhotoSortKey.rating => l10n.sortRating,
    PhotoSortKey.colorClass => l10n.sortColorClass,
    PhotoSortKey.camera => l10n.sortCamera,
    PhotoSortKey.lens => l10n.sortLens,
    PhotoSortKey.width => l10n.sortWidth,
    PhotoSortKey.height => l10n.sortHeight,
  };
}

/// Localization helpers for [SimilaritySensitivity].
extension SimilaritySensitivityL10n on SimilaritySensitivity {
  /// Localized short display name.
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    SimilaritySensitivity.strict => l10n.similarityStrictLabel,
    SimilaritySensitivity.balanced => l10n.similarityBalancedLabel,
    SimilaritySensitivity.loose => l10n.similarityLooseLabel,
  };

  /// Localized one-line description.
  String localizedBlurb(AppLocalizations l10n) => switch (this) {
    SimilaritySensitivity.strict => l10n.similarityStrictBlurb,
    SimilaritySensitivity.balanced => l10n.similarityBalancedBlurb,
    SimilaritySensitivity.loose => l10n.similarityLooseBlurb,
  };
}

/// Localization helpers for [CullAction].
extension CullActionL10n on CullAction {
  /// Localized action label for the keyboard shortcuts sheet and editor.
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    CullAction.pick => l10n.cullToolbarPick,
    CullAction.reject => l10n.cullToolbarReject,
    CullAction.clearRating => l10n.shortcutActionClearRating,
    CullAction.rate1 => l10n.cullToolbarRateN(1),
    CullAction.rate2 => l10n.cullToolbarRateN(2),
    CullAction.rate3 => l10n.cullToolbarRateN(3),
    CullAction.rate4 => l10n.cullToolbarRateN(4),
    CullAction.rate5 => l10n.cullToolbarRateN(5),
    CullAction.colorRed => l10n.shortcutActionColorRed,
    CullAction.colorYellow => l10n.shortcutActionColorYellow,
    CullAction.colorGreen => l10n.shortcutActionColorGreen,
    CullAction.colorBlue => l10n.shortcutActionColorBlue,
    CullAction.colorPurple => l10n.shortcutActionColorPurple,
    CullAction.select => l10n.shortcutActionSelect,
    CullAction.loupe => l10n.shortcutActionLoupe,
    CullAction.compare => l10n.shortcutActionCompare,
    CullAction.compareBurst => l10n.shortcutActionCompareBurst,
    CullAction.inspector => l10n.shortcutActionInspector,
    CullAction.keywords => l10n.shortcutActionKeywords,
    CullAction.metadata => l10n.photoCellEditMetadataTooltip,
    CullAction.applyTemplate => l10n.contextMenuApplyTemplate,
    CullAction.rename => l10n.contextMenuRename,
    CullAction.rotateRight => l10n.cullToolbarRotateRight,
    CullAction.rotateLeft => l10n.cullToolbarRotateLeft,
    CullAction.expandBrackets => l10n.contextMenuExpandBrackets,
    CullAction.zoomToggle => l10n.shortcutActionZoomToggle,
    CullAction.toggleHistogram => l10n.shortcutActionToggleHistogram,
    CullAction.toggleClipping => l10n.shortcutActionToggleClipping,
    CullAction.toggleFocusPeaking => l10n.shortcutActionToggleFocusPeaking,
    CullAction.zoomFit => l10n.shortcutActionZoomFit,
    CullAction.zoom50 => l10n.shortcutActionZoom50,
    CullAction.zoom100 => l10n.shortcutActionZoom100,
    CullAction.zoom200 => l10n.shortcutActionZoom200,
    CullAction.cycleFileType => l10n.shortcutActionCycleFileType,
    CullAction.showRawOnly => l10n.shortcutActionShowRawOnly,
    CullAction.showJpegOnly => l10n.shortcutActionShowJpegOnly,
    CullAction.stackBrackets => l10n.shortcutActionStackBrackets,
    CullAction.cyclePhotoBackground => l10n.shortcutActionCyclePhotoBackground,
  };
}

/// [bytes] as a short size in the user's notation: `3.4 MB` in English,
/// `3,4 MB` in German, `3,4 Mo` in French.
String localizedBytes(AppLocalizations l10n, int bytes) {
  final text = formatBytes(bytes, unit: l10n.byteUnit);
  return l10n.localeName.startsWith('en') ? text : text.replaceFirst('.', ',');
}

/// [modShortcut] with the key names of the user's language: `Strg+Umschalt+Z`
/// in German, `Ctrl+Maj+Z` in French. macOS keeps its glyphs.
String localizedShortcut(
  AppLocalizations l10n,
  String key, {
  bool shift = false,
}) {
  final name = switch (key) {
    'Backspace' => l10n.shortcutKeyBackspace,
    'Enter' => l10n.shortcutKeyEnter,
    'PgUp' => l10n.shortcutKeyPageUp,
    'PgDn' => l10n.shortcutKeyPageDown,
    _ => key,
  };
  if (defaultTargetPlatform == TargetPlatform.macOS) {
    return modShortcut(key == 'Backspace' ? key : name, shift: shift);
  }
  return '${l10n.shortcutKeyCtrl}+'
      '${shift ? '${l10n.shortcutKeyShift}+' : ''}$name';
}

/// [modKeyName] in the user's language.
String localizedModKeyName(AppLocalizations l10n) =>
    defaultTargetPlatform == TargetPlatform.macOS
    ? modKeyName
    : l10n.shortcutKeyCtrl;

/// Localized display label for a [LogicalKeyboardKey] in the shortcuts UI.
String localizedKeyDisplayLabel(
  AppLocalizations l10n,
  LogicalKeyboardKey key,
) {
  if (key == LogicalKeyboardKey.space) return l10n.shortcutKeySpace;
  if (key == LogicalKeyboardKey.backspace) return l10n.shortcutKeyBackspace;
  if (key == LogicalKeyboardKey.delete) return l10n.shortcutKeyDelete;
  if (key == LogicalKeyboardKey.enter) return l10n.shortcutKeyEnter;
  if (key == LogicalKeyboardKey.tab) return l10n.shortcutKeyTab;
  if (key == LogicalKeyboardKey.home) return l10n.shortcutKeyHome;
  if (key == LogicalKeyboardKey.end) return l10n.shortcutKeyEnd;
  if (key == LogicalKeyboardKey.pageUp) return l10n.shortcutKeyPageUp;
  if (key == LogicalKeyboardKey.pageDown) return l10n.shortcutKeyPageDown;
  return keyDisplayLabel(key);
}

/// Localization helpers for [CullUndoEntry].
extension CullUndoEntryL10n on CullUndoEntry {
  /// Localized notice after undoing this entry.
  String localizedUndid(AppLocalizations l10n) => switch (this) {
    RatingUndoEntry() => l10n.noticeUndidRating(photoCount),
    FlagUndoEntry() => l10n.noticeUndidFlag(photoCount),
    ColorUndoEntry() => l10n.noticeUndidColorLabel(photoCount),
    RotationUndoEntry() => l10n.noticeUndidRotation(photoCount),
    StackUndoEntry(:final stacking) =>
      stacking
          ? l10n.noticeUndidStack(photoCount)
          : l10n.noticeUndidUnstack(photoCount),
  };

  /// Localized notice after redoing this entry.
  String localizedRedid(AppLocalizations l10n) => switch (this) {
    RatingUndoEntry() => l10n.noticeRedidRating(photoCount),
    FlagUndoEntry() => l10n.noticeRedidFlag(photoCount),
    ColorUndoEntry() => l10n.noticeRedidColorLabel(photoCount),
    RotationUndoEntry() => l10n.noticeRedidRotation(photoCount),
    StackUndoEntry(:final stacking) =>
      stacking
          ? l10n.noticeRedidStack(photoCount)
          : l10n.noticeRedidUnstack(photoCount),
  };
}

/// Translates the background-job verb token stored in `JobProgress.verb`.
String localizedJobVerb(AppLocalizations l10n, String verb) => switch (verb) {
  'Exporting' => l10n.jobVerbExporting,
  'Uploading' => l10n.jobVerbUploading,
  'Preparing' => l10n.jobVerbPreparing,
  'Rendering' => l10n.jobVerbRendering,
  'Pulling' => l10n.jobVerbPulling,
  'Applying' => l10n.jobVerbApplying,
  'Finding similar' => l10n.jobVerbFindingSimilar,
  'Copying' => l10n.jobVerbCopying,
  'Moving' => l10n.jobVerbMoving,
  _ => verb,
};

/// Localized EXIF orientation label (1–8), or null for out-of-range values.
String? localizedOrientation(AppLocalizations l10n, int orientation) =>
    switch (orientation) {
      1 => l10n.orientationNormal,
      2 => l10n.orientationMirrored,
      3 => l10n.orientationRotated180,
      4 => l10n.orientationMirrored180,
      5 => l10n.orientationMirrored90Ccw,
      6 => l10n.orientationRotated90Cw,
      7 => l10n.orientationMirrored90Cw,
      8 => l10n.orientationRotated90Ccw,
      _ => null,
    };

/// Localization helpers for [IptcFieldGroup].
extension IptcFieldGroupL10n on IptcFieldGroup {
  /// Localized section title.
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    IptcFieldGroup.description => l10n.iptcGroupDescription,
    IptcFieldGroup.location => l10n.iptcGroupLocation,
    IptcFieldGroup.credit => l10n.iptcGroupCredit,
    IptcFieldGroup.status => l10n.iptcGroupStatus,
    IptcFieldGroup.releases => l10n.iptcGroupReleases,
    IptcFieldGroup.ai => l10n.iptcGroupAi,
  };
}

/// Localization helpers for [IptcField].
extension IptcFieldL10n on IptcField {
  /// Localized human-readable IPTC field label.
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    IptcField.caption => l10n.iptcFieldCaption,
    IptcField.headline => l10n.iptcFieldHeadline,
    IptcField.dateCreated => l10n.iptcFieldDateCreated,
    IptcField.title => l10n.iptcFieldTitle,
    IptcField.altText => l10n.iptcFieldAltText,
    IptcField.subjectCodes => l10n.iptcFieldSubjectCodes,
    IptcField.descriptionWriters => l10n.iptcFieldDescriptionWriters,
    IptcField.personsShown => l10n.iptcFieldPersonsShown,
    IptcField.featuredOrgName => l10n.iptcFieldFeaturedOrgName,
    IptcField.featuredOrgCode => l10n.iptcFieldFeaturedOrgCode,
    IptcField.intellectualGenre => l10n.iptcFieldIntellectualGenre,
    IptcField.iptcScene => l10n.iptcFieldIptcScene,
    IptcField.event => l10n.iptcFieldEvent,
    IptcField.location => l10n.iptcFieldLocation,
    IptcField.city => l10n.iptcFieldCity,
    IptcField.state => l10n.iptcFieldState,
    IptcField.country => l10n.iptcFieldCountry,
    IptcField.countryCode => l10n.iptcFieldCountryCode,
    IptcField.worldRegion => l10n.iptcFieldWorldRegion,
    IptcField.locationId => l10n.iptcFieldLocationId,
    IptcField.creator => l10n.iptcFieldCreator,
    IptcField.authorTitle => l10n.iptcFieldAuthorTitle,
    IptcField.creatorEmail => l10n.iptcFieldCreatorEmail,
    IptcField.creatorWebsite => l10n.iptcFieldCreatorWebsite,
    IptcField.creatorAddress => l10n.iptcFieldCreatorAddress,
    IptcField.creatorCity => l10n.iptcFieldCreatorCity,
    IptcField.creatorRegion => l10n.iptcFieldCreatorRegion,
    IptcField.creatorPostalCode => l10n.iptcFieldCreatorPostalCode,
    IptcField.creatorCountry => l10n.iptcFieldCreatorCountry,
    IptcField.creatorPhone => l10n.iptcFieldCreatorPhone,
    IptcField.credit => l10n.iptcFieldCredit,
    IptcField.source => l10n.iptcFieldSource,
    IptcField.copyright => l10n.iptcFieldCopyright,
    IptcField.copyrightStatus => l10n.iptcFieldCopyrightStatus,
    IptcField.usageTerms => l10n.iptcFieldUsageTerms,
    IptcField.webStatement => l10n.iptcFieldWebStatement,
    IptcField.instructions => l10n.iptcFieldInstructions,
    IptcField.jobId => l10n.iptcFieldJobId,
    IptcField.imageSupplierName => l10n.iptcFieldImageSupplierName,
    IptcField.imageSupplierId => l10n.iptcFieldImageSupplierId,
    IptcField.imageSupplierImageId => l10n.iptcFieldImageSupplierImageId,
    IptcField.category => l10n.iptcFieldCategory,
    IptcField.supplementalCategories => l10n.iptcFieldSupplementalCategories,
    IptcField.urgency => l10n.iptcFieldUrgency,
    IptcField.editStatus => l10n.iptcFieldEditStatus,
    IptcField.digImageGuid => l10n.iptcFieldDigImageGuid,
    IptcField.modelReleaseStatus => l10n.iptcFieldModelReleaseStatus,
    IptcField.modelReleaseIds => l10n.iptcFieldModelReleaseIds,
    IptcField.propertyReleaseStatus => l10n.iptcFieldPropertyReleaseStatus,
    IptcField.propertyReleaseIds => l10n.iptcFieldPropertyReleaseIds,
    IptcField.additionalModelInfo => l10n.iptcFieldAdditionalModelInfo,
    IptcField.modelAge => l10n.iptcFieldModelAge,
    IptcField.minorModelAgeDisclosure => l10n.iptcFieldMinorModelAgeDisclosure,
    IptcField.digitalSourceType => l10n.iptcFieldDigitalSourceType,
    IptcField.aiSystemUsed => l10n.iptcFieldAiSystemUsed,
    IptcField.aiSystemVersion => l10n.iptcFieldAiSystemVersion,
    IptcField.aiPromptInfo => l10n.iptcFieldAiPromptInfo,
    IptcField.aiPromptWriter => l10n.iptcFieldAiPromptWriter,
  };
}

/// Localization helpers for built-in [NamePreset] display names (their `name`
/// field stays the stable storage key).
extension NamePresetL10n on NamePreset {
  /// Display name in the preset dropdown (user presets keep their own name).
  String localizedDisplayName(AppLocalizations l10n) {
    if (!builtIn) return name;
    return switch (name) {
      'Keep filenames' => l10n.namePresetKeepFilenames,
      'Year / date_shoot / name' => l10n.namePresetYearDateShoot,
      'Year / month / name' => l10n.namePresetYearMonth,
      'Timestamped' => l10n.namePresetTimestamped,
      _ => name,
    };
  }
}

/// Localized heading for a `paletteGroups` group in `NameBuilder`.
String localizedNameGroupTitle(AppLocalizations l10n, String title) =>
    switch (title) {
      'Job' => l10n.nameBuilderGroupJob,
      'Date & time' => l10n.nameBuilderGroupDateTime,
      'File' => l10n.nameBuilderGroupFile,
      _ => title,
    };

/// [tokenDisplayLabels] in the user's language, for the naming fields and the
/// element palette. Month and weekday examples stay English, because that is
/// what lands in the filename.
Map<String, String> localizedTokenLabels(AppLocalizations l10n) => {
  'shoot': l10n.nameElementJobName,
  'origname': l10n.nameElementOriginalFilename,
  'originalcounter': l10n.nameElementOriginalCounter,
  'camera': l10n.nameElementCamera,
  'serial': l10n.nameElementCameraSerial,
  'shuttercount': l10n.nameElementShutterCount,
  'seq': l10n.nameElementCounter,
  for (final w in counterWidths) 'seq:$w': '${l10n.nameElementCounter} $w',
  for (final f in dateFormats) 'date:${f.key}': _dateFormatLabel(l10n, f),
};

String _dateFormatLabel(
  AppLocalizations l10n,
  ({String key, String label}) format,
) {
  final name = switch (format.key) {
    'iso' || 'dmyDots' || 'dmyDotsShort' || 'compact' => l10n.nameElementDate,
    'yearMonth' => l10n.nameElementYearMonth,
    'year' => l10n.nameElementYear,
    'monthNumber' => l10n.nameElementMonthNumber,
    'monthName' || 'monthNameFull' => l10n.nameElementMonth,
    'weekday' || 'weekdayFull' => l10n.nameElementWeekday,
    'time' || 'timeHM' => l10n.nameElementTime,
    _ => null, // an example alone, e.g. `Jul 02 2026`
  };
  final example = format.label.indexOf(' (');
  return name == null || example < 0
      ? format.label
      : '$name${format.label.substring(example)}';
}

/// Localized palette button for [element].
String localizedNameElement(AppLocalizations l10n, NameElement element) =>
    switch (element.option) {
      NameOption.counter => l10n.nameElementCounter,
      NameOption.date => l10n.nameElementDateTime,
      NameOption.none =>
        localizedTokenLabels(l10n)[element.token] ?? element.label,
    };

/// Localization helpers for [PullFilter].
extension PullFilterL10n on PullFilter {
  /// Localized menu label in the ContactSheet pull filter dropdown.
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    PullFilter.all => l10n.csPullFilterAll,
    PullFilter.liked => l10n.csPullFilterLiked,
    PullFilter.rated => l10n.csPullFilterRated,
    PullFilter.red => l10n.colorLabelRed,
    PullFilter.yellow => l10n.colorLabelYellow,
    PullFilter.green => l10n.colorLabelGreen,
    PullFilter.blue => l10n.colorLabelBlue,
  };
}

/// Localization helpers for [ContactSheetException].
extension ContactSheetExceptionL10n on ContactSheetException {
  /// Localized error text for UI notices and dialogs.
  String localizedMessage(AppLocalizations l10n) => switch (detail) {
    ContactSheetUnreachable(:final error) => l10n.csErrorUnreachable(error),
    ContactSheetNotAuthorised() => l10n.csErrorNotAuthorised,
    ContactSheetNotFound() => l10n.csErrorNotFound,
    ContactSheetServerStatus(:final statusCode) => l10n.csErrorServerStatus(
      statusCode,
    ),
    ContactSheetParentGone() => l10n.csErrorParentGone,
    ContactSheetAmbiguousName(:final count, :final name) =>
      l10n.csErrorAmbiguousName(count, name),
    ContactSheetNoGallery() => l10n.csErrorNoGallery,
    ContactSheetNothingRendered() => l10n.csErrorNothingRendered,
    ContactSheetNoFolderOpen() => l10n.csErrorNoFolderOpen,
    null => message,
  };
}

/// Localization helpers for [DeliveryProtocol].
extension DeliveryProtocolL10n on DeliveryProtocol {
  /// Localized dropdown label.
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    DeliveryProtocol.ftp => 'FTP',
    DeliveryProtocol.ftps => l10n.deliveryProtocolFtps,
    DeliveryProtocol.sftp => 'SFTP',
  };
}

/// Localization helpers for [DarktableEdit].
extension DarktableEditL10n on DarktableEdit {
  /// Localized edit-status description.
  String localizedStatus(AppLocalizations l10n) => switch (this) {
    DarktableEdit.none => l10n.darktableStatusNoEdits,
    DarktableEdit.edited => l10n.darktableStatusEdited,
    DarktableEdit.unknown => l10n.darktableStatusUnknown,
  };
}

/// Localization helpers for [TextApplyMode].
extension TextApplyModeL10n on TextApplyMode {
  /// Localized merge-mode picker label.
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    TextApplyMode.replace => l10n.iptcTextModeReplace,
    TextApplyMode.prefix => l10n.iptcTextModePrefix,
    TextApplyMode.append => l10n.iptcTextModeAppend,
  };
}

/// Localization helpers for [KeywordApplyMode].
extension KeywordApplyModeL10n on KeywordApplyMode {
  /// Localized keyword merge-mode picker label.
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    KeywordApplyMode.replace => l10n.iptcTextModeReplace,
    KeywordApplyMode.append => l10n.iptcKeywordModeAdd,
  };
}

/// Localization helpers for [TemplateFileException].
extension TemplateFileExceptionL10n on TemplateFileException {
  /// Localized error text for XMP template file errors.
  String localizedMessage(AppLocalizations l10n) => switch (kind) {
    TemplateFileErrorKind.openFailed => l10n.templateFileErrorOpenFailed,
    TemplateFileErrorKind.notXmpTemplate => l10n.templateFileErrorNotXmp,
    TemplateFileErrorKind.emptyTemplate => l10n.templateFileErrorEmpty,
    TemplateFileErrorKind.writeFailed => l10n.templateFileErrorWriteFailed,
    null => message,
  };
}

/// Localized column headers for the IPTC Locations shown table.
List<String> iptcLocationColumns(AppLocalizations l10n) => [
  l10n.iptcColSublocation,
  l10n.iptcColCity,
  l10n.iptcColState,
  l10n.iptcColCountry,
  l10n.iptcColIso,
  l10n.iptcColWorldRegion,
  l10n.iptcColLocationId,
];

/// Localized column headers for the IPTC Artwork or object table.
List<String> iptcArtworkColumns(AppLocalizations l10n) => [
  l10n.iptcColTitle,
  l10n.iptcColCreator,
  l10n.iptcColSource,
  l10n.iptcColCopyright,
];

/// Localized column headers for PLUS Image creators / Copyright owners tables.
List<String> iptcEntityColumns(AppLocalizations l10n) => [
  l10n.iptcColName,
  l10n.iptcColIdentifier,
];

/// Localized column headers for the PLUS Licensors table.
List<String> iptcLicensorColumns(AppLocalizations l10n) => [
  l10n.iptcColName,
  l10n.iptcColId,
  l10n.iptcColPhone,
  l10n.iptcColEmail,
  l10n.iptcColUrl,
];

/// Localized column headers for the IPTC Registry entries table.
List<String> iptcRegistryColumns(AppLocalizations l10n) => [
  l10n.iptcColItemId,
  l10n.iptcColOrgId,
];

/// Localization helpers for [CopyResult].
extension CopyResultL10n on CopyResult {
  /// Why the copy didn't happen; a raw OS error stays as the OS worded it.
  String localizedReason(AppLocalizations l10n) {
    final path = issuePath ?? '';
    return switch (issue) {
      CopyIssue.sourceMissing => l10n.copyIssueSourceMissing,
      CopyIssue.sourceBusy => l10n.copyIssueSourceBusy,
      CopyIssue.notPlainFile => l10n.copyIssueNotPlainFile(path),
      CopyIssue.differs => l10n.copyIssueDiffers(path),
      CopyIssue.hashMismatch => l10n.copyIssueHashMismatch(path),
      CopyIssue.sourceChanged => l10n.copyIssueSourceChanged,
      CopyIssue.appeared => l10n.copyIssueAppeared(path),
      CopyIssue.driveGone => l10n.copyIssueDriveGone(path),
      CopyIssue.stalled => l10n.copyIssueStalled,
      CopyIssue.abandoned => l10n.copyIssueAbandoned,
      CopyIssue.stopped => l10n.copyIssueStopped,
      CopyIssue.darktableClash => l10n.copyIssueDarktableClash(path),
      null => message ?? outcome.name,
    };
  }
}

/// Localization helpers for [ScanProblem].
extension ScanProblemL10n on ScanProblem {
  /// Why the entry couldn't be read; an OS error stays as the OS worded it.
  String localizedReason(AppLocalizations l10n) => switch (kind) {
    ScanProblemKind.stalled => l10n.scanProblemStalled,
    ScanProblemKind.empty => l10n.scanProblemEmpty,
    null => reason,
  };
}

/// Localization helpers for [TrashResult].
extension TrashResultL10n on TrashResult {
  /// The run-level problem, or null when there was none.
  String? localizedError(AppLocalizations l10n) => switch (missingTool) {
    null => error,
    'gio' => l10n.trashErrorGioMissing,
    final tool => l10n.trashErrorToolFailed(tool, toolError ?? ''),
  };
}

/// Localization helpers for [DeliveryException].
extension DeliveryExceptionL10n on DeliveryException {
  /// Localized error text for the delivery notice and the connection test.
  String localizedMessage(AppLocalizations l10n) {
    final issue = this.issue;
    if (issue == null) return message;
    final DeliveryIssue(:host, :target) = issue;
    final cause = issue.cause ?? '';
    return switch (issue.kind) {
      DeliveryIssueKind.connect => l10n.deliveryErrorConnect(target, cause),
      DeliveryIssueKind.tls => l10n.deliveryErrorTls(host, cause),
      DeliveryIssueKind.login => l10n.deliveryErrorLogin(host),
      DeliveryIssueKind.refused => l10n.deliveryErrorRefused(host, target),
      DeliveryIssueKind.createFolder => l10n.deliveryErrorCreateFolder(
        target,
        host,
      ),
      DeliveryIssueKind.upload => l10n.deliveryErrorUpload(target, host, cause),
      DeliveryIssueKind.keyFile => l10n.deliveryErrorKeyFile(target, cause),
      DeliveryIssueKind.connectionLost => l10n.deliveryErrorConnectionLost(
        host,
      ),
      DeliveryIssueKind.timeout => l10n.deliveryErrorTimeout(host),
    };
  }
}
