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
}
