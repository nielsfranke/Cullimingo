import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('fr'),
  ];

  /// Application name shown in the window title.
  ///
  /// In en, this message translates to:
  /// **'Cullimingo'**
  String get appTitle;

  /// Generic Cancel dialog button.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// Generic Apply dialog button.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get commonApply;

  /// Generic OK dialog button.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// Generic Close button.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// Button that opens a file or folder picker.
  ///
  /// In en, this message translates to:
  /// **'Choose…'**
  String get commonChooseEllipsis;

  /// Tooltip or button to remove an item from a list.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get commonRemove;

  /// Confirm button label in native file picker when adding an application.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get commonAdd;

  /// File type filter label for macOS application bundles.
  ///
  /// In en, this message translates to:
  /// **'Applications'**
  String get filePickerApplications;

  /// File type filter label for Windows executables.
  ///
  /// In en, this message translates to:
  /// **'Programs'**
  String get filePickerPrograms;

  /// Default placeholder in the short-name prompt dialog.
  ///
  /// In en, this message translates to:
  /// **'Customer / assignment name'**
  String get promptNameDefaultHint;

  /// Confirmation dialog title when pressing Escape in a modified form.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get discardChangesTitle;

  /// Confirmation dialog body when pressing Escape in a modified form.
  ///
  /// In en, this message translates to:
  /// **'Your changes have not been saved.'**
  String get discardChangesBody;

  /// Button that closes the form and drops unsaved edits.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discardChangesDiscard;

  /// Button that returns to the modified form.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get discardChangesKeepEditing;

  /// Tooltip and menu item for copying a photo's full file path.
  ///
  /// In en, this message translates to:
  /// **'Copy file path'**
  String get copyFilePathTooltip;

  /// Display name for no colour label on a photo.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get colorLabelNone;

  /// Display name for the red colour label.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get colorLabelRed;

  /// Display name for the yellow colour label.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get colorLabelYellow;

  /// Display name for the green colour label.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get colorLabelGreen;

  /// Display name for the blue colour label.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get colorLabelBlue;

  /// Display name for the purple colour label.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get colorLabelPurple;

  /// Loupe filmstrip dock position along the bottom edge.
  ///
  /// In en, this message translates to:
  /// **'Bottom'**
  String get filmstripPositionBottom;

  /// Loupe filmstrip dock position along the left edge.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get filmstripPositionLeft;

  /// Loupe filmstrip dock position along the right edge.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get filmstripPositionRight;

  /// Short name of the low-memory performance preset.
  ///
  /// In en, this message translates to:
  /// **'Lean'**
  String get perfPresetLeanLabel;

  /// One-line description of the Lean performance preset.
  ///
  /// In en, this message translates to:
  /// **'Lighter on memory, less sharp thumbnails'**
  String get perfPresetLeanBlurb;

  /// Short name of the balanced performance preset.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get perfPresetBalancedLabel;

  /// One-line description of the Balanced performance preset.
  ///
  /// In en, this message translates to:
  /// **'Sharp thumbnails, memory scaled to RAM'**
  String get perfPresetBalancedBlurb;

  /// Short name of the maximum performance preset.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get perfPresetMaxLabel;

  /// One-line description of the Max performance preset.
  ///
  /// In en, this message translates to:
  /// **'Keeps the most resident — fastest scroll-back'**
  String get perfPresetMaxBlurb;

  /// Badge next to the RAM-recommended performance preset.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get perfPresetRecommended;

  /// Subtext under a performance preset showing its blurb, thumbnail resolution in pixels, and RAM cache size in MB.
  ///
  /// In en, this message translates to:
  /// **'{blurb}  ·  {thumbPx}px · {ramMb}MB'**
  String perfPresetDetails(String blurb, int thumbPx, int ramMb);

  /// Error message when downloading an app update fails due to network.
  ///
  /// In en, this message translates to:
  /// **'The update could not be downloaded — check the connection.'**
  String get updateFailureNetwork;

  /// Error message when the GitHub release lacks a valid latest.json.
  ///
  /// In en, this message translates to:
  /// **'The release has no update information.'**
  String get updateFailureManifest;

  /// Error message when the release has no matching installer for this platform.
  ///
  /// In en, this message translates to:
  /// **'The release has no update package for this installation.'**
  String get updateFailureNoPackage;

  /// Error message when update signature or SHA-256 verification fails.
  ///
  /// In en, this message translates to:
  /// **'The downloaded update failed its signature check — not installed.'**
  String get updateFailureSignature;

  /// Error message when writing the update download to disk fails.
  ///
  /// In en, this message translates to:
  /// **'The update could not be saved — is the disk full?'**
  String get updateFailureDisk;

  /// Error message when the app lacks write permission to self-update.
  ///
  /// In en, this message translates to:
  /// **'Cullimingo is not allowed to replace itself in its folder.'**
  String get updateFailurePermission;

  /// Error shown when probing a destination folder times out.
  ///
  /// In en, this message translates to:
  /// **'The destination isn\'t responding (drive disconnected or network share hung?).'**
  String get destCheckNotResponding;

  /// Error shown when a remembered destination drive is no longer mounted at its expected mount point.
  ///
  /// In en, this message translates to:
  /// **'{folderName}: its drive isn\'t connected (expected at {mountPoint}). Connect it — or choose the folder again if it moved.'**
  String destCheckDriveDisconnectedRechoose(
    String folderName,
    String mountPoint,
  );

  /// Error shown when a destination under a removable-media or fstab mount point is not mounted.
  ///
  /// In en, this message translates to:
  /// **'{folderName}: its drive isn\'t connected (expected at {mountPoint}). Connect it and try again.'**
  String destCheckDriveDisconnectedRetry(String folderName, String mountPoint);

  /// Error shown when a required destination directory does not exist.
  ///
  /// In en, this message translates to:
  /// **'{folderName}: folder not found ({fullPath}). Is its drive connected?'**
  String destCheckFolderNotFound(String folderName, String fullPath);

  /// Error shown when a destination volume lacks free space for a copy/import run.
  ///
  /// In en, this message translates to:
  /// **'Not enough space on {mountPoint}: needs {needed}, {available} free.'**
  String destCheckNotEnoughSpace(
    String mountPoint,
    String needed,
    String available,
  );

  /// App bar title of the in-app log viewer screen.
  ///
  /// In en, this message translates to:
  /// **'Cullimingo Logs'**
  String get logsScreenTitle;

  /// Subtitle/legalese line in the About dialog.
  ///
  /// In en, this message translates to:
  /// **'Open-source · github.com/nielsfranke/Cullimingo'**
  String get aboutLegalese;

  /// Short app description in the About dialog.
  ///
  /// In en, this message translates to:
  /// **'A fast, cross-platform photo culling app. Ingest, cull, filter, export, hand off — speed is the product.'**
  String get aboutDescription;

  /// Title of the Settings dialog.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Settings navigation tab for general options.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsTabGeneral;

  /// Settings navigation tab for IPTC templates and code replacements.
  ///
  /// In en, this message translates to:
  /// **'Metadata'**
  String get settingsTabMetadata;

  /// Settings navigation tab for ContactSheet, external editors, and FTP/SFTP servers.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get settingsTabDelivery;

  /// Settings navigation tab for local MCP server settings.
  ///
  /// In en, this message translates to:
  /// **'AI access'**
  String get settingsTabAi;

  /// Settings navigation tab for version, logs, and licenses.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsTabAbout;

  /// Section heading in Settings > General.
  ///
  /// In en, this message translates to:
  /// **'Performance'**
  String get settingsSectionPerformance;

  /// Hint under the performance preset selector.
  ///
  /// In en, this message translates to:
  /// **'Applies the next time you start Cullimingo.'**
  String get settingsPerformanceRestartNote;

  /// Section heading in Settings > General.
  ///
  /// In en, this message translates to:
  /// **'Interface'**
  String get settingsSectionInterface;

  /// Label for the UI language dropdown in Settings > General > Interface.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageLabel;

  /// Language option that follows the operating system locale, falling back to English.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsLanguageSystem;

  /// Checkbox label in Settings > General > Interface.
  ///
  /// In en, this message translates to:
  /// **'Show button tooltips'**
  String get settingsShowTooltips;

  /// Checkbox label in Settings > General > Interface.
  ///
  /// In en, this message translates to:
  /// **'Auto-advance to the next photo after rating or flagging'**
  String get settingsAutoAdvance;

  /// Checkbox label in Settings > General > Interface.
  ///
  /// In en, this message translates to:
  /// **'Flash a confirmation over the loupe when you mark a photo'**
  String get settingsMarkConfirmation;

  /// Dropdown label in Settings > General > Interface.
  ///
  /// In en, this message translates to:
  /// **'Loupe filmstrip position'**
  String get settingsLoupeFilmstripPosition;

  /// Section heading in Settings > General.
  ///
  /// In en, this message translates to:
  /// **'RAW+JPEG pairs'**
  String get settingsSectionRawJpegPairs;

  /// Checkbox label in Settings > General > RAW+JPEG pairs.
  ///
  /// In en, this message translates to:
  /// **'Apply ratings, flags and colours to both files of a pair'**
  String get settingsPropagateMarksToPair;

  /// Section heading in Settings > General.
  ///
  /// In en, this message translates to:
  /// **'JPEG metadata'**
  String get settingsSectionJpegMetadata;

  /// Checkbox label in Settings > General > JPEG metadata.
  ///
  /// In en, this message translates to:
  /// **'Also write ratings, labels and keywords into JPEG files (for Lightroom Classic)'**
  String get settingsEmbedXmpInJpeg;

  /// Explanatory note under the embedded JPEG XMP checkbox.
  ///
  /// In en, this message translates to:
  /// **'Lightroom Classic ignores .xmp sidecars for JPEGs. With this on, Cullimingo also updates the XMP inside each JPEG you mark. The image data is never re-compressed, and the sidecar is still written.'**
  String get settingsEmbedXmpInJpegNote;

  /// Section heading in Settings > General for darktable compatibility.
  ///
  /// In en, this message translates to:
  /// **'darktable'**
  String get settingsSectionDarktable;

  /// Checkbox label in Settings > General > darktable.
  ///
  /// In en, this message translates to:
  /// **'Write sidecars the way darktable reads them'**
  String get settingsDarktableSidecars;

  /// Explanatory note under the darktable sidecars checkbox.
  ///
  /// In en, this message translates to:
  /// **'Marks go to IMG_0001.CR2.xmp instead of IMG_0001.xmp, a reject is saved as rating -1 and colour labels as darktable labels. darktable reads sidecars when it imports a folder, so cull first, then import (or turn on \"look for updated XMP files on startup\" in darktable). Lightroom and Capture One will no longer see new marks on RAW files.'**
  String get settingsDarktableSidecarsNote;

  /// Section heading in Settings > General.
  ///
  /// In en, this message translates to:
  /// **'Exposure brackets'**
  String get settingsSectionExposureBrackets;

  /// Checkbox label in Settings > General > Exposure brackets.
  ///
  /// In en, this message translates to:
  /// **'Apply ratings, flags and colours to the whole bracket'**
  String get settingsPropagateMarksToStack;

  /// Checkbox label in Settings > General > Exposure brackets.
  ///
  /// In en, this message translates to:
  /// **'Expand pulled-in client picks (Find / ContactSheet) to their brackets automatically'**
  String get settingsAutoExpandBrackets;

  /// Section heading in Settings > General.
  ///
  /// In en, this message translates to:
  /// **'Ingest'**
  String get settingsSectionIngest;

  /// Checkbox label in Settings > General > Ingest.
  ///
  /// In en, this message translates to:
  /// **'Open Import automatically when a memory card is inserted'**
  String get settingsAutoOpenImportOnCard;

  /// Section heading in Settings > General.
  ///
  /// In en, this message translates to:
  /// **'Startup'**
  String get settingsSectionStartup;

  /// Checkbox label in Settings > General > Startup.
  ///
  /// In en, this message translates to:
  /// **'Reopen last folders on startup'**
  String get settingsReopenLastFolders;

  /// Checkbox label in Settings > General > Startup.
  ///
  /// In en, this message translates to:
  /// **'Check for updates on startup'**
  String get settingsCheckForUpdates;

  /// Section heading in Settings > General.
  ///
  /// In en, this message translates to:
  /// **'Cache'**
  String get settingsSectionCache;

  /// Button in Settings > General > Cache.
  ///
  /// In en, this message translates to:
  /// **'Clear thumbnail cache'**
  String get settingsClearCache;

  /// Button label after the thumbnail cache has been cleared.
  ///
  /// In en, this message translates to:
  /// **'Thumbnail cache cleared'**
  String get settingsCacheCleared;

  /// Section heading in Settings > Metadata.
  ///
  /// In en, this message translates to:
  /// **'Metadata templates'**
  String get settingsSectionMetadataTemplates;

  /// Explanatory note in Settings > Metadata. Keep =code= literal.
  ///
  /// In en, this message translates to:
  /// **'Caption, credit, location… to stamp onto photos, saved as named templates you can switch per customer or assignment. Use {exampleVars}… variables and =code= replacements; the active template applies with the ⋮ menu, T, or automatically on ingest.'**
  String settingsMetadataTemplatesNote(String exampleVars);

  /// Dropdown placeholder when no metadata templates have been saved yet.
  ///
  /// In en, this message translates to:
  /// **'No saved templates'**
  String get settingsNoSavedTemplates;

  /// Tooltip and prompt dialog title for creating a new metadata template.
  ///
  /// In en, this message translates to:
  /// **'New template'**
  String get settingsNewTemplate;

  /// Tooltip and prompt dialog title for renaming a metadata template.
  ///
  /// In en, this message translates to:
  /// **'Rename template'**
  String get settingsRenameTemplate;

  /// Tooltip for deleting the active metadata template.
  ///
  /// In en, this message translates to:
  /// **'Delete template'**
  String get settingsDeleteTemplate;

  /// Button to create and edit the first metadata template.
  ///
  /// In en, this message translates to:
  /// **'Set up template…'**
  String get settingsSetUpTemplate;

  /// Button to edit an existing metadata template showing its name and number of configured fields.
  ///
  /// In en, this message translates to:
  /// **'Edit \"{name}\" ({count} fields)…'**
  String settingsEditTemplateWithCount(String name, int count);

  /// Button to open the code replacements editor when empty.
  ///
  /// In en, this message translates to:
  /// **'Code replacements…'**
  String get settingsCodeReplacements;

  /// Button to open the code replacements editor showing the entry count.
  ///
  /// In en, this message translates to:
  /// **'Code replacements ({count})…'**
  String settingsCodeReplacementsCount(int count);

  /// Button to open the hot codes editor when empty.
  ///
  /// In en, this message translates to:
  /// **'Hot codes…'**
  String get settingsHotCodes;

  /// Button to open the hot codes editor showing the entry count.
  ///
  /// In en, this message translates to:
  /// **'Hot codes ({count})…'**
  String settingsHotCodesCount(int count);

  /// Checkbox label in Settings > Metadata.
  ///
  /// In en, this message translates to:
  /// **'Apply to photos as they are ingested'**
  String get settingsApplyTemplateOnIngest;

  /// Section heading in Settings > Delivery for ContactSheet server settings.
  ///
  /// In en, this message translates to:
  /// **'ContactSheet'**
  String get settingsSectionContactSheet;

  /// Placeholder URL in Settings > Delivery > ContactSheet.
  ///
  /// In en, this message translates to:
  /// **'https://contactsheet.example.com'**
  String get settingsContactSheetUrlHint;

  /// Placeholder for the ContactSheet access token field.
  ///
  /// In en, this message translates to:
  /// **'Access token (cs_pat_…)'**
  String get settingsContactSheetTokenHint;

  /// Section heading in Settings > Delivery.
  ///
  /// In en, this message translates to:
  /// **'Send to editors'**
  String get settingsSectionSendToEditors;

  /// Explanatory note in Settings > Delivery > Send to editors.
  ///
  /// In en, this message translates to:
  /// **'Hand the selected photos to another app from the right-click menu; the first editor is {shortcut}.'**
  String settingsSendToEditorsNote(String shortcut);

  /// Button in Settings > Delivery to add an external editor.
  ///
  /// In en, this message translates to:
  /// **'Add editor…'**
  String get settingsAddEditor;

  /// Windows-only button in Settings > Delivery to add a Microsoft Store app.
  ///
  /// In en, this message translates to:
  /// **'Add Store app…'**
  String get settingsAddStoreApp;

  /// Dialog title when picking a Windows Store app.
  ///
  /// In en, this message translates to:
  /// **'Add Store app'**
  String get settingsAddStoreAppTitle;

  /// Empty state in the Windows Store app picker dialog.
  ///
  /// In en, this message translates to:
  /// **'No Store apps with a command-line alias found.'**
  String get settingsNoStoreAppsFound;

  /// Section heading in Settings > Delivery for FTP/FTPS/SFTP servers.
  ///
  /// In en, this message translates to:
  /// **'Delivery servers'**
  String get settingsSectionDeliveryServers;

  /// Explanatory note in Settings > Delivery > Delivery servers.
  ///
  /// In en, this message translates to:
  /// **'FTP/FTPS/SFTP destinations the export dialog can upload to (wire/agency delivery). Passwords are stored in the system keychain, not in the settings file.'**
  String get settingsDeliveryServersNote;

  /// Tooltip for editing a delivery server.
  ///
  /// In en, this message translates to:
  /// **'Edit server'**
  String get settingsEditServer;

  /// Tooltip for removing a delivery server.
  ///
  /// In en, this message translates to:
  /// **'Remove server'**
  String get settingsRemoveServer;

  /// Button to add a new delivery server.
  ///
  /// In en, this message translates to:
  /// **'Add server…'**
  String get settingsAddServer;

  /// Version line in Settings > About.
  ///
  /// In en, this message translates to:
  /// **'Cullimingo · Version {version}'**
  String settingsVersionLine(String version);

  /// Button in Settings > About to open the in-app log viewer.
  ///
  /// In en, this message translates to:
  /// **'View logs'**
  String get settingsViewLogs;

  /// Button in Settings > About to reveal the log file in the OS file manager.
  ///
  /// In en, this message translates to:
  /// **'Show log file'**
  String get settingsShowLogFile;

  /// Button in Settings > About to open the About dialog.
  ///
  /// In en, this message translates to:
  /// **'About & licenses'**
  String get settingsAboutAndLicenses;

  /// Section heading in Settings > AI access.
  ///
  /// In en, this message translates to:
  /// **'AI access (MCP)'**
  String get mcpSectionTitle;

  /// Explanatory note in Settings > AI access.
  ///
  /// In en, this message translates to:
  /// **'Lets an AI assistant on this computer (Claude Code, Codex, …) use Cullimingo through MCP: open folders, list photos, select and mark them, and send to or pull from ContactSheet. Only reachable from this computer, and only with the key below. Uploads always ask you here first.'**
  String get mcpSectionDescription;

  /// Checkbox in Settings > AI access to enable the local MCP server.
  ///
  /// In en, this message translates to:
  /// **'Allow AI assistants to control Cullimingo'**
  String get mcpEnableCheckbox;

  /// Field label for the local MCP server port.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get mcpPortLabel;

  /// Status line when the local MCP server is running.
  ///
  /// In en, this message translates to:
  /// **'Listening on {url}'**
  String mcpStatusListening(String url);

  /// Status line while the local MCP server is starting.
  ///
  /// In en, this message translates to:
  /// **'Starting…'**
  String get mcpStatusStarting;

  /// Error shown in Settings > AI access when the chosen MCP port is already bound.
  ///
  /// In en, this message translates to:
  /// **'Port {port} is in use — is another Cullimingo window open? Pick another port.'**
  String mcpPortInUse(int port);

  /// Button to copy the claude mcp add command.
  ///
  /// In en, this message translates to:
  /// **'Copy Claude Code command'**
  String get mcpCopyClaudeCodeCommand;

  /// Button to copy the generic MCP JSON config snippet.
  ///
  /// In en, this message translates to:
  /// **'Copy JSON config'**
  String get mcpCopyJsonConfig;

  /// Button to regenerate the MCP bearer access key.
  ///
  /// In en, this message translates to:
  /// **'New key'**
  String get mcpNewKey;

  /// Confirmation note shown after copying the Claude Code MCP command.
  ///
  /// In en, this message translates to:
  /// **'Claude Code command copied — it contains the key, keep it private.'**
  String get mcpCopiedClaudeCode;

  /// Confirmation note shown after copying the MCP JSON config.
  ///
  /// In en, this message translates to:
  /// **'JSON config copied — it contains the key, keep it private.'**
  String get mcpCopiedJsonConfig;

  /// Hint under the New key button in Settings > AI access.
  ///
  /// In en, this message translates to:
  /// **'New key: connected assistants stop working until you copy the setup again.'**
  String get mcpNewKeyNote;

  /// Introductory line in the AI action approval dialog.
  ///
  /// In en, this message translates to:
  /// **'An AI assistant connected to Cullimingo asks for this:'**
  String get approvalIntro;

  /// Timeout note at the bottom of the AI approval dialog.
  ///
  /// In en, this message translates to:
  /// **'Declined automatically after {seconds} s.'**
  String approvalTimeoutNote(int seconds);

  /// Button to reject an AI assistant's request.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get approvalDecline;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
