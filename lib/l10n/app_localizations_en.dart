// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Cullimingo';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonApply => 'Apply';

  @override
  String get commonOk => 'OK';

  @override
  String get commonClose => 'Close';

  @override
  String get commonChooseEllipsis => 'Choose…';

  @override
  String get commonRemove => 'Remove';

  @override
  String get commonAdd => 'Add';

  @override
  String get filePickerApplications => 'Applications';

  @override
  String get filePickerPrograms => 'Programs';

  @override
  String get promptNameDefaultHint => 'Customer / assignment name';

  @override
  String get discardChangesTitle => 'Discard changes?';

  @override
  String get discardChangesBody => 'Your changes have not been saved.';

  @override
  String get discardChangesDiscard => 'Discard';

  @override
  String get discardChangesKeepEditing => 'Keep editing';

  @override
  String get copyFilePathTooltip => 'Copy file path';

  @override
  String get colorLabelNone => 'None';

  @override
  String get colorLabelRed => 'Red';

  @override
  String get colorLabelYellow => 'Yellow';

  @override
  String get colorLabelGreen => 'Green';

  @override
  String get colorLabelBlue => 'Blue';

  @override
  String get colorLabelPurple => 'Purple';

  @override
  String get filmstripPositionBottom => 'Bottom';

  @override
  String get filmstripPositionLeft => 'Left';

  @override
  String get filmstripPositionRight => 'Right';

  @override
  String get perfPresetLeanLabel => 'Lean';

  @override
  String get perfPresetLeanBlurb => 'Lighter on memory, less sharp thumbnails';

  @override
  String get perfPresetBalancedLabel => 'Balanced';

  @override
  String get perfPresetBalancedBlurb =>
      'Sharp thumbnails, memory scaled to RAM';

  @override
  String get perfPresetMaxLabel => 'Max';

  @override
  String get perfPresetMaxBlurb =>
      'Keeps the most resident — fastest scroll-back';

  @override
  String get perfPresetRecommended => 'Recommended';

  @override
  String perfPresetDetails(String blurb, int thumbPx, int ramMb) {
    return '$blurb  ·  ${thumbPx}px · ${ramMb}MB';
  }

  @override
  String get updateFailureNetwork =>
      'The update could not be downloaded — check the connection.';

  @override
  String get updateFailureManifest => 'The release has no update information.';

  @override
  String get updateFailureNoPackage =>
      'The release has no update package for this installation.';

  @override
  String get updateFailureSignature =>
      'The downloaded update failed its signature check — not installed.';

  @override
  String get updateFailureDisk =>
      'The update could not be saved — is the disk full?';

  @override
  String get updateFailurePermission =>
      'Cullimingo is not allowed to replace itself in its folder.';

  @override
  String get destCheckNotResponding =>
      'The destination isn\'t responding (drive disconnected or network share hung?).';

  @override
  String destCheckDriveDisconnectedRechoose(
    String folderName,
    String mountPoint,
  ) {
    return '$folderName: its drive isn\'t connected (expected at $mountPoint). Connect it — or choose the folder again if it moved.';
  }

  @override
  String destCheckDriveDisconnectedRetry(String folderName, String mountPoint) {
    return '$folderName: its drive isn\'t connected (expected at $mountPoint). Connect it and try again.';
  }

  @override
  String destCheckFolderNotFound(String folderName, String fullPath) {
    return '$folderName: folder not found ($fullPath). Is its drive connected?';
  }

  @override
  String destCheckNotEnoughSpace(
    String mountPoint,
    String needed,
    String available,
  ) {
    return 'Not enough space on $mountPoint: needs $needed, $available free.';
  }

  @override
  String get logsScreenTitle => 'Cullimingo Logs';

  @override
  String get aboutLegalese => 'Open-source · github.com/nielsfranke/Cullimingo';

  @override
  String get aboutDescription =>
      'A fast, cross-platform photo culling app. Ingest, cull, filter, export, hand off — speed is the product.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsTabGeneral => 'General';

  @override
  String get settingsTabMetadata => 'Metadata';

  @override
  String get settingsTabDelivery => 'Delivery';

  @override
  String get settingsTabAi => 'AI access';

  @override
  String get settingsTabAbout => 'About';

  @override
  String get settingsSectionPerformance => 'Performance';

  @override
  String get settingsPerformanceRestartNote =>
      'Applies the next time you start Cullimingo.';

  @override
  String get settingsSectionInterface => 'Interface';

  @override
  String get settingsLanguageLabel => 'Language';

  @override
  String get settingsLanguageSystem => 'System';

  @override
  String get settingsShowTooltips => 'Show button tooltips';

  @override
  String get settingsAutoAdvance =>
      'Auto-advance to the next photo after rating or flagging';

  @override
  String get settingsMarkConfirmation =>
      'Flash a confirmation over the loupe when you mark a photo';

  @override
  String get settingsLoupeFilmstripPosition => 'Loupe filmstrip position';

  @override
  String get settingsSectionRawJpegPairs => 'RAW+JPEG pairs';

  @override
  String get settingsPropagateMarksToPair =>
      'Apply ratings, flags and colours to both files of a pair';

  @override
  String get settingsSectionJpegMetadata => 'JPEG metadata';

  @override
  String get settingsEmbedXmpInJpeg =>
      'Also write ratings, labels and keywords into JPEG files (for Lightroom Classic)';

  @override
  String get settingsEmbedXmpInJpegNote =>
      'Lightroom Classic ignores .xmp sidecars for JPEGs. With this on, Cullimingo also updates the XMP inside each JPEG you mark. The image data is never re-compressed, and the sidecar is still written.';

  @override
  String get settingsSectionDarktable => 'darktable';

  @override
  String get settingsDarktableSidecars =>
      'Write sidecars the way darktable reads them';

  @override
  String get settingsDarktableSidecarsNote =>
      'Marks go to IMG_0001.CR2.xmp instead of IMG_0001.xmp, a reject is saved as rating -1 and colour labels as darktable labels. darktable reads sidecars when it imports a folder, so cull first, then import (or turn on \"look for updated XMP files on startup\" in darktable). Lightroom and Capture One will no longer see new marks on RAW files.';

  @override
  String get settingsSectionExposureBrackets => 'Exposure brackets';

  @override
  String get settingsPropagateMarksToStack =>
      'Apply ratings, flags and colours to the whole bracket';

  @override
  String get settingsAutoExpandBrackets =>
      'Expand pulled-in client picks (Find / ContactSheet) to their brackets automatically';

  @override
  String get settingsSectionIngest => 'Ingest';

  @override
  String get settingsAutoOpenImportOnCard =>
      'Open Import automatically when a memory card is inserted';

  @override
  String get settingsSectionStartup => 'Startup';

  @override
  String get settingsReopenLastFolders => 'Reopen last folders on startup';

  @override
  String get settingsCheckForUpdates => 'Check for updates on startup';

  @override
  String get settingsSectionCache => 'Cache';

  @override
  String get settingsClearCache => 'Clear thumbnail cache';

  @override
  String get settingsCacheCleared => 'Thumbnail cache cleared';

  @override
  String get settingsSectionMetadataTemplates => 'Metadata templates';

  @override
  String settingsMetadataTemplatesNote(String exampleVars) {
    return 'Caption, credit, location… to stamp onto photos, saved as named templates you can switch per customer or assignment. Use $exampleVars… variables and =code= replacements; the active template applies with the ⋮ menu, T, or automatically on ingest.';
  }

  @override
  String get settingsNoSavedTemplates => 'No saved templates';

  @override
  String get settingsNewTemplate => 'New template';

  @override
  String get settingsRenameTemplate => 'Rename template';

  @override
  String get settingsDeleteTemplate => 'Delete template';

  @override
  String get settingsSetUpTemplate => 'Set up template…';

  @override
  String settingsEditTemplateWithCount(String name, int count) {
    return 'Edit \"$name\" ($count fields)…';
  }

  @override
  String get settingsCodeReplacements => 'Code replacements…';

  @override
  String settingsCodeReplacementsCount(int count) {
    return 'Code replacements ($count)…';
  }

  @override
  String get settingsHotCodes => 'Hot codes…';

  @override
  String settingsHotCodesCount(int count) {
    return 'Hot codes ($count)…';
  }

  @override
  String get settingsApplyTemplateOnIngest =>
      'Apply to photos as they are ingested';

  @override
  String get settingsSectionContactSheet => 'ContactSheet';

  @override
  String get settingsContactSheetUrlHint => 'https://contactsheet.example.com';

  @override
  String get settingsContactSheetTokenHint => 'Access token (cs_pat_…)';

  @override
  String get settingsSectionSendToEditors => 'Send to editors';

  @override
  String settingsSendToEditorsNote(String shortcut) {
    return 'Hand the selected photos to another app from the right-click menu; the first editor is $shortcut.';
  }

  @override
  String get settingsAddEditor => 'Add editor…';

  @override
  String get settingsAddStoreApp => 'Add Store app…';

  @override
  String get settingsAddStoreAppTitle => 'Add Store app';

  @override
  String get settingsNoStoreAppsFound =>
      'No Store apps with a command-line alias found.';

  @override
  String get settingsSectionDeliveryServers => 'Delivery servers';

  @override
  String get settingsDeliveryServersNote =>
      'FTP/FTPS/SFTP destinations the export dialog can upload to (wire/agency delivery). Passwords are stored in the system keychain, not in the settings file.';

  @override
  String get settingsEditServer => 'Edit server';

  @override
  String get settingsRemoveServer => 'Remove server';

  @override
  String get settingsAddServer => 'Add server…';

  @override
  String settingsVersionLine(String version) {
    return 'Cullimingo · Version $version';
  }

  @override
  String get settingsViewLogs => 'View logs';

  @override
  String get settingsShowLogFile => 'Show log file';

  @override
  String get settingsAboutAndLicenses => 'About & licenses';

  @override
  String get mcpSectionTitle => 'AI access (MCP)';

  @override
  String get mcpSectionDescription =>
      'Lets an AI assistant on this computer (Claude Code, Codex, …) use Cullimingo through MCP: open folders, list photos, select and mark them, and send to or pull from ContactSheet. Only reachable from this computer, and only with the key below. Uploads always ask you here first.';

  @override
  String get mcpEnableCheckbox => 'Allow AI assistants to control Cullimingo';

  @override
  String get mcpPortLabel => 'Port';

  @override
  String mcpStatusListening(String url) {
    return 'Listening on $url';
  }

  @override
  String get mcpStatusStarting => 'Starting…';

  @override
  String mcpPortInUse(int port) {
    return 'Port $port is in use — is another Cullimingo window open? Pick another port.';
  }

  @override
  String get mcpCopyClaudeCodeCommand => 'Copy Claude Code command';

  @override
  String get mcpCopyJsonConfig => 'Copy JSON config';

  @override
  String get mcpNewKey => 'New key';

  @override
  String get mcpCopiedClaudeCode =>
      'Claude Code command copied — it contains the key, keep it private.';

  @override
  String get mcpCopiedJsonConfig =>
      'JSON config copied — it contains the key, keep it private.';

  @override
  String get mcpNewKeyNote =>
      'New key: connected assistants stop working until you copy the setup again.';

  @override
  String get approvalIntro =>
      'An AI assistant connected to Cullimingo asks for this:';

  @override
  String approvalTimeoutNote(int seconds) {
    return 'Declined automatically after $seconds s.';
  }

  @override
  String get approvalDecline => 'Decline';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonSave => 'Save';

  @override
  String get commonDone => 'Done';

  @override
  String get commonDismiss => 'Dismiss';

  @override
  String get commonOpen => 'Open';

  @override
  String get commonImport => 'Import';

  @override
  String get commonFind => 'Find';

  @override
  String get commonGotIt => 'Got it';

  @override
  String get revealInFinder => 'Reveal in Finder';

  @override
  String get showInExplorer => 'Show in Explorer';

  @override
  String get showInFileManager => 'Show in File Manager';

  @override
  String get sortCaptureTime => 'Capture Time';

  @override
  String get sortModificationTime => 'Modification Time';

  @override
  String get sortFilename => 'Filename';

  @override
  String get sortRating => 'Rating';

  @override
  String get sortColorClass => 'Color Class';

  @override
  String get sortCamera => 'Camera';

  @override
  String get sortLens => 'Lens';

  @override
  String get sortWidth => 'Width';

  @override
  String get sortHeight => 'Height';

  @override
  String get sortByTooltip => 'Sort by';

  @override
  String get sortAscendingTooltip => 'Ascending';

  @override
  String get sortDescendingTooltip => 'Descending';

  @override
  String get topBarLibrary => 'Library';

  @override
  String topBarPhotoCount(int count) {
    return '$count photos';
  }

  @override
  String topBarFindByFilenameTooltip(String shortcut) {
    return 'Find by filename ($shortcut)';
  }

  @override
  String get topBarHideInfoTooltip => 'Hide info (I)';

  @override
  String get topBarShowInfoTooltip => 'Show info (I)';

  @override
  String get topBarSubfoldersIncludedTooltip =>
      'Open folder: including sub-folders';

  @override
  String get topBarSubfoldersTopOnlyTooltip => 'Open folder: top level only';

  @override
  String get topBarOpenFolder => 'Open folder';

  @override
  String topBarOpenFolderTooltip(String shortcut) {
    return 'Open folder ($shortcut)';
  }

  @override
  String get topBarShortcutsTooltip => 'Keyboard shortcuts (?)';

  @override
  String get topBarMoreTooltip => 'More';

  @override
  String get moreCompareSelected => 'Compare selected (C)';

  @override
  String get moreExpandBrackets => 'Expand selection to bracket (G)';

  @override
  String get moreApplyMarksToBracket => 'Apply marks to whole bracket';

  @override
  String get moreApplyMarksToPair => 'Apply marks to RAW+JPEG pair';

  @override
  String get moreFindSimilar => 'Find similar photos';

  @override
  String get moreClearSimilar => 'Clear similar grouping';

  @override
  String get moreEditKeywords => 'Edit keywords (K)';

  @override
  String get moreEditMetadata => 'Edit metadata (M)';

  @override
  String get moreApplyTemplate => 'Apply metadata template (T)';

  @override
  String get moreFillLocationFromGps => 'Fill location from GPS';

  @override
  String get moreImportSelectionList => 'Import selection list…';

  @override
  String get moreContactSheet => 'ContactSheet…';

  @override
  String moreRefreshFolder(String shortcut) {
    return 'Refresh folder ($shortcut)';
  }

  @override
  String get moreResyncSidecars => 'Re-sync sidecars from disk';

  @override
  String get moreFindOrphanedXmps => 'Find orphaned XMP files…';

  @override
  String get moreWriteMarksIntoJpegs => 'Write marks into JPEG files…';

  @override
  String moreDeleteRejected(String shortcut) {
    return 'Delete rejected photos… ($shortcut)';
  }

  @override
  String get syncIndicatorTooltip => 'Writing marks to XMP sidecars';

  @override
  String syncIndicatorText(int count) {
    return 'Syncing $count…';
  }

  @override
  String get savedSelectionsTooltip => 'Saved selections';

  @override
  String get savedSelectionsSaveCurrent => 'Save current selection…';

  @override
  String get tabBarOpenAnotherTooltip => 'Open another folder';

  @override
  String get tabBarOpenOrRecentTooltip => 'Open folder / recent';

  @override
  String get tabBarOpenFolderEllipsis => 'Open folder…';

  @override
  String get emptyTagline => 'Open a folder of RAWs or JPEGs to start culling';

  @override
  String emptyVersion(String version) {
    return 'Version $version';
  }

  @override
  String get noMatchesMessage => 'No photos match the current filter';

  @override
  String get noMatchesClearFilters => 'Clear filters';

  @override
  String statusBarTotalPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0';
  }

  @override
  String statusBarFilteredOfTotal(int filtered, int total) {
    return '$filtered of $total photos';
  }

  @override
  String statusBarSelected(int count) {
    return '$count selected';
  }

  @override
  String statusBarSelectedHidden(int count, int hidden) {
    return '$count selected ($hidden hidden by filter)';
  }

  @override
  String statusBarSelectedBatch(int count) {
    return '$count selected · Esc clears';
  }

  @override
  String statusBarSelectedBatchHidden(int count, int hidden) {
    return '$count selected ($hidden hidden by filter) · Esc clears';
  }

  @override
  String statusBarExportSelected(int count) {
    return 'Export $count selected';
  }

  @override
  String statusBarExportPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Export $count photos',
      one: 'Export 1 photo',
    );
    return '$_temp0';
  }

  @override
  String statusBarExportTooltip(String shortcut) {
    return 'Export ($shortcut)';
  }

  @override
  String get jobVerbExporting => 'Exporting';

  @override
  String get jobVerbUploading => 'Uploading';

  @override
  String get jobVerbPreparing => 'Preparing';

  @override
  String get jobVerbRendering => 'Rendering';

  @override
  String get jobVerbPulling => 'Pulling';

  @override
  String get jobVerbApplying => 'Applying';

  @override
  String get jobVerbFindingSimilar => 'Finding similar';

  @override
  String get jobVerbCopying => 'Copying';

  @override
  String get jobVerbMoving => 'Moving';

  @override
  String jobProgressLabel(String verb, int done, int total) {
    return '$verb $done of $total…';
  }

  @override
  String get cullToolbarKeywordsTooltip => 'Keywords (K)';

  @override
  String cullToolbarKeywordsListTooltip(String keywords) {
    return 'Keywords: $keywords';
  }

  @override
  String get cullToolbarRotateLeft => 'Rotate left';

  @override
  String get cullToolbarRotateRight => 'Rotate right';

  @override
  String cullToolbarRateN(int stars) {
    return 'Rate $stars';
  }

  @override
  String get cullToolbarPick => 'Pick';

  @override
  String get cullToolbarPickShortcut => 'Pick (P)';

  @override
  String get cullToolbarReject => 'Reject';

  @override
  String get cullToolbarRejectShortcut => 'Reject (X)';

  @override
  String cullToolbarColorWithKey(String color, String key) {
    return '$color ($key)';
  }

  @override
  String get photoCellXmpConflictTooltip =>
      'Sidecar changed outside Cullimingo (resolved newest-wins)';

  @override
  String get photoCellCroppedTooltip => 'Cropped in Lightroom / Camera Raw';

  @override
  String get photoCellEditMetadataTooltip => 'Edit metadata';

  @override
  String contextMenuPhotoCount(int count) {
    return '$count photos';
  }

  @override
  String get contextMenuEditMetadata => 'Edit metadata…';

  @override
  String get contextMenuEditKeywords => 'Edit keywords…';

  @override
  String get contextMenuApplyTemplate => 'Apply metadata template';

  @override
  String get contextMenuExpandBrackets => 'Expand selection to bracket';

  @override
  String get contextMenuApplyMarksToBracket => 'Apply marks to bracket';

  @override
  String get contextMenuStackAsBracket => 'Stack as bracket';

  @override
  String get contextMenuRemoveFromBracket => 'Remove from bracket';

  @override
  String get contextMenuRename => 'Rename…';

  @override
  String get contextMenuCopyToFolder => 'Copy to folder…';

  @override
  String get contextMenuMoveToFolder => 'Move to folder…';

  @override
  String get contextMenuExport => 'Export…';

  @override
  String get contextMenuSendToContactSheet => 'Send to ContactSheet…';

  @override
  String get contextMenuPullFromContactSheet => 'Pull marks from ContactSheet…';

  @override
  String get contextMenuOpenInDefaultApp => 'Open in default app';

  @override
  String contextMenuOpenInEditor(String editor) {
    return 'Open in $editor';
  }

  @override
  String get contextMenuDelete => 'Delete…';

  @override
  String get loupeCantDisplayFile => 'Can’t display this file';

  @override
  String get loupeOpenInSystemPlayer => 'Open in system player';

  @override
  String get loupeHideCropOutline => 'Hide crop outline';

  @override
  String get loupeShowCropOutline => 'Show crop outline';

  @override
  String get loupeCloseTooltip => 'Close loupe (Esc)';

  @override
  String get loupeHideFilmstrip => 'Hide filmstrip';

  @override
  String get loupeShowFilmstrip => 'Show filmstrip';

  @override
  String get loupeAnalysisOverlaysTooltip => 'Analysis overlays';

  @override
  String get loupeOverlayHistogram => 'Histogram';

  @override
  String get loupeOverlayClipping => 'Clipping warnings';

  @override
  String get loupeOverlayFocusPeaking => 'Focus peaking';

  @override
  String get loupeZoomFit => 'Fit';

  @override
  String get loupeFlashNoRating => 'No rating';

  @override
  String get loupeFlashRejected => 'Rejected';

  @override
  String get loupeFlashFlagCleared => 'Flag cleared';

  @override
  String get loupeFlashColorCleared => 'Colour cleared';

  @override
  String compareTitle(int count) {
    return 'Compare $count photos';
  }

  @override
  String get compareZoomLinkedTooltip =>
      'Zoom linked across tiles — click to zoom tiles separately';

  @override
  String get compareZoomSeparateTooltip =>
      'Zoom separate per tile — click to link';

  @override
  String get compareHints =>
      'Wheel zooms · Z fit/100% · drag pans · arrows focus · Esc closes';

  @override
  String get compareCloseTooltip => 'Close compare (Esc)';

  @override
  String get compareRemoveTileTooltip => 'Remove from compare';

  @override
  String get similarityStrictLabel => 'Strict';

  @override
  String get similarityStrictBlurb => 'Near-duplicates only';

  @override
  String get similarityBalancedLabel => 'Balanced';

  @override
  String get similarityBalancedBlurb => 'Same subject / burst';

  @override
  String get similarityLooseLabel => 'Loose';

  @override
  String get similarityLooseBlurb => 'Similar scenes';

  @override
  String get findSimilarSensitivityLabel => 'Sensitivity';

  @override
  String get findSimilarConfirmButton => 'Find similar';

  @override
  String get deleteRejectsTitle => 'Delete rejected photos';

  @override
  String deleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count photos',
      one: 'Delete photo',
    );
    return '$_temp0';
  }

  @override
  String deleteRejectsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Move $count rejected photos to the Trash?\n\nYou can restore the originals and their main XMP files from the Trash.',
      one:
          'Move 1 rejected photo to the Trash?\n\nYou can restore the originals and their main XMP files from the Trash.',
    );
    return '$_temp0';
  }

  @override
  String deleteSelectedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Move $count photos to the Trash?\n\nYou can restore the originals and their main XMP files from the Trash.',
      one:
          'Move 1 photo to the Trash?\n\nYou can restore the originals and their main XMP files from the Trash.',
    );
    return '$_temp0';
  }

  @override
  String deleteDarktableDuplicatesWarning(int duplicates) {
    String _temp0 = intl.Intl.pluralLogic(
      duplicates,
      locale: localeName,
      other:
          'Removing the original affects all its darktable versions ($duplicates duplicates). The numbered XMP files stay in the folder. To remove a single duplicate, use darktable.',
      one:
          'Removing the original affects all its darktable versions (1 duplicate). The numbered XMP files stay in the folder. To remove a single duplicate, use darktable.',
    );
    return '$_temp0';
  }

  @override
  String get deleteMoveToTrashButton => 'Move to Trash';

  @override
  String get trashUnavailableTitle => 'Trash not available';

  @override
  String trashUnavailableDefaultReason(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count photos couldn\'t be moved to the Trash — the file may be open in another app, or its drive or network share has no Trash.',
      one:
          '1 photo couldn\'t be moved to the Trash — the file may be open in another app, or its drive or network share has no Trash.',
    );
    return '$_temp0';
  }

  @override
  String trashUnavailableFallbackOffer(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Move them into a \"$folder\" folder next to the photos instead? Nothing is deleted: Cullimingo skips that folder, and you can empty it or move photos back whenever you like.',
      one:
          'Move it into a \"$folder\" folder next to the photo instead? Nothing is deleted: Cullimingo skips that folder, and you can empty it or move photos back whenever you like.',
    );
    return '$_temp0';
  }

  @override
  String get trashUnavailableDeletePermanentlyEllipsis => 'Delete permanently…';

  @override
  String trashUnavailableMoveToFolder(String folder) {
    return 'Move to $folder';
  }

  @override
  String deletePermanentlyTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count photos permanently?',
      one: 'Delete 1 photo permanently?',
    );
    return '$_temp0';
  }

  @override
  String deletePermanentlyBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'The photos and their .xmp sidecars are deleted right away. This cannot be undone.',
      one:
          'The photo and its .xmp sidecar are deleted right away. This cannot be undone.',
    );
    return '$_temp0';
  }

  @override
  String get deletePermanentlyButton => 'Delete permanently';

  @override
  String get orphanXmpTitle => 'Orphaned XMP files';

  @override
  String get orphanXmpScopeRecursive => 'Folder and subfolders';

  @override
  String get orphanXmpScopeTopOnly => 'This folder only';

  @override
  String get orphanXmpScanIncomplete => 'Scan incomplete. No results shown.';

  @override
  String orphanXmpResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files have no matching photo in their folders.',
      one: '1 file has no matching photo in its folder.',
      zero: 'No orphaned XMP files found.',
    );
    return '$_temp0';
  }

  @override
  String get orphanXmpHintMoved =>
      'The photo may have been moved, renamed or sent to the Trash. Check the _Rejected folder too.';

  @override
  String get orphanXmpMethodNote =>
      'Checks sidecars such as IMG.CR2.xmp and IMG_01.CR2.xmp. Plain IMG.xmp files are skipped. No files are changed.';

  @override
  String get orphanXmpCouldNotCheck => 'Could not check the folder. Try again.';

  @override
  String get orphanXmpChecking => 'Checking XMP files…';

  @override
  String orphanXmpNoMatchOne(String filename) {
    return 'No match for $filename';
  }

  @override
  String orphanXmpNoMatchTwo(String filename, String originalFilename) {
    return 'No match for $filename or $originalFilename';
  }

  @override
  String get shortcutGroupRateFlagLabel => 'Rate, flag & label';

  @override
  String get shortcutGroupViewSelect => 'View & select';

  @override
  String get shortcutGroupLoupeOverlays => 'Loupe overlays';

  @override
  String get shortcutGroupNavigationApp => 'Navigation & app';

  @override
  String get shortcutActionClearRating => 'Clear rating';

  @override
  String get shortcutActionColorRed => 'Colour: red';

  @override
  String get shortcutActionColorYellow => 'Colour: yellow';

  @override
  String get shortcutActionColorGreen => 'Colour: green';

  @override
  String get shortcutActionColorBlue => 'Colour: blue';

  @override
  String get shortcutActionColorPurple => 'Colour: purple';

  @override
  String get shortcutActionSelect => 'Select';

  @override
  String get shortcutActionLoupe => 'Loupe';

  @override
  String get shortcutActionCompare => 'Compare selected';

  @override
  String get shortcutActionCompareBurst => 'Compare focused photo\'s group';

  @override
  String get shortcutActionInspector => 'Info inspector';

  @override
  String get shortcutActionKeywords => 'Edit keywords';

  @override
  String get shortcutActionZoomToggle => 'Loupe zoom: Fit / 100%';

  @override
  String get shortcutActionToggleHistogram => 'Loupe: histogram';

  @override
  String get shortcutActionToggleClipping => 'Loupe: clipping warning';

  @override
  String get shortcutActionToggleFocusPeaking => 'Loupe: focus peaking';

  @override
  String get shortcutActionZoomFit => 'Loupe zoom: Fit';

  @override
  String get shortcutActionZoom50 => 'Loupe zoom: 50%';

  @override
  String get shortcutActionZoom100 => 'Loupe zoom: 100%';

  @override
  String get shortcutActionZoom200 => 'Loupe zoom: 200%';

  @override
  String get shortcutActionCycleFileType => 'Show: all / RAW / JPEG';

  @override
  String get shortcutActionShowRawOnly => 'Show: RAW only';

  @override
  String get shortcutActionShowJpegOnly => 'Show: JPEG only';

  @override
  String get shortcutActionStackBrackets => 'Stack brackets (one per bracket)';

  @override
  String get shortcutKeySpace => 'Space';

  @override
  String get shortcutKeyBackspace => 'Backspace';

  @override
  String get shortcutKeyDelete => 'Delete';

  @override
  String get shortcutKeyEnter => 'Enter';

  @override
  String get shortcutKeyTab => 'Tab';

  @override
  String get shortcutKeyHome => 'Home';

  @override
  String get shortcutKeyEnd => 'End';

  @override
  String get shortcutKeyPageUp => 'Page Up';

  @override
  String get shortcutKeyPageDown => 'Page Down';

  @override
  String get shortcutKeyDoubleClick => 'Double-click';

  @override
  String get shortcutKeyHomeEnd => 'Home / End';

  @override
  String get shortcutKeyPageUpDown => 'Page Up / Down';

  @override
  String get shortcutFixedMoveFocus => 'Move focus';

  @override
  String get shortcutFixedFirstLastPhoto => 'First / last photo';

  @override
  String get shortcutFixedPageUpDown => 'One screen up / down';

  @override
  String get shortcutFixedDoubleClick => 'Open loupe / play video';

  @override
  String get shortcutFixedEnterLoupe => 'Loupe (also opens it)';

  @override
  String get shortcutFixedPrevNextLoupe => 'Previous / next photo in loupe';

  @override
  String get shortcutFixedEsc =>
      'Close loupe / compare, cancel search or dialog';

  @override
  String get shortcutFixedNewTab => 'New tab';

  @override
  String get shortcutFixedCloseTab => 'Close tab';

  @override
  String get shortcutFixedSelectAll => 'Select all (filtered)';

  @override
  String get shortcutFixedRefreshFolder => 'Refresh folder';

  @override
  String get shortcutFixedFindByFilename => 'Find by filename';

  @override
  String get shortcutFixedExport => 'Export';

  @override
  String get shortcutFixedUndoMark => 'Undo mark change';

  @override
  String get shortcutFixedRedoMark => 'Redo mark change';

  @override
  String get shortcutFixedDeleteRejected => 'Delete rejected photos…';

  @override
  String get shortcutFixedMetadataSaveNext =>
      'Metadata editor: save & next photo';

  @override
  String get shortcutFixedMetadataPrev => 'Metadata editor: previous photo';

  @override
  String get shortcutFixedShowThisList => 'Show this list';

  @override
  String get shortcutsWelcomeTitle => 'Welcome to Cullimingo';

  @override
  String get shortcutsDialogTitle => 'Keyboard shortcuts';

  @override
  String get shortcutsCustomizeButton => 'Customize…';

  @override
  String get shortcutsWelcomeIntro =>
      'Culling here is keyboard-first. The essentials to get going:';

  @override
  String get shortcutsWelcomeMove => 'Move between photos';

  @override
  String get shortcutsWelcomeRate => 'Rate 1–5 stars';

  @override
  String get shortcutsWelcomePickReject => 'Pick / reject';

  @override
  String get shortcutsWelcomeColors => 'Colour labels';

  @override
  String get shortcutsWelcomeSelect => 'Add to selection';

  @override
  String get shortcutsWelcomeLoupe => 'Open the loupe';

  @override
  String get shortcutsWelcomeFooter =>
      'Press ? any time for the full list — and rebind anything under Settings.';

  @override
  String get shortcutEditorTitle => 'Customize shortcuts';

  @override
  String shortcutEditorArmedPrompt(String action) {
    return 'Press a key for “$action” (Esc to cancel)';
  }

  @override
  String shortcutEditorIntro(String modifier) {
    return 'Click a key to rebind it. Arrows, Home, End, Page Up, Page Down, Esc, Enter and the $modifier combos stay fixed.';
  }

  @override
  String shortcutEditorReservedError(String key) {
    return '“$key” is reserved for navigation and can’t be assigned.';
  }

  @override
  String shortcutEditorConflictError(String key, String action) {
    return '“$key” is already used by “$action”.';
  }

  @override
  String get shortcutEditorResetDefaults => 'Reset to defaults';

  @override
  String get shortcutEditorPressKey => 'Press a key…';

  @override
  String cullErrorPrefix(String error) {
    return 'Error: $error';
  }

  @override
  String noticeSidecarWriteError(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count marks saved, but the .xmp sidecar couldn\'t be written — check the folder is writable.',
      one:
          '1 mark saved, but the .xmp sidecar couldn\'t be written — check the folder is writable.',
    );
    return '$_temp0';
  }

  @override
  String noticeUpdateAvailable(String version) {
    return 'Cullimingo $version is available.';
  }

  @override
  String get noticeInstallUpdate => 'Install update';

  @override
  String get noticeDownloadUpdate => 'Download';

  @override
  String get noticeWhatsNew => 'What\'s new';

  @override
  String get noticeDownloadPage => 'Download page';

  @override
  String noticeDownloadingUpdate(String version, int percent) {
    return 'Downloading Cullimingo $version… $percent %';
  }

  @override
  String noticeUpdateReady(String version) {
    return 'Cullimingo $version is ready to install.';
  }

  @override
  String get noticeRestartNow => 'Restart now';

  @override
  String get noticeFolderUnavailable =>
      'The folder is no longer available (ejected or deleted)';

  @override
  String noticeCardDetected(String name) {
    return 'Card \'$name\' detected';
  }

  @override
  String noticeIngestTemplateStamped(int count) {
    return 'Stamped the metadata template onto $count ingested photo(s)';
  }

  @override
  String get noticeSidecarsUpToDate => 'Sidecars already up to date';

  @override
  String noticeSidecarsUpdated(int count) {
    return 'Updated $count photo(s) from disk';
  }

  @override
  String noticeSidecarsUpdatedWithConflicts(int count, int conflicts) {
    return 'Updated $count photo(s) from disk · $conflicts conflict(s)';
  }

  @override
  String get noticeNoMarkedJpegs => 'No marked JPEGs in this folder';

  @override
  String get embedJpegsDialogTitle => 'Write marks into JPEG files';

  @override
  String embedJpegsDialogBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Write the rating, colour label, pick/reject and keywords into $count JPEG files, so Lightroom Classic can read them?\n\nThis changes the original files. Only those fields are updated: the image data is not re-compressed and other metadata stays as it is. The .xmp sidecars are kept.',
      one:
          'Write the rating, colour label, pick/reject and keywords into 1 JPEG file, so Lightroom Classic can read them?\n\nThis changes the original files. Only those fields are updated: the image data is not re-compressed and other metadata stays as it is. The .xmp sidecars are kept.',
    );
    return '$_temp0';
  }

  @override
  String get embedJpegsConfirmButton => 'Write marks';

  @override
  String noticeEmbeddedJpegs(int written) {
    return 'Wrote marks into $written JPEG(s)';
  }

  @override
  String noticeUnchangedCount(int count) {
    return '$count unchanged';
  }

  @override
  String noticeFailedCount(int count) {
    return '$count failed';
  }

  @override
  String get noticeNoMetadataTemplate =>
      'No metadata template set up — add one in Settings';

  @override
  String get noticeSelectPhotosForTemplate =>
      'Select photos to apply the template to';

  @override
  String noticeAppliedTemplate(int count) {
    return 'Applied the metadata template to $count photo(s)';
  }

  @override
  String get noticeGeocodeNoTargets =>
      'Select photos to fill their location from GPS';

  @override
  String noticeGeocodeWithoutGps(int count) {
    return '$count without GPS';
  }

  @override
  String noticeGeocodeNoPlaceNearby(int count) {
    return '$count with no place nearby';
  }

  @override
  String noticeGeocodeNoneFilled(String details) {
    return 'No location filled — $details';
  }

  @override
  String noticeGeocodeFilled(int count) {
    return 'Filled location on $count photo(s)';
  }

  @override
  String noticeSavedFoldersMissing(int count) {
    return '$count saved folder(s) no longer available';
  }

  @override
  String get noticeRefreshUnavailable =>
      'Can\'t refresh: the folder is missing or empty — is the card or drive connected? Nothing was removed.';

  @override
  String noticeRefreshUnreadable(int added, int unreadable) {
    return 'Refreshed: +$added photo(s), but $unreadable item(s) in the folder couldn\'t be read — nothing was removed. Check the card or drive and its permissions.';
  }

  @override
  String get noticeFolderUpToDate => 'Folder up to date';

  @override
  String noticeRefreshedSummary(String details) {
    return 'Refreshed: $details';
  }

  @override
  String noticeRefreshAddedRemovedPhotos(int added, int removed) {
    return '+$added / −$removed photo(s)';
  }

  @override
  String noticeRefreshChangedFiles(int count) {
    return '$count changed';
  }

  @override
  String noticeRefreshMarksFromDisk(int count) {
    return '$count mark(s) from disk';
  }

  @override
  String noticeRefreshConflicts(int count) {
    return '$count conflict(s)';
  }

  @override
  String noticeSyncedSummary(String details) {
    return 'Synced $details';
  }

  @override
  String noticeSyncAddedRemovedFiles(int added, int removed) {
    return '+$added / −$removed file(s)';
  }

  @override
  String noticeSyncUnreadableItems(int count) {
    return '$count item(s) couldn\'t be read';
  }

  @override
  String get filePickerLists => 'Lists';

  @override
  String noticeSelectedFromFile(int matched, int total, String fileName) {
    return 'Selected $matched of $total from $fileName';
  }

  @override
  String noticeSelectedFromFileWithBrackets(
    int matched,
    int total,
    String fileName,
    int extra,
  ) {
    return 'Selected $matched of $total from $fileName (+$extra bracket frames)';
  }

  @override
  String noticeSelectedByNames(int matched, int total) {
    return 'Selected $matched of $total name(s)';
  }

  @override
  String noticeSelectedByNamesWithBrackets(int matched, int total, int extra) {
    return 'Selected $matched of $total name(s) (+$extra bracket frames)';
  }

  @override
  String get noticeSelectPhotosFirst => 'Select photos first';

  @override
  String get noticeNoBracketMembersToAdd => 'No bracket members to add';

  @override
  String noticeExpandedBrackets(int before, int after) {
    return 'Expanded $before → $after photos';
  }

  @override
  String get noticeNoBracketSiblings => 'No bracket siblings to update';

  @override
  String noticeAppliedMarksToBracket(int count) {
    return 'Applied marks to $count bracket frame(s)';
  }

  @override
  String get noticeSelectTwoToStack => 'Select 2+ photos to stack';

  @override
  String noticeStackedPhotos(int count) {
    return 'Stacked $count photos';
  }

  @override
  String get noticeSelectPhotosToUnstack => 'Select photos to unstack';

  @override
  String noticeUnstackedPhotos(int count) {
    return 'Unstacked $count photos';
  }

  @override
  String get findOnlyRawsTitle => 'Only RAWs (skip JPEG twins)';

  @override
  String get findOnlyRawsSubtitle =>
      'When a name has both a RAW and a JPEG, select just the RAW. A JPEG with no RAW twin is still selected.';

  @override
  String get findByListTitle => 'Find photos by filename';

  @override
  String get findByListDescription =>
      'Paste a list of filenames (from Capture One, Lightroom or ContactSheet). Any separator works, and the extension is optional — a JPEG list still selects your RAWs.';

  @override
  String get findByListHint => '_AIV9551 _AIV9555 _AIV9562 …';

  @override
  String get importListTitle => 'Import selection list';

  @override
  String importListSummary(int count, String fileName) {
    return '$count name(s) from $fileName.';
  }

  @override
  String get noticeSelectPhotosToSave =>
      'Select photos first to save a selection';

  @override
  String get saveSelectionTitle => 'Save selection';

  @override
  String get saveSelectionHint => 'Selection name';

  @override
  String noticeSavedSelection(String name, int count) {
    return 'Saved \"$name\" ($count photo(s))';
  }

  @override
  String noticeLoadedSelection(String name, int count) {
    return 'Loaded \"$name\" ($count)';
  }

  @override
  String noticeDeletedSelection(String name) {
    return 'Deleted \"$name\"';
  }

  @override
  String get noticeNoRejectedPhotos => 'No rejected photos in this folder';

  @override
  String noticeMovedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Moved $count photos to the Trash',
      one: 'Moved 1 photo to the Trash',
    );
    return '$_temp0';
  }

  @override
  String noticeMovedToRejectedFolder(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Moved $count photos to $folder',
      one: 'Moved 1 photo to $folder',
    );
    return '$_temp0';
  }

  @override
  String noticeDeletedPermanently(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Deleted $count photos permanently',
      one: 'Deleted 1 photo permanently',
    );
    return '$_temp0';
  }

  @override
  String get noticeRenameCannotCheckSidecars =>
      'Cannot check all sidecars. Check folder access before renaming.';

  @override
  String noticeRenamedPhotos(int count) {
    return 'Renamed $count photo(s)';
  }

  @override
  String noticeOpeningInEditor(int count, String editor) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Opening $count photos in $editor',
      one: 'Opening 1 photo in $editor',
    );
    return '$_temp0';
  }

  @override
  String noticeCouldNotOpenEditor(String editor, String error) {
    return 'Couldn’t open $editor: $error';
  }

  @override
  String get noticeNoEditorsConfigured =>
      'No editors configured yet — add one in Settings';

  @override
  String noticePerformanceChanged(String preset) {
    return 'Performance set to $preset — restart Cullimingo to apply';
  }

  @override
  String get noticeOpenFolderWithPhotosFirst =>
      'Open a folder with photos first';

  @override
  String get noticeClearedSimilar => 'Cleared similar grouping';

  @override
  String get noticeNothingToUndo => 'Nothing to undo';

  @override
  String get noticeNothingToRedo => 'Nothing to redo';

  @override
  String noticeUndidRating(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Undid rating ($count photos)',
      one: 'Undid rating',
    );
    return '$_temp0';
  }

  @override
  String noticeRedidRating(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Redid rating ($count photos)',
      one: 'Redid rating',
    );
    return '$_temp0';
  }

  @override
  String noticeUndidFlag(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Undid flag ($count photos)',
      one: 'Undid flag',
    );
    return '$_temp0';
  }

  @override
  String noticeRedidFlag(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Redid flag ($count photos)',
      one: 'Redid flag',
    );
    return '$_temp0';
  }

  @override
  String noticeUndidColorLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Undid colour label ($count photos)',
      one: 'Undid colour label',
    );
    return '$_temp0';
  }

  @override
  String noticeRedidColorLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Redid colour label ($count photos)',
      one: 'Redid colour label',
    );
    return '$_temp0';
  }

  @override
  String noticeUndidRotation(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Undid rotation ($count photos)',
      one: 'Undid rotation',
    );
    return '$_temp0';
  }

  @override
  String noticeRedidRotation(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Redid rotation ($count photos)',
      one: 'Redid rotation',
    );
    return '$_temp0';
  }

  @override
  String noticeUndidStack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Undid stack ($count photos)',
      one: 'Undid stack',
    );
    return '$_temp0';
  }

  @override
  String noticeRedidStack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Redid stack ($count photos)',
      one: 'Redid stack',
    );
    return '$_temp0';
  }

  @override
  String noticeUndidUnstack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Undid unstack ($count photos)',
      one: 'Undid unstack',
    );
    return '$_temp0';
  }

  @override
  String noticeRedidUnstack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Redid unstack ($count photos)',
      one: 'Redid unstack',
    );
    return '$_temp0';
  }

  @override
  String get noticeShowingAllFiles => 'Showing all files';

  @override
  String get noticeShowingRawOnly => 'Showing RAW only';

  @override
  String get noticeShowingJpegOnly => 'Showing JPEG only';

  @override
  String get noticeNoExposureBrackets => 'No exposure brackets in this folder';

  @override
  String get noticeBracketsStacked => 'Brackets stacked: one photo per bracket';

  @override
  String get noticeShowingEveryBracketFrame => 'Showing every bracket frame';

  @override
  String get noticeSelectTwoToCompare => 'Select 2+ photos to compare';

  @override
  String get noticePhotoNotInGroup => 'This photo isn’t part of a group';

  @override
  String noticeExportedPhotos(int count) {
    return 'Exported $count photo(s)';
  }

  @override
  String noticeExportedPhotosWithFailed(int count, int failed) {
    return 'Exported $count photo(s) · $failed failed';
  }

  @override
  String get noticeExportCancelled => 'Export cancelled';

  @override
  String get noticeNothingRenderedToUpload => 'Nothing was rendered to upload';

  @override
  String noticeDeliveryFailed(String error) {
    return 'Delivery failed: $error';
  }

  @override
  String noticeDeliveredPhotos(int count, String server) {
    return 'Delivered $count photo(s) to $server';
  }

  @override
  String noticeFailedToRender(int count) {
    return '$count failed to render';
  }

  @override
  String noticeFailedToUpload(int count, String error) {
    return '$count failed to upload ($error)';
  }

  @override
  String get noticeRetryFailed => 'Retry failed';

  @override
  String get noticeTransferAlreadyStarting =>
      'A copy or move is already starting';

  @override
  String noticeMoveNotStarted(String problems) {
    return 'Move not started: $problems';
  }

  @override
  String noticeCopyNotStarted(String problems) {
    return 'Copy not started: $problems';
  }

  @override
  String noticeMovedPhotos(int count) {
    return 'Moved $count photo(s)';
  }

  @override
  String noticeCopiedPhotos(int count) {
    return 'Copied $count photo(s)';
  }

  @override
  String noticeTransferSkippedNameInUse(int count) {
    return '$count skipped (name in use)';
  }

  @override
  String noticeTransferStillBeingWritten(int count) {
    return '$count still being written (retry)';
  }

  @override
  String get noticeTransferCancelled => 'Transfer cancelled';

  @override
  String noticeCsSentPhotos(int count) {
    return 'Sent $count photo(s) to ContactSheet';
  }

  @override
  String noticeCsSentPhotosNamed(int count, String gallery) {
    return 'Sent $count photo(s) to ContactSheet · “$gallery”';
  }

  @override
  String get noticeCsCopyLink => 'Copy link';

  @override
  String get noticeCsGalleryLinkCopied => 'Gallery link copied';

  @override
  String noticeCsSendFailed(String error) {
    return 'Send failed: $error';
  }

  @override
  String get noticeCsBusy => 'A ContactSheet upload or pull is already running';

  @override
  String get noticeCsSendCancelled => 'Send cancelled';

  @override
  String noticeCsPullNoMatchingMarks(String filter, String gallery) {
    String _temp0 = intl.Intl.selectLogic(
      filter,
      {
        'liked': 'No matching liked client marks in “$gallery”',
        'rated': 'No matching rated client marks in “$gallery”',
        'red': 'No matching red client marks in “$gallery”',
        'yellow': 'No matching yellow client marks in “$gallery”',
        'green': 'No matching green client marks in “$gallery”',
        'blue': 'No matching blue client marks in “$gallery”',
        'other': 'No matching client marks in “$gallery”',
      },
    );
    return '$_temp0';
  }

  @override
  String noticeCsPulledPhotosPart(String filter, int count) {
    String _temp0 = intl.Intl.selectLogic(
      filter,
      {
        'liked': '$count liked photo(s)',
        'rated': '$count rated photo(s)',
        'red': '$count red photo(s)',
        'yellow': '$count yellow photo(s)',
        'green': '$count green photo(s)',
        'blue': '$count blue photo(s)',
        'other': '$count photo(s)',
      },
    );
    return '$_temp0';
  }

  @override
  String noticeCsPulledPhotosWithBracketsPart(
    String filter,
    int count,
    int extra,
  ) {
    String _temp0 = intl.Intl.selectLogic(
      filter,
      {
        'liked': '$count liked photo(s) (+$extra bracket frames selected)',
        'rated': '$count rated photo(s) (+$extra bracket frames selected)',
        'red': '$count red photo(s) (+$extra bracket frames selected)',
        'yellow': '$count yellow photo(s) (+$extra bracket frames selected)',
        'green': '$count green photo(s) (+$extra bracket frames selected)',
        'blue': '$count blue photo(s) (+$extra bracket frames selected)',
        'other': '$count photo(s) (+$extra bracket frames selected)',
      },
    );
    return '$_temp0';
  }

  @override
  String noticeCsPulledCollectionsPart(int count) {
    return '$count collection(s)';
  }

  @override
  String noticeCsPulledSummary(String details, String gallery) {
    return 'Pulled $details from “$gallery”';
  }

  @override
  String noticeCsPullFailed(String error) {
    return 'Pull failed: $error';
  }

  @override
  String noticeFindSimilarNone(String sensitivity) {
    return 'No similar photos found ($sensitivity sensitivity)';
  }

  @override
  String noticeFindSimilarFound(int groups, int photos, String sensitivity) {
    return 'Found $groups similar group(s), $photos photos · $sensitivity (Similar filter)';
  }

  @override
  String noticeFindSimilarFailed(String error) {
    return 'Find similar failed: $error';
  }

  @override
  String get commonClear => 'Clear';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonBrowseEllipsis => 'Browse…';

  @override
  String get filterSimilar => 'Similar';

  @override
  String get filterBursts => 'Bursts';

  @override
  String filterAllCount(int count) {
    return 'All ($count)';
  }

  @override
  String filterSelectedCount(int count) {
    return 'Selected ($count)';
  }

  @override
  String filterPicksCount(int count) {
    return 'Picks ($count)';
  }

  @override
  String filterRejectedCount(int count) {
    return 'Rejected ($count)';
  }

  @override
  String filterUnflaggedCount(int count) {
    return 'Unflagged ($count)';
  }

  @override
  String filterUnratedCount(int count) {
    return 'Unrated ($count)';
  }

  @override
  String get filterMetadataMenu => 'Metadata';

  @override
  String filterKeywordedCount(int count) {
    return 'Keyworded ($count)';
  }

  @override
  String filterNeedsCaptionCount(int count) {
    return 'Needs caption ($count)';
  }

  @override
  String get filterGroupingMenu => 'Grouping';

  @override
  String filterGroupWithCount(String label, int count) {
    return '$label ($count)';
  }

  @override
  String filterStackBracketsCount(int count) {
    return 'Stack brackets ($count)';
  }

  @override
  String filterHideJpegCount(int count) {
    return 'Hide JPEG ($count)';
  }

  @override
  String get filterAllFileTypes => 'All file types';

  @override
  String filterRawOnlyCount(int count) {
    return 'RAW only ($count)';
  }

  @override
  String filterJpegOnlyCount(int count) {
    return 'JPEG only ($count)';
  }

  @override
  String get filterSearchHint => 'Search filename…';

  @override
  String filterRatingAtLeastTooltip(int star) {
    return 'Rating ≥ $star';
  }

  @override
  String filterColorActiveTooltip(String color) {
    return '$color label — showing only these';
  }

  @override
  String filterColorInactiveTooltip(String color) {
    return 'Filter: $color label';
  }

  @override
  String get filterPresetsTooltip => 'Filter presets';

  @override
  String get filterSaveCurrent => 'Save current filter…';

  @override
  String get filterSavePresetTitle => 'Save filter preset';

  @override
  String get filterPresetNameHint => 'Preset name';

  @override
  String get inspectorTitle => 'Info';

  @override
  String get inspectorHideTooltip => 'Hide inspector (I)';

  @override
  String get inspectorSectionMarks => 'Marks';

  @override
  String get inspectorNoMarks => 'No marks';

  @override
  String get inspectorSectionIptc => 'IPTC';

  @override
  String get inspectorNoCaptionOrCredit => 'No caption or credit';

  @override
  String get inspectorAddFieldTooltip => 'Add a metadata field';

  @override
  String get inspectorAddFieldButton => '+ Add field';

  @override
  String get inspectorTableLocationsShown => 'Locations shown';

  @override
  String get inspectorTableArtwork => 'Artwork or object';

  @override
  String get inspectorTableImageCreators => 'Image creators';

  @override
  String get inspectorTableCopyrightOwners => 'Copyright owners';

  @override
  String get inspectorTableLicensors => 'Licensors';

  @override
  String get inspectorTableRegistryEntries => 'Registry entries';

  @override
  String get inspectorSectionCamera => 'Camera';

  @override
  String get inspectorFieldCamera => 'Camera';

  @override
  String get inspectorFieldLens => 'Lens';

  @override
  String get inspectorFieldExposure => 'Exposure';

  @override
  String get inspectorFieldAperture => 'Aperture';

  @override
  String get inspectorFieldIso => 'ISO';

  @override
  String get inspectorFieldFocalLength => 'Focal length';

  @override
  String get inspectorFieldExpComp => 'Exp. comp.';

  @override
  String get inspectorSectionImage => 'Image';

  @override
  String get inspectorFieldDimensions => 'Dimensions';

  @override
  String get inspectorFieldResolution => 'Resolution';

  @override
  String get inspectorFieldOrientation => 'Orientation';

  @override
  String get inspectorFieldCrop => 'Crop';

  @override
  String inspectorCroppedLr(String details) {
    return 'Cropped (LR) · $details';
  }

  @override
  String get inspectorFieldCaptured => 'Captured';

  @override
  String get inspectorNoPhotoSelected => 'No photo selected';

  @override
  String get orientationNormal => 'Normal';

  @override
  String get orientationMirrored => 'Mirrored';

  @override
  String get orientationRotated180 => 'Rotated 180°';

  @override
  String get orientationMirrored180 => 'Mirrored, 180°';

  @override
  String get orientationMirrored90Ccw => 'Mirrored, 90° CCW';

  @override
  String get orientationRotated90Cw => 'Rotated 90° CW';

  @override
  String get orientationMirrored90Cw => 'Mirrored, 90° CW';

  @override
  String get orientationRotated90Ccw => 'Rotated 90° CCW';

  @override
  String get iptcGroupDescription => 'Description';

  @override
  String get iptcGroupLocation => 'Location';

  @override
  String get iptcGroupCredit => 'Credit & rights';

  @override
  String get iptcGroupStatus => 'Status';

  @override
  String get iptcGroupReleases => 'Models & releases';

  @override
  String get iptcGroupAi => 'AI & provenance';

  @override
  String get iptcFieldCaption => 'Caption';

  @override
  String get iptcFieldHeadline => 'Headline';

  @override
  String get iptcFieldDateCreated => 'Date created';

  @override
  String get iptcFieldTitle => 'Title / Slug';

  @override
  String get iptcFieldAltText => 'Alt text';

  @override
  String get iptcFieldSubjectCodes => 'Media topics';

  @override
  String get iptcFieldDescriptionWriters => 'Description writers';

  @override
  String get iptcFieldPersonsShown => 'Persons shown';

  @override
  String get iptcFieldFeaturedOrgName => 'Featured org';

  @override
  String get iptcFieldFeaturedOrgCode => 'Featured org code';

  @override
  String get iptcFieldIntellectualGenre => 'Intellectual genre';

  @override
  String get iptcFieldIptcScene => 'IPTC scene';

  @override
  String get iptcFieldEvent => 'Event';

  @override
  String get iptcFieldLocation => 'Sublocation';

  @override
  String get iptcFieldCity => 'City';

  @override
  String get iptcFieldState => 'State / Province';

  @override
  String get iptcFieldCountry => 'Country';

  @override
  String get iptcFieldCountryCode => 'ISO code';

  @override
  String get iptcFieldWorldRegion => 'World region';

  @override
  String get iptcFieldLocationId => 'Location ID';

  @override
  String get iptcFieldCreator => 'Creator';

  @override
  String get iptcFieldAuthorTitle => 'Job title';

  @override
  String get iptcFieldCreatorEmail => 'Creator email';

  @override
  String get iptcFieldCreatorWebsite => 'Creator website';

  @override
  String get iptcFieldCreatorAddress => 'Creator address';

  @override
  String get iptcFieldCreatorCity => 'Creator city';

  @override
  String get iptcFieldCreatorRegion => 'Creator state/region';

  @override
  String get iptcFieldCreatorPostalCode => 'Creator postcode';

  @override
  String get iptcFieldCreatorCountry => 'Creator country';

  @override
  String get iptcFieldCreatorPhone => 'Creator phone';

  @override
  String get iptcFieldCredit => 'Credit';

  @override
  String get iptcFieldSource => 'Source';

  @override
  String get iptcFieldCopyright => 'Copyright';

  @override
  String get iptcFieldCopyrightStatus => 'Copyright status';

  @override
  String get iptcFieldUsageTerms => 'Usage terms';

  @override
  String get iptcFieldWebStatement => 'Rights URL';

  @override
  String get iptcFieldInstructions => 'Instructions';

  @override
  String get iptcFieldJobId => 'Job ID / Transmission';

  @override
  String get iptcFieldImageSupplierName => 'Image supplier';

  @override
  String get iptcFieldImageSupplierId => 'Supplier ID';

  @override
  String get iptcFieldImageSupplierImageId => 'Supplier image ID';

  @override
  String get iptcFieldCategory => 'Category';

  @override
  String get iptcFieldSupplementalCategories => 'Supplemental categories';

  @override
  String get iptcFieldUrgency => 'Urgency';

  @override
  String get iptcFieldEditStatus => 'Edit status';

  @override
  String get iptcFieldDigImageGuid => 'Image GUID';

  @override
  String get iptcFieldModelReleaseStatus => 'Model release';

  @override
  String get iptcFieldModelReleaseIds => 'Model release IDs';

  @override
  String get iptcFieldPropertyReleaseStatus => 'Property release';

  @override
  String get iptcFieldPropertyReleaseIds => 'Property release IDs';

  @override
  String get iptcFieldAdditionalModelInfo => 'Additional model info';

  @override
  String get iptcFieldModelAge => 'Model age';

  @override
  String get iptcFieldMinorModelAgeDisclosure => 'Minor model age disclosure';

  @override
  String get iptcFieldDigitalSourceType => 'Source type';

  @override
  String get iptcFieldAiSystemUsed => 'AI system';

  @override
  String get iptcFieldAiSystemVersion => 'AI system version';

  @override
  String get iptcFieldAiPromptInfo => 'AI prompt';

  @override
  String get iptcFieldAiPromptWriter => 'AI prompt writer';

  @override
  String freeSpaceOnMount(String size, String mountPoint) {
    return '$size free on $mountPoint';
  }

  @override
  String get ingestTitle => 'Import photos';

  @override
  String get ingestStillSavingMarks =>
      'Still saving marks. Retry when syncing finishes.';

  @override
  String get ingestSectionSource => 'Source';

  @override
  String get ingestSectionDestination => 'Destination';

  @override
  String get ingestSectionNaming => 'Naming';

  @override
  String get ingestOnlyImportPicks => 'Only import picks';

  @override
  String ingestPicksFromFilteredGrid(int count) {
    return '$count from the filtered grid';
  }

  @override
  String ingestPicksFromOpenFolder(int count) {
    return '$count from the open folder';
  }

  @override
  String get ingestIncludeJpegs => 'Include JPEGs';

  @override
  String get ingestIncludeJpegsTooltip => 'Uncheck to import RAW files only';

  @override
  String get ingestIncludeVideos => 'Include videos';

  @override
  String get ingestIncludeVideosTooltip =>
      'Videos are copied alongside the photos';

  @override
  String get ingestDestHint => 'Choose where the photos are copied…';

  @override
  String get ingestVerifyChecksum =>
      'Verify each copy by checksum (recommended)';

  @override
  String get ingestBackupCheckbox =>
      'Also copy to a backup destination (always verified)';

  @override
  String get ingestBackupHint => 'Choose backup…';

  @override
  String ingestCardEntry(String name) {
    return '$name  •  card';
  }

  @override
  String get ingestSelectCardOrFolderHint => 'Select a card or folder';

  @override
  String ingestDaysHeader(int included, int total) {
    return 'Days on this card — $included of $total included';
  }

  @override
  String get ingestNewestDay => 'Newest day';

  @override
  String get ingestDaysAll => 'All';

  @override
  String get ingestDaysNone => 'None';

  @override
  String ingestMonthDay(String month, int day) {
    String _temp0 = intl.Intl.selectLogic(
      month,
      {
        '1': 'Jan $day',
        '2': 'Feb $day',
        '3': 'Mar $day',
        '4': 'Apr $day',
        '5': 'May $day',
        '6': 'Jun $day',
        '7': 'Jul $day',
        '8': 'Aug $day',
        '9': 'Sep $day',
        '10': 'Oct $day',
        '11': 'Nov $day',
        'other': 'Dec $day',
      },
    );
    return '$_temp0';
  }

  @override
  String ingestDayToday(String date) {
    return 'Today · $date';
  }

  @override
  String ingestDayYesterday(String date) {
    return 'Yesterday · $date';
  }

  @override
  String get ingestWholeDriveNotice =>
      'That looks like a whole drive. Choose a folder on it with Browse… (or insert a camera card) to scan.';

  @override
  String get ingestScanning => 'Scanning…';

  @override
  String ingestScanError(String error) {
    return 'Couldn\'t scan this source: $error';
  }

  @override
  String get ingestSelectSourceToScan => 'Select a card or folder to scan.';

  @override
  String get ingestNoMatchingPicks =>
      'No matching picks on this source. Turn off “Only import picks” to include other files.';

  @override
  String get ingestAllFilteredOut =>
      'Everything is filtered out — re-include a day or file type.';

  @override
  String get ingestNoPhotosFound => 'No photos found in the source.';

  @override
  String ingestUnreadableWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count items on the source couldn\'t be read and won\'t be imported. Don\'t format the card until you\'ve checked it.',
      one:
          '1 item on the source couldn\'t be read and won\'t be imported. Don\'t format the card until you\'ve checked it.',
    );
    return '$_temp0';
  }

  @override
  String ingestAndMoreBullet(int count) {
    return '• …and $count more';
  }

  @override
  String get ingestCheckingDestinations => 'Checking destinations…';

  @override
  String ingestCopyingProgress(
    int done,
    int total,
    String speed,
    String fileName,
  ) {
    return 'Copying $done / $total  ·  $speed  —  $fileName';
  }

  @override
  String get ingestSummaryCancelled => 'Import cancelled';

  @override
  String get ingestSummaryComplete => 'Import complete';

  @override
  String get ingestSummaryWithIssues => 'Import finished with issues';

  @override
  String get ingestStatCopiedVerified => 'Copied & verified';

  @override
  String get ingestStatCopiedBackupOnly => 'Copied (only the backup verified)';

  @override
  String get ingestStatCopiedNotVerified => 'Copied (not verified)';

  @override
  String get ingestStatSkipped => 'Already present (skipped)';

  @override
  String get ingestStatExcludedByFilters => 'Excluded by filters';

  @override
  String get ingestStatNotCopiedCancelled => 'Not copied (cancelled)';

  @override
  String get ingestStatConflicts => 'Conflicts (kept existing)';

  @override
  String get ingestStatStillBeingWritten =>
      'Still being written (import again)';

  @override
  String get ingestStatFailed => 'Failed';

  @override
  String get ingestStatUnreadable => 'Couldn\'t read on the source';

  @override
  String get ingestSummaryUnreadableWarning =>
      'Part of the source couldn\'t be read, so its files weren\'t imported. Don\'t format the card until you\'ve checked it.';

  @override
  String get ingestOpenInLibrary => 'Open in library';

  @override
  String get ingestCancelling => 'Cancelling…';

  @override
  String get ingestImporting => 'Importing…';

  @override
  String ingestImportPhotosButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Import $count photos',
      one: 'Import 1 photo',
    );
    return '$_temp0';
  }

  @override
  String get ingestFooterSelectSource => 'Select a source above';

  @override
  String get ingestFooterChooseDest => 'Choose a destination to import';

  @override
  String get ingestFooterChooseBackup => 'Choose the backup destination';

  @override
  String ingestFooterPlanSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos · $size',
      one: '1 photo · $size',
    );
    return '$_temp0';
  }

  @override
  String get exportSizeOriginal => 'Original';

  @override
  String get exportSizeCustom => 'Custom…';

  @override
  String exportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Export $count photos',
      one: 'Export 1 photo',
    );
    return '$_temp0';
  }

  @override
  String get exportLocalFolder => 'Local folder';

  @override
  String exportUploadToServer(String server, String protocol) {
    return 'Upload to $server ($protocol)';
  }

  @override
  String get exportKeepLocalCopy => 'Also keep a local copy';

  @override
  String get exportIntoOneFolder => 'Into one folder';

  @override
  String get exportSameFolderAsOriginals => 'Same folder as originals';

  @override
  String get exportSubfolderLabel => 'Subfolder';

  @override
  String get exportSubfolderHint => 'Exports (blank = alongside)';

  @override
  String get exportChooseFolderHint => 'Choose a folder…';

  @override
  String get exportOpenFolderWhenDone => 'Open folder when done';

  @override
  String get exportSectionSizeQuality => 'Size & quality';

  @override
  String get exportLongEdgeLabel => 'Long edge';

  @override
  String get exportQualityLabel => 'Quality';

  @override
  String get exportFormatLabel => 'Format';

  @override
  String get exportSharpenAfterResize => 'Sharpen after resize';

  @override
  String get exportLimitFileSize => 'Limit file size to';

  @override
  String get exportSectionOutput => 'Output';

  @override
  String exportOutputExample(String preview) {
    return 'e.g.  $preview';
  }

  @override
  String get exportEmbeddedPreviewNote =>
      'Embedded-preview export — the in-camera look (great for proofs/web), not a Capture One / Lightroom render.';

  @override
  String exportSubmitButton(int count) {
    return 'Export $count';
  }

  @override
  String exportSubmitUploadButton(int count) {
    return 'Export & upload $count';
  }

  @override
  String renameTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rename $count photos',
      one: 'Rename 1 photo',
    );
    return '$_temp0';
  }

  @override
  String get renameJobNameHint => 'Job name (the Job-name element)';

  @override
  String get renameSectionPreview => 'Preview';

  @override
  String renameAndMore(int count) {
    return '…and $count more';
  }

  @override
  String get renameInPlaceNote =>
      'Renames the files in place (with their .xmp sidecars). Name clashes get a _2, _3… suffix.';

  @override
  String renameSubmitButton(int count) {
    return 'Rename $count';
  }

  @override
  String get nameBuilderCustomiseFilenameFolders =>
      'Customise filename & folders';

  @override
  String get nameBuilderCustomiseFilename => 'Customise filename';

  @override
  String get nameBuilderFilenameLabel => 'Filename';

  @override
  String get nameBuilderFilenameHint => 'Type here, or insert elements below…';

  @override
  String get nameBuilderFolderLabel => 'Folder';

  @override
  String nameBuilderFolderHint(String example) {
    return 'Optional sub-folders, e.g. $example';
  }

  @override
  String get nameBuilderSectionElements => 'Elements';

  @override
  String get nameBuilderJobNameLabel => 'Job name';

  @override
  String get nameBuilderJobNameHint =>
      'e.g. Wedding-Anna (used by the Job-name element)';

  @override
  String get nameBuilderCustomPreset => 'Custom';

  @override
  String get nameBuilderPresetActionsTooltip => 'Preset actions';

  @override
  String get nameBuilderSaveAsNewPreset => 'Save as new preset…';

  @override
  String nameBuilderDeletePreset(String name) {
    return 'Delete \'$name\'';
  }

  @override
  String get nameBuilderExampleLabel => 'Example';

  @override
  String get nameBuilderGroupJob => 'Job';

  @override
  String get nameBuilderGroupDateTime => 'Date & time';

  @override
  String get nameBuilderGroupFile => 'File';

  @override
  String nameBuilderDigitsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count digits',
      one: '1 digit',
    );
    return '$_temp0';
  }

  @override
  String get nameBuilderSavePresetTitle => 'Save naming preset';

  @override
  String get namePresetKeepFilenames => 'Keep filenames';

  @override
  String get namePresetYearDateShoot => 'Year / date_shoot / name';

  @override
  String get namePresetYearMonth => 'Year / month / name';

  @override
  String get namePresetTimestamped => 'Timestamped';
}
