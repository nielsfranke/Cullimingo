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

  /// Window button tooltip.
  ///
  /// In en, this message translates to:
  /// **'Minimize'**
  String get windowMinimize;

  /// Window button tooltip.
  ///
  /// In en, this message translates to:
  /// **'Maximize'**
  String get windowMaximize;

  /// Window button tooltip.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get windowRestore;

  /// Window button tooltip.
  ///
  /// In en, this message translates to:
  /// **'Close window'**
  String get windowClose;

  /// Restore the separate system title bar.
  ///
  /// In en, this message translates to:
  /// **'Use the system title bar after restart'**
  String get settingsSystemTitleBar;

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

  /// Interface theme in Settings > General.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// Dark interface.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// Light interface.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// Follow the system appearance.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// Background for the grid, loupe and comparison view.
  ///
  /// In en, this message translates to:
  /// **'Photo background'**
  String get settingsPhotoBackground;

  /// Original backgrounds for each view.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get photoBackgroundStandard;

  /// Black photo background.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get photoBackgroundBlack;

  /// Dark grey photo background.
  ///
  /// In en, this message translates to:
  /// **'Dark grey'**
  String get photoBackgroundDarkGrey;

  /// Halfway between black and white in sRGB.
  ///
  /// In en, this message translates to:
  /// **'Middle grey (50%)'**
  String get photoBackgroundMiddleGrey;

  /// Light grey photo background.
  ///
  /// In en, this message translates to:
  /// **'Light grey'**
  String get photoBackgroundLightGrey;

  /// White photo background.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get photoBackgroundWhite;

  /// Sort field and direction used when opening a new folder tab.
  ///
  /// In en, this message translates to:
  /// **'Default sort for new tabs'**
  String get settingsDefaultSort;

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

  /// Button in Settings > Delivery to add an editor by typing a command with parameters.
  ///
  /// In en, this message translates to:
  /// **'Enter command…'**
  String get settingsEnterEditorCommand;

  /// Title of the dialog for typing or editing an editor command.
  ///
  /// In en, this message translates to:
  /// **'Editor command'**
  String get editorCommandTitle;

  /// Hint in the optional name field of the editor command dialog.
  ///
  /// In en, this message translates to:
  /// **'Name in the menu (optional)'**
  String get editorCommandNameHint;

  /// Help text in the editor command dialog.
  ///
  /// In en, this message translates to:
  /// **'The paths of the selected photos are added automatically at the end, or where you write %f. Put paths with spaces in double quotes. Shortcuts such as ~ and environment variables don’t work here.'**
  String get editorCommandNote;

  /// Error when the editor command is empty.
  ///
  /// In en, this message translates to:
  /// **'Enter a command.'**
  String get editorCommandEmpty;

  /// Error when a quote in the editor command is not closed.
  ///
  /// In en, this message translates to:
  /// **'A quotation mark is not closed.'**
  String get editorCommandOpenQuote;

  /// Windows error when the editor command is a batch file.
  ///
  /// In en, this message translates to:
  /// **'Batch files (.bat, .cmd) can’t be used here. Enter the program itself.'**
  String get editorCommandBatchFile;

  /// Error when the photo placeholder %f (or %F) appears more than once in the editor command.
  ///
  /// In en, this message translates to:
  /// **'Use %f or %F only once.'**
  String get editorCommandTwoPlaceholders;

  /// Error when the same editor command is already configured.
  ///
  /// In en, this message translates to:
  /// **'This command is already in the list.'**
  String get editorCommandDuplicate;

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

  /// Generic Delete button or tooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// Generic Save button.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// Generic Done button.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// Tooltip for closing a bottom notice bar.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get commonDismiss;

  /// Action button to open a folder or card.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get commonOpen;

  /// Toolbar button and action button to open the Import dialog.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get commonImport;

  /// Confirm button in the Find photos by filename dialog.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get commonFind;

  /// Button dismissing the first-run welcome dialog.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get commonGotIt;

  /// macOS context menu / tooltip label to reveal a file in Finder.
  ///
  /// In en, this message translates to:
  /// **'Reveal in Finder'**
  String get revealInFinder;

  /// Windows context menu / tooltip label to reveal a file in File Explorer.
  ///
  /// In en, this message translates to:
  /// **'Show in Explorer'**
  String get showInExplorer;

  /// Linux context menu / tooltip label to reveal a file in the file manager.
  ///
  /// In en, this message translates to:
  /// **'Show in File Manager'**
  String get showInFileManager;

  /// Sort menu option: order photos by EXIF capture time.
  ///
  /// In en, this message translates to:
  /// **'Capture Time'**
  String get sortCaptureTime;

  /// Sort menu option: order photos by file modification time.
  ///
  /// In en, this message translates to:
  /// **'Modification Time'**
  String get sortModificationTime;

  /// Sort menu option: order photos by filename.
  ///
  /// In en, this message translates to:
  /// **'Filename'**
  String get sortFilename;

  /// Sort menu option: order photos by star rating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get sortRating;

  /// Sort menu option: order photos by colour label.
  ///
  /// In en, this message translates to:
  /// **'Color Class'**
  String get sortColorClass;

  /// Sort menu option: order photos by camera model.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get sortCamera;

  /// Sort menu option: order photos by lens model.
  ///
  /// In en, this message translates to:
  /// **'Lens'**
  String get sortLens;

  /// Sort menu option: order photos by pixel width.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get sortWidth;

  /// Sort menu option: order photos by pixel height.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get sortHeight;

  /// Tooltip on the sort field dropdown in the top bar.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortByTooltip;

  /// Tooltip when sort order is ascending.
  ///
  /// In en, this message translates to:
  /// **'Ascending'**
  String get sortAscendingTooltip;

  /// Tooltip when sort order is descending.
  ///
  /// In en, this message translates to:
  /// **'Descending'**
  String get sortDescendingTooltip;

  /// Title on the left of the top toolbar.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get topBarLibrary;

  /// Photo count shown next to Library in the top bar.
  ///
  /// In en, this message translates to:
  /// **'{count} photos'**
  String topBarPhotoCount(int count);

  /// Tooltip on the search icon in the top bar.
  ///
  /// In en, this message translates to:
  /// **'Find by filename ({shortcut})'**
  String topBarFindByFilenameTooltip(String shortcut);

  /// Tooltip on the inspector toggle button when open.
  ///
  /// In en, this message translates to:
  /// **'Hide info (I)'**
  String get topBarHideInfoTooltip;

  /// Tooltip on the inspector toggle button when closed.
  ///
  /// In en, this message translates to:
  /// **'Show info (I)'**
  String get topBarShowInfoTooltip;

  /// Tooltip when the sub-folders toggle is enabled.
  ///
  /// In en, this message translates to:
  /// **'Open folder: including sub-folders'**
  String get topBarSubfoldersIncludedTooltip;

  /// Tooltip when the sub-folders toggle is disabled.
  ///
  /// In en, this message translates to:
  /// **'Open folder: top level only'**
  String get topBarSubfoldersTopOnlyTooltip;

  /// Button label to open a folder in the top bar and empty state.
  ///
  /// In en, this message translates to:
  /// **'Open folder'**
  String get topBarOpenFolder;

  /// Tooltip on the Open folder button.
  ///
  /// In en, this message translates to:
  /// **'Open folder ({shortcut})'**
  String topBarOpenFolderTooltip(String shortcut);

  /// Tooltip on the keyboard icon in the top bar.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts (?)'**
  String get topBarShortcutsTooltip;

  /// Tooltip on the overflow menu button in the top bar.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get topBarMoreTooltip;

  /// More menu item to open the compare view.
  ///
  /// In en, this message translates to:
  /// **'Compare selected (C)'**
  String get moreCompareSelected;

  /// More menu item to add exposure bracket siblings to the selection.
  ///
  /// In en, this message translates to:
  /// **'Expand selection to bracket (G)'**
  String get moreExpandBrackets;

  /// Checkable More menu item toggling bracket mark propagation.
  ///
  /// In en, this message translates to:
  /// **'Apply marks to whole bracket'**
  String get moreApplyMarksToBracket;

  /// Checkable More menu item toggling RAW+JPEG pair mark propagation.
  ///
  /// In en, this message translates to:
  /// **'Apply marks to RAW+JPEG pair'**
  String get moreApplyMarksToPair;

  /// More menu item and dialog title for finding visually similar photos.
  ///
  /// In en, this message translates to:
  /// **'Find similar photos'**
  String get moreFindSimilar;

  /// More menu item to clear similarity groups.
  ///
  /// In en, this message translates to:
  /// **'Clear similar grouping'**
  String get moreClearSimilar;

  /// More menu item to open the keyword editor.
  ///
  /// In en, this message translates to:
  /// **'Edit keywords (K)'**
  String get moreEditKeywords;

  /// More menu item and toolbar tooltip to open the IPTC metadata editor.
  ///
  /// In en, this message translates to:
  /// **'Edit metadata (M)'**
  String get moreEditMetadata;

  /// More menu item to stamp the active metadata template.
  ///
  /// In en, this message translates to:
  /// **'Apply metadata template (T)'**
  String get moreApplyTemplate;

  /// More menu and context menu item to reverse-geocode selected photos.
  ///
  /// In en, this message translates to:
  /// **'Fill location from GPS'**
  String get moreFillLocationFromGps;

  /// More menu item to load a CSV/TXT filename selection list.
  ///
  /// In en, this message translates to:
  /// **'Import selection list…'**
  String get moreImportSelectionList;

  /// More menu item to open the ContactSheet dialog.
  ///
  /// In en, this message translates to:
  /// **'ContactSheet…'**
  String get moreContactSheet;

  /// More menu item to rescan the active folder and its sidecars.
  ///
  /// In en, this message translates to:
  /// **'Refresh folder ({shortcut})'**
  String moreRefreshFolder(String shortcut);

  /// More menu item to re-read XMP sidecars from disk.
  ///
  /// In en, this message translates to:
  /// **'Re-sync sidecars from disk'**
  String get moreResyncSidecars;

  /// More menu item to check for XMP files without a matching photo.
  ///
  /// In en, this message translates to:
  /// **'Find orphaned XMP files…'**
  String get moreFindOrphanedXmps;

  /// More menu item to embed XMP marks into JPEG files for Lightroom Classic.
  ///
  /// In en, this message translates to:
  /// **'Write marks into JPEG files…'**
  String get moreWriteMarksIntoJpegs;

  /// More menu item to move rejected photos to Trash.
  ///
  /// In en, this message translates to:
  /// **'Delete rejected photos… ({shortcut})'**
  String moreDeleteRejected(String shortcut);

  /// Tooltip on the syncing indicator in the top bar.
  ///
  /// In en, this message translates to:
  /// **'Writing marks to XMP sidecars'**
  String get syncIndicatorTooltip;

  /// Compact status showing how many sidecar writes are in flight.
  ///
  /// In en, this message translates to:
  /// **'Syncing {count}…'**
  String syncIndicatorText(int count);

  /// Tooltip on the bookmark menu button in the top bar.
  ///
  /// In en, this message translates to:
  /// **'Saved selections'**
  String get savedSelectionsTooltip;

  /// Menu item to save the current photo selection under a name.
  ///
  /// In en, this message translates to:
  /// **'Save current selection…'**
  String get savedSelectionsSaveCurrent;

  /// Tooltip on the + button in the tab bar when there are no recent folders.
  ///
  /// In en, this message translates to:
  /// **'Open another folder'**
  String get tabBarOpenAnotherTooltip;

  /// Tooltip on the + button in the tab bar when recent folders exist.
  ///
  /// In en, this message translates to:
  /// **'Open folder / recent'**
  String get tabBarOpenOrRecentTooltip;

  /// Menu item in the tab bar's + menu.
  ///
  /// In en, this message translates to:
  /// **'Open folder…'**
  String get tabBarOpenFolderEllipsis;

  /// Subtitle on the empty start screen.
  ///
  /// In en, this message translates to:
  /// **'Open a folder of RAWs or JPEGs to start culling'**
  String get emptyTagline;

  /// Version line at the bottom of the empty start screen.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String emptyVersion(String version);

  /// Message shown when the active filter hides all photos.
  ///
  /// In en, this message translates to:
  /// **'No photos match the current filter'**
  String get noMatchesMessage;

  /// Button to reset all active filters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get noMatchesClearFilters;

  /// Unfiltered photo count in the bottom status bar.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo} other{{count} photos}}'**
  String statusBarTotalPhotos(int count);

  /// Filtered photo count in the bottom status bar.
  ///
  /// In en, this message translates to:
  /// **'{filtered} of {total} photos'**
  String statusBarFilteredOfTotal(int filtered, int total);

  /// Selection count in the bottom status bar.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String statusBarSelected(int count);

  /// Selection count when some selected photos are hidden by the active filter.
  ///
  /// In en, this message translates to:
  /// **'{count} selected ({hidden} hidden by filter)'**
  String statusBarSelectedHidden(int count, int hidden);

  /// Multi-photo selection count in the status bar with Escape hint.
  ///
  /// In en, this message translates to:
  /// **'{count} selected · Esc clears'**
  String statusBarSelectedBatch(int count);

  /// Multi-photo selection count with hidden-by-filter note and Escape hint.
  ///
  /// In en, this message translates to:
  /// **'{count} selected ({hidden} hidden by filter) · Esc clears'**
  String statusBarSelectedBatchHidden(int count, int hidden);

  /// Export button label when photos are selected.
  ///
  /// In en, this message translates to:
  /// **'Export {count} selected'**
  String statusBarExportSelected(int count);

  /// Export button label when exporting the filtered grid.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Export 1 photo} other{Export {count} photos}}'**
  String statusBarExportPhotos(int count);

  /// Tooltip on the bottom status bar's Export button.
  ///
  /// In en, this message translates to:
  /// **'Export ({shortcut})'**
  String statusBarExportTooltip(String shortcut);

  /// Progress card verb while rendering/exporting photos.
  ///
  /// In en, this message translates to:
  /// **'Exporting'**
  String get jobVerbExporting;

  /// Progress card verb while uploading photos.
  ///
  /// In en, this message translates to:
  /// **'Uploading'**
  String get jobVerbUploading;

  /// Progress card verb while preparing a ContactSheet gallery.
  ///
  /// In en, this message translates to:
  /// **'Preparing'**
  String get jobVerbPreparing;

  /// Progress card verb while rendering photos for upload.
  ///
  /// In en, this message translates to:
  /// **'Rendering'**
  String get jobVerbRendering;

  /// Progress card verb while fetching client marks from ContactSheet.
  ///
  /// In en, this message translates to:
  /// **'Pulling'**
  String get jobVerbPulling;

  /// Progress card verb while applying pulled marks.
  ///
  /// In en, this message translates to:
  /// **'Applying'**
  String get jobVerbApplying;

  /// Progress card verb while hashing photos to find similar groups.
  ///
  /// In en, this message translates to:
  /// **'Finding similar'**
  String get jobVerbFindingSimilar;

  /// Progress card verb while copying photos to a folder.
  ///
  /// In en, this message translates to:
  /// **'Copying'**
  String get jobVerbCopying;

  /// Progress card verb while moving photos to a folder.
  ///
  /// In en, this message translates to:
  /// **'Moving'**
  String get jobVerbMoving;

  /// Progress line inside the floating background-job card.
  ///
  /// In en, this message translates to:
  /// **'{verb} {done} of {total}…'**
  String jobProgressLabel(String verb, int done, int total);

  /// Tooltip on the keywords button when the photo has no keywords.
  ///
  /// In en, this message translates to:
  /// **'Keywords (K)'**
  String get cullToolbarKeywordsTooltip;

  /// Tooltip on the keywords button listing the photo's keywords.
  ///
  /// In en, this message translates to:
  /// **'Keywords: {keywords}'**
  String cullToolbarKeywordsListTooltip(String keywords);

  /// Tooltip and menu label for rotating counter-clockwise.
  ///
  /// In en, this message translates to:
  /// **'Rotate left'**
  String get cullToolbarRotateLeft;

  /// Tooltip and menu label for rotating clockwise.
  ///
  /// In en, this message translates to:
  /// **'Rotate right'**
  String get cullToolbarRotateRight;

  /// Tooltip on a rating star button (1 to 5).
  ///
  /// In en, this message translates to:
  /// **'Rate {stars}'**
  String cullToolbarRateN(int stars);

  /// Tooltip and label for the pick flag.
  ///
  /// In en, this message translates to:
  /// **'Pick'**
  String get cullToolbarPick;

  /// Tooltip for the pick button with shortcut hint.
  ///
  /// In en, this message translates to:
  /// **'Pick (P)'**
  String get cullToolbarPickShortcut;

  /// Tooltip and label for the reject flag.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get cullToolbarReject;

  /// Tooltip for the reject button with shortcut hint.
  ///
  /// In en, this message translates to:
  /// **'Reject (X)'**
  String get cullToolbarRejectShortcut;

  /// Tooltip for a colour swatch button showing its shortcut digit.
  ///
  /// In en, this message translates to:
  /// **'{color} ({key})'**
  String cullToolbarColorWithKey(String color, String key);

  /// Tooltip on the yellow conflict icon on a photo thumbnail.
  ///
  /// In en, this message translates to:
  /// **'Sidecar changed outside Cullimingo (resolved newest-wins)'**
  String get photoCellXmpConflictTooltip;

  /// Tooltip on the crop icon on a photo thumbnail.
  ///
  /// In en, this message translates to:
  /// **'Cropped in Lightroom / Camera Raw'**
  String get photoCellCroppedTooltip;

  /// Hover action tooltip on a photo thumbnail.
  ///
  /// In en, this message translates to:
  /// **'Edit metadata'**
  String get photoCellEditMetadataTooltip;

  /// Header at the top of the right-click context menu when multiple photos are targeted.
  ///
  /// In en, this message translates to:
  /// **'{count} photos'**
  String contextMenuPhotoCount(int count);

  /// Context menu item to edit IPTC metadata.
  ///
  /// In en, this message translates to:
  /// **'Edit metadata…'**
  String get contextMenuEditMetadata;

  /// Context menu item to edit keywords.
  ///
  /// In en, this message translates to:
  /// **'Edit keywords…'**
  String get contextMenuEditKeywords;

  /// Context menu item and shortcut action label to apply the saved metadata template.
  ///
  /// In en, this message translates to:
  /// **'Apply metadata template'**
  String get contextMenuApplyTemplate;

  /// Context menu item and shortcut action label to include bracket siblings.
  ///
  /// In en, this message translates to:
  /// **'Expand selection to bracket'**
  String get contextMenuExpandBrackets;

  /// Context menu item to copy the focused photo's marks to its bracket.
  ///
  /// In en, this message translates to:
  /// **'Apply marks to bracket'**
  String get contextMenuApplyMarksToBracket;

  /// Context menu item to manually group selected photos into a bracket.
  ///
  /// In en, this message translates to:
  /// **'Stack as bracket'**
  String get contextMenuStackAsBracket;

  /// Context menu item to manually unstack photos from a bracket.
  ///
  /// In en, this message translates to:
  /// **'Remove from bracket'**
  String get contextMenuRemoveFromBracket;

  /// Context menu item and shortcut action label to rename photos.
  ///
  /// In en, this message translates to:
  /// **'Rename…'**
  String get contextMenuRename;

  /// Context menu item to copy photos to another folder.
  ///
  /// In en, this message translates to:
  /// **'Copy to folder…'**
  String get contextMenuCopyToFolder;

  /// Context menu item to move photos to another folder.
  ///
  /// In en, this message translates to:
  /// **'Move to folder…'**
  String get contextMenuMoveToFolder;

  /// Context menu item to open the Export dialog.
  ///
  /// In en, this message translates to:
  /// **'Export…'**
  String get contextMenuExport;

  /// Context menu item to upload photos to ContactSheet.
  ///
  /// In en, this message translates to:
  /// **'Send to ContactSheet…'**
  String get contextMenuSendToContactSheet;

  /// Context menu item to fetch client marks from ContactSheet.
  ///
  /// In en, this message translates to:
  /// **'Pull marks from ContactSheet…'**
  String get contextMenuPullFromContactSheet;

  /// Context menu item to open the photo with the OS default application.
  ///
  /// In en, this message translates to:
  /// **'Open in default app'**
  String get contextMenuOpenInDefaultApp;

  /// Context menu item to send selected photos to a configured external editor.
  ///
  /// In en, this message translates to:
  /// **'Open in {editor}'**
  String contextMenuOpenInEditor(String editor);

  /// Context menu item to move selected photos to Trash.
  ///
  /// In en, this message translates to:
  /// **'Delete…'**
  String get contextMenuDelete;

  /// Placeholder text in the loupe when an image cannot be decoded.
  ///
  /// In en, this message translates to:
  /// **'Can’t display this file'**
  String get loupeCantDisplayFile;

  /// Tooltip on the play button for videos in the loupe.
  ///
  /// In en, this message translates to:
  /// **'Open in system player'**
  String get loupeOpenInSystemPlayer;

  /// Tooltip on the crop toggle button in the loupe when active.
  ///
  /// In en, this message translates to:
  /// **'Hide crop outline'**
  String get loupeHideCropOutline;

  /// Tooltip on the crop toggle button in the loupe when inactive.
  ///
  /// In en, this message translates to:
  /// **'Show crop outline'**
  String get loupeShowCropOutline;

  /// Tooltip on the close button in the loupe.
  ///
  /// In en, this message translates to:
  /// **'Close loupe (Esc)'**
  String get loupeCloseTooltip;

  /// Tooltip on the filmstrip toggle button when visible.
  ///
  /// In en, this message translates to:
  /// **'Hide filmstrip'**
  String get loupeHideFilmstrip;

  /// Tooltip on the filmstrip toggle button when hidden.
  ///
  /// In en, this message translates to:
  /// **'Show filmstrip'**
  String get loupeShowFilmstrip;

  /// Tooltip on the analysis overlays menu button in the loupe.
  ///
  /// In en, this message translates to:
  /// **'Analysis overlays'**
  String get loupeAnalysisOverlaysTooltip;

  /// Menu item to toggle the RGB histogram in the loupe.
  ///
  /// In en, this message translates to:
  /// **'Histogram'**
  String get loupeOverlayHistogram;

  /// Menu item to toggle highlight/shadow clipping warnings in the loupe.
  ///
  /// In en, this message translates to:
  /// **'Clipping warnings'**
  String get loupeOverlayClipping;

  /// Menu item to toggle the focus peaking overlay in the loupe.
  ///
  /// In en, this message translates to:
  /// **'Focus peaking'**
  String get loupeOverlayFocusPeaking;

  /// Zoom preset button to fit the whole photo in the viewport (loupe and compare view).
  ///
  /// In en, this message translates to:
  /// **'Fit'**
  String get loupeZoomFit;

  /// Brief overlay confirmation in the loupe when clearing a photo's star rating.
  ///
  /// In en, this message translates to:
  /// **'No rating'**
  String get loupeFlashNoRating;

  /// Brief overlay confirmation in the loupe when flagging a photo as rejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get loupeFlashRejected;

  /// Brief overlay confirmation in the loupe when clearing a pick/reject flag.
  ///
  /// In en, this message translates to:
  /// **'Flag cleared'**
  String get loupeFlashFlagCleared;

  /// Brief overlay confirmation in the loupe when clearing a colour label.
  ///
  /// In en, this message translates to:
  /// **'Colour cleared'**
  String get loupeFlashColorCleared;

  /// Header in the compare overlay showing how many photos are compared.
  ///
  /// In en, this message translates to:
  /// **'Compare {count} photos'**
  String compareTitle(int count);

  /// Tooltip on the link button in compare view when zoom is linked.
  ///
  /// In en, this message translates to:
  /// **'Zoom linked across tiles — click to zoom tiles separately'**
  String get compareZoomLinkedTooltip;

  /// Tooltip on the link button in compare view when zoom is unlinked.
  ///
  /// In en, this message translates to:
  /// **'Zoom separate per tile — click to link'**
  String get compareZoomSeparateTooltip;

  /// One-line keyboard and mouse hint bar at the top of the compare view.
  ///
  /// In en, this message translates to:
  /// **'Wheel zooms · Z fit/100% · drag pans · arrows focus · Esc closes'**
  String get compareHints;

  /// Tooltip on the close button in the compare view.
  ///
  /// In en, this message translates to:
  /// **'Close compare (Esc)'**
  String get compareCloseTooltip;

  /// Tooltip on the close button on a single tile in the compare view.
  ///
  /// In en, this message translates to:
  /// **'Remove from compare'**
  String get compareRemoveTileTooltip;

  /// Label for strict similarity sensitivity.
  ///
  /// In en, this message translates to:
  /// **'Strict'**
  String get similarityStrictLabel;

  /// Description for strict similarity sensitivity.
  ///
  /// In en, this message translates to:
  /// **'Near-duplicates only'**
  String get similarityStrictBlurb;

  /// Label for balanced similarity sensitivity.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get similarityBalancedLabel;

  /// Description for balanced similarity sensitivity.
  ///
  /// In en, this message translates to:
  /// **'Same subject / burst'**
  String get similarityBalancedBlurb;

  /// Label for loose similarity sensitivity.
  ///
  /// In en, this message translates to:
  /// **'Loose'**
  String get similarityLooseLabel;

  /// Description for loose similarity sensitivity.
  ///
  /// In en, this message translates to:
  /// **'Similar scenes'**
  String get similarityLooseBlurb;

  /// Section label in the Find similar photos dialog.
  ///
  /// In en, this message translates to:
  /// **'Sensitivity'**
  String get findSimilarSensitivityLabel;

  /// Primary confirm button in the Find similar photos dialog.
  ///
  /// In en, this message translates to:
  /// **'Find similar'**
  String get findSimilarConfirmButton;

  /// Confirmation dialog title when deleting rejected photos.
  ///
  /// In en, this message translates to:
  /// **'Delete rejected photos'**
  String get deleteRejectsTitle;

  /// Confirmation dialog title when deleting selected photos.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete photo} other{Delete {count} photos}}'**
  String deleteSelectedTitle(int count);

  /// Body of the Move rejected photos to Trash confirmation dialog (without darktable duplicate warning).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Move 1 rejected photo to the Trash?\n\nYou can restore the originals and their main XMP files from the Trash.} other{Move {count} rejected photos to the Trash?\n\nYou can restore the originals and their main XMP files from the Trash.}}'**
  String deleteRejectsBody(int count);

  /// Body of the Move selected photos to Trash confirmation dialog (without darktable duplicate warning).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Move 1 photo to the Trash?\n\nYou can restore the originals and their main XMP files from the Trash.} other{Move {count} photos to the Trash?\n\nYou can restore the originals and their main XMP files from the Trash.}}'**
  String deleteSelectedBody(int count);

  /// Extra paragraph shown in the delete confirmation dialog when affected photos have darktable duplicate sidecars.
  ///
  /// In en, this message translates to:
  /// **'{duplicates, plural, =1{Removing the original affects all its darktable versions (1 duplicate). The numbered XMP files stay in the folder. To remove a single duplicate, use darktable.} other{Removing the original affects all its darktable versions ({duplicates} duplicates). The numbered XMP files stay in the folder. To remove a single duplicate, use darktable.}}'**
  String deleteDarktableDuplicatesWarning(int duplicates);

  /// Confirm button in the Move to Trash confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Move to Trash'**
  String get deleteMoveToTrashButton;

  /// Dialog title when moving photos to the OS Trash fails.
  ///
  /// In en, this message translates to:
  /// **'Trash not available'**
  String get trashUnavailableTitle;

  /// Default explanation when the OS refused to trash photos.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo couldn\'t be moved to the Trash — the file may be open in another app, or its drive or network share has no Trash.} other{{count} photos couldn\'t be moved to the Trash — the file may be open in another app, or its drive or network share has no Trash.}}'**
  String trashUnavailableDefaultReason(int count);

  /// Second paragraph of the Trash not available dialog offering the _Rejected folder fallback.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Move it into a \"{folder}\" folder next to the photo instead? Nothing is deleted: Cullimingo skips that folder, and you can empty it or move photos back whenever you like.} other{Move them into a \"{folder}\" folder next to the photos instead? Nothing is deleted: Cullimingo skips that folder, and you can empty it or move photos back whenever you like.}}'**
  String trashUnavailableFallbackOffer(int count, String folder);

  /// Button in Trash not available dialog that leads to permanent deletion confirmation.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently…'**
  String get trashUnavailableDeletePermanentlyEllipsis;

  /// Primary button in Trash not available dialog to move files to _Rejected.
  ///
  /// In en, this message translates to:
  /// **'Move to {folder}'**
  String trashUnavailableMoveToFolder(String folder);

  /// Second confirmation dialog title before irreversible deletion.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete 1 photo permanently?} other{Delete {count} photos permanently?}}'**
  String deletePermanentlyTitle(int count);

  /// Second confirmation dialog body before irreversible deletion.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The photo and its .xmp sidecar are deleted right away. This cannot be undone.} other{The photos and their .xmp sidecars are deleted right away. This cannot be undone.}}'**
  String deletePermanentlyBody(int count);

  /// Destructive confirm button for permanent deletion.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get deletePermanentlyButton;

  /// Title of the orphaned XMP files report dialog.
  ///
  /// In en, this message translates to:
  /// **'Orphaned XMP files'**
  String get orphanXmpTitle;

  /// Scope heading when orphaned XMP check includes subfolders.
  ///
  /// In en, this message translates to:
  /// **'Folder and subfolders'**
  String get orphanXmpScopeRecursive;

  /// Scope heading when orphaned XMP check excludes subfolders.
  ///
  /// In en, this message translates to:
  /// **'This folder only'**
  String get orphanXmpScopeTopOnly;

  /// Warning shown when part of the folder could not be read during the orphaned XMP scan.
  ///
  /// In en, this message translates to:
  /// **'Scan incomplete. No results shown.'**
  String get orphanXmpScanIncomplete;

  /// Summary count in the orphaned XMP files dialog.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No orphaned XMP files found.} =1{1 file has no matching photo in its folder.} other{{count} files have no matching photo in their folders.}}'**
  String orphanXmpResultCount(int count);

  /// Helpful note shown when orphaned XMP files are found.
  ///
  /// In en, this message translates to:
  /// **'The photo may have been moved, renamed or sent to the Trash. Check the _Rejected folder too.'**
  String get orphanXmpHintMoved;

  /// Explanation of which XMP files are checked.
  ///
  /// In en, this message translates to:
  /// **'Checks sidecars such as IMG.CR2.xmp and IMG_01.CR2.xmp. Plain IMG.xmp files are skipped. No files are changed.'**
  String get orphanXmpMethodNote;

  /// Error text when the orphaned XMP future fails.
  ///
  /// In en, this message translates to:
  /// **'Could not check the folder. Try again.'**
  String get orphanXmpCouldNotCheck;

  /// Loading label while scanning for orphaned XMP files.
  ///
  /// In en, this message translates to:
  /// **'Checking XMP files…'**
  String get orphanXmpChecking;

  /// Per-file note in the orphaned XMP dialog when only one expected photo filename exists.
  ///
  /// In en, this message translates to:
  /// **'No match for {filename}'**
  String orphanXmpNoMatchOne(String filename);

  /// Per-file note in the orphaned XMP dialog for a numbered darktable version XMP.
  ///
  /// In en, this message translates to:
  /// **'No match for {filename} or {originalFilename}'**
  String orphanXmpNoMatchTwo(String filename, String originalFilename);

  /// Section title in the keyboard shortcuts cheat sheet and editor.
  ///
  /// In en, this message translates to:
  /// **'Rate, flag & label'**
  String get shortcutGroupRateFlagLabel;

  /// Section title in the keyboard shortcuts cheat sheet and editor.
  ///
  /// In en, this message translates to:
  /// **'View & select'**
  String get shortcutGroupViewSelect;

  /// Section title in the keyboard shortcuts cheat sheet and editor.
  ///
  /// In en, this message translates to:
  /// **'Loupe overlays'**
  String get shortcutGroupLoupeOverlays;

  /// Section title for fixed shortcuts in the keyboard shortcuts cheat sheet.
  ///
  /// In en, this message translates to:
  /// **'Navigation & app'**
  String get shortcutGroupNavigationApp;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Clear rating'**
  String get shortcutActionClearRating;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Colour: red'**
  String get shortcutActionColorRed;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Colour: yellow'**
  String get shortcutActionColorYellow;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Colour: green'**
  String get shortcutActionColorGreen;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Colour: blue'**
  String get shortcutActionColorBlue;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Colour: purple'**
  String get shortcutActionColorPurple;

  /// Rebindable shortcut action name to toggle photo selection.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get shortcutActionSelect;

  /// Rebindable shortcut action name to open or close the loupe.
  ///
  /// In en, this message translates to:
  /// **'Loupe'**
  String get shortcutActionLoupe;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Compare selected'**
  String get shortcutActionCompare;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Compare focused photo\'s group'**
  String get shortcutActionCompareBurst;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Info inspector'**
  String get shortcutActionInspector;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Edit keywords'**
  String get shortcutActionKeywords;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Loupe zoom: Fit / 100%'**
  String get shortcutActionZoomToggle;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Loupe: histogram'**
  String get shortcutActionToggleHistogram;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Loupe: clipping warning'**
  String get shortcutActionToggleClipping;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Loupe: focus peaking'**
  String get shortcutActionToggleFocusPeaking;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Loupe zoom: Fit'**
  String get shortcutActionZoomFit;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Loupe zoom: 50%'**
  String get shortcutActionZoom50;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Loupe zoom: 100%'**
  String get shortcutActionZoom100;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Loupe zoom: 200%'**
  String get shortcutActionZoom200;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Show: all / RAW / JPEG'**
  String get shortcutActionCycleFileType;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Show: RAW only'**
  String get shortcutActionShowRawOnly;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Show: JPEG only'**
  String get shortcutActionShowJpegOnly;

  /// Rebindable keyboard action for the grid, loupe and comparison.
  ///
  /// In en, this message translates to:
  /// **'Cycle photo background'**
  String get shortcutActionCyclePhotoBackground;

  /// Rebindable shortcut action name.
  ///
  /// In en, this message translates to:
  /// **'Stack brackets (one per bracket)'**
  String get shortcutActionStackBrackets;

  /// Display name of the Ctrl key (Windows and Linux).
  ///
  /// In en, this message translates to:
  /// **'Ctrl'**
  String get shortcutKeyCtrl;

  /// Display name of the Shift key (Windows and Linux).
  ///
  /// In en, this message translates to:
  /// **'Shift'**
  String get shortcutKeyShift;

  /// Display name of the Escape key.
  ///
  /// In en, this message translates to:
  /// **'Esc'**
  String get shortcutKeyEsc;

  /// The byte symbol, as in KB, MB and GB; French uses 'o' (Ko, Mo, Go).
  ///
  /// In en, this message translates to:
  /// **'B'**
  String get byteUnit;

  /// Display name of the Space key in the shortcuts UI.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get shortcutKeySpace;

  /// Display name of the Backspace key in the shortcuts UI.
  ///
  /// In en, this message translates to:
  /// **'Backspace'**
  String get shortcutKeyBackspace;

  /// Display name of the Delete key in the shortcuts UI.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get shortcutKeyDelete;

  /// Display name of the Enter key in the shortcuts UI.
  ///
  /// In en, this message translates to:
  /// **'Enter'**
  String get shortcutKeyEnter;

  /// Display name of the Tab key in the shortcuts UI.
  ///
  /// In en, this message translates to:
  /// **'Tab'**
  String get shortcutKeyTab;

  /// Display name of the Home key in the shortcuts UI.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get shortcutKeyHome;

  /// Display name of the End key in the shortcuts UI.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get shortcutKeyEnd;

  /// Display name of the Page Up key in the shortcuts UI.
  ///
  /// In en, this message translates to:
  /// **'Page Up'**
  String get shortcutKeyPageUp;

  /// Display name of the Page Down key in the shortcuts UI.
  ///
  /// In en, this message translates to:
  /// **'Page Down'**
  String get shortcutKeyPageDown;

  /// Keycap label for double-clicking a thumbnail.
  ///
  /// In en, this message translates to:
  /// **'Double-click'**
  String get shortcutKeyDoubleClick;

  /// Combined keycap label for Home and End keys.
  ///
  /// In en, this message translates to:
  /// **'Home / End'**
  String get shortcutKeyHomeEnd;

  /// Combined keycap label for Page Up and Page Down keys.
  ///
  /// In en, this message translates to:
  /// **'Page Up / Down'**
  String get shortcutKeyPageUpDown;

  /// Fixed shortcut description for arrow keys.
  ///
  /// In en, this message translates to:
  /// **'Move focus'**
  String get shortcutFixedMoveFocus;

  /// Fixed shortcut description for Home / End.
  ///
  /// In en, this message translates to:
  /// **'First / last photo'**
  String get shortcutFixedFirstLastPhoto;

  /// Fixed shortcut description for Page Up / Down.
  ///
  /// In en, this message translates to:
  /// **'One screen up / down'**
  String get shortcutFixedPageUpDown;

  /// Fixed shortcut description for double-click.
  ///
  /// In en, this message translates to:
  /// **'Open loupe / play video'**
  String get shortcutFixedDoubleClick;

  /// Fixed shortcut description for Enter.
  ///
  /// In en, this message translates to:
  /// **'Loupe (also opens it)'**
  String get shortcutFixedEnterLoupe;

  /// Fixed shortcut description for [ and ].
  ///
  /// In en, this message translates to:
  /// **'Previous / next photo in loupe'**
  String get shortcutFixedPrevNextLoupe;

  /// Fixed shortcut description for Esc.
  ///
  /// In en, this message translates to:
  /// **'Close loupe / compare, cancel search or dialog'**
  String get shortcutFixedEsc;

  /// Fixed shortcut description for Cmd/Ctrl+T.
  ///
  /// In en, this message translates to:
  /// **'New tab'**
  String get shortcutFixedNewTab;

  /// Fixed shortcut description for Cmd/Ctrl+W.
  ///
  /// In en, this message translates to:
  /// **'Close tab'**
  String get shortcutFixedCloseTab;

  /// Fixed shortcut description for Cmd/Ctrl+A.
  ///
  /// In en, this message translates to:
  /// **'Select all (filtered)'**
  String get shortcutFixedSelectAll;

  /// Fixed shortcut description for Cmd/Ctrl+R.
  ///
  /// In en, this message translates to:
  /// **'Refresh folder'**
  String get shortcutFixedRefreshFolder;

  /// Fixed shortcut description for Cmd/Ctrl+F.
  ///
  /// In en, this message translates to:
  /// **'Find by filename'**
  String get shortcutFixedFindByFilename;

  /// Fixed shortcut description for Cmd/Ctrl+S.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get shortcutFixedExport;

  /// Fixed shortcut description for Cmd/Ctrl+Z.
  ///
  /// In en, this message translates to:
  /// **'Undo mark change'**
  String get shortcutFixedUndoMark;

  /// Fixed shortcut description for Cmd/Ctrl+Shift+Z.
  ///
  /// In en, this message translates to:
  /// **'Redo mark change'**
  String get shortcutFixedRedoMark;

  /// Fixed shortcut description for Cmd/Ctrl+Backspace.
  ///
  /// In en, this message translates to:
  /// **'Delete rejected photos…'**
  String get shortcutFixedDeleteRejected;

  /// Fixed shortcut description for Cmd/Ctrl+Enter.
  ///
  /// In en, this message translates to:
  /// **'Metadata editor: save & next photo'**
  String get shortcutFixedMetadataSaveNext;

  /// Fixed shortcut description for Cmd/Ctrl+Shift+Enter.
  ///
  /// In en, this message translates to:
  /// **'Metadata editor: previous photo'**
  String get shortcutFixedMetadataPrev;

  /// Fixed shortcut description for ?.
  ///
  /// In en, this message translates to:
  /// **'Show this list'**
  String get shortcutFixedShowThisList;

  /// Title of the first-run welcome shortcuts dialog.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Cullimingo'**
  String get shortcutsWelcomeTitle;

  /// Title of the keyboard shortcuts cheat sheet dialog.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get shortcutsDialogTitle;

  /// Button in the shortcuts dialog to open the shortcut editor.
  ///
  /// In en, this message translates to:
  /// **'Customize…'**
  String get shortcutsCustomizeButton;

  /// Introductory sentence in the first-run welcome dialog.
  ///
  /// In en, this message translates to:
  /// **'Culling here is keyboard-first. The essentials to get going:'**
  String get shortcutsWelcomeIntro;

  /// Essential shortcut description in the welcome dialog.
  ///
  /// In en, this message translates to:
  /// **'Move between photos'**
  String get shortcutsWelcomeMove;

  /// Essential shortcut description in the welcome dialog.
  ///
  /// In en, this message translates to:
  /// **'Rate 1–5 stars'**
  String get shortcutsWelcomeRate;

  /// Essential shortcut description in the welcome dialog.
  ///
  /// In en, this message translates to:
  /// **'Pick / reject'**
  String get shortcutsWelcomePickReject;

  /// Essential shortcut description in the welcome dialog.
  ///
  /// In en, this message translates to:
  /// **'Colour labels'**
  String get shortcutsWelcomeColors;

  /// Essential shortcut description in the welcome dialog.
  ///
  /// In en, this message translates to:
  /// **'Add to selection'**
  String get shortcutsWelcomeSelect;

  /// Essential shortcut description in the welcome dialog.
  ///
  /// In en, this message translates to:
  /// **'Open the loupe'**
  String get shortcutsWelcomeLoupe;

  /// Footer hint in the first-run welcome dialog.
  ///
  /// In en, this message translates to:
  /// **'Press ? any time for the full list. “Customize…” there lets you rebind the keys.'**
  String get shortcutsWelcomeFooter;

  /// Title of the shortcut rebinding dialog.
  ///
  /// In en, this message translates to:
  /// **'Customize shortcuts'**
  String get shortcutEditorTitle;

  /// Prompt while waiting for the user to press a new key for an action.
  ///
  /// In en, this message translates to:
  /// **'Press a key for “{action}” (Esc to cancel)'**
  String shortcutEditorArmedPrompt(String action);

  /// Instructions at the top of the shortcut editor dialog.
  ///
  /// In en, this message translates to:
  /// **'Click a key to rebind it. Arrows, Home, End, Page Up, Page Down, Esc, Enter and the {modifier} combos stay fixed.'**
  String shortcutEditorIntro(String modifier);

  /// Error when the user tries to bind a reserved navigation key.
  ///
  /// In en, this message translates to:
  /// **'“{key}” is reserved for navigation and can’t be assigned.'**
  String shortcutEditorReservedError(String key);

  /// Error when the pressed key is already bound to another action.
  ///
  /// In en, this message translates to:
  /// **'“{key}” is already used by “{action}”.'**
  String shortcutEditorConflictError(String key, String action);

  /// Button in the shortcut editor to restore default bindings.
  ///
  /// In en, this message translates to:
  /// **'Reset to defaults'**
  String get shortcutEditorResetDefaults;

  /// Button text on the armed row in the shortcut editor.
  ///
  /// In en, this message translates to:
  /// **'Press a key…'**
  String get shortcutEditorPressKey;

  /// Fallback error text when the photo stream fails.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String cullErrorPrefix(String error);

  /// Warning notice when marks were saved to the DB but sidecar writing failed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 mark saved, but the .xmp sidecar couldn\'t be written — check the folder is writable.} other{{count} marks saved, but the .xmp sidecar couldn\'t be written — check the folder is writable.}}'**
  String noticeSidecarWriteError(int count);

  /// Notice when a newer Cullimingo release is found.
  ///
  /// In en, this message translates to:
  /// **'Cullimingo {version} is available.'**
  String noticeUpdateAvailable(String version);

  /// Action button on the update notice when in-app installation is supported.
  ///
  /// In en, this message translates to:
  /// **'Install update'**
  String get noticeInstallUpdate;

  /// Action button on the update notice when in-app installation is not supported.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get noticeDownloadUpdate;

  /// Secondary action button on the update notice opening release notes.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get noticeWhatsNew;

  /// Fallback action button when downloading an update fails.
  ///
  /// In en, this message translates to:
  /// **'Download page'**
  String get noticeDownloadPage;

  /// Progress notice while downloading an app update.
  ///
  /// In en, this message translates to:
  /// **'Downloading Cullimingo {version}… {percent} %'**
  String noticeDownloadingUpdate(String version, int percent);

  /// Notice shown once an update download has been verified.
  ///
  /// In en, this message translates to:
  /// **'Cullimingo {version} is ready to install.'**
  String noticeUpdateReady(String version);

  /// Action button to quit and install the downloaded update.
  ///
  /// In en, this message translates to:
  /// **'Restart now'**
  String get noticeRestartNow;

  /// Warning notice when the active folder disappears from disk.
  ///
  /// In en, this message translates to:
  /// **'The folder is no longer available (ejected or deleted)'**
  String get noticeFolderUnavailable;

  /// Notice shown when a memory card is inserted.
  ///
  /// In en, this message translates to:
  /// **'Card \'{name}\' detected'**
  String noticeCardDetected(String name);

  /// Success notice after stamping the metadata template onto newly ingested photos.
  ///
  /// In en, this message translates to:
  /// **'Stamped the metadata template onto {count} ingested photo(s)'**
  String noticeIngestTemplateStamped(int count);

  /// Notice when re-syncing sidecars finds no changes.
  ///
  /// In en, this message translates to:
  /// **'Sidecars already up to date'**
  String get noticeSidecarsUpToDate;

  /// Notice when re-syncing sidecars updates photos without conflicts.
  ///
  /// In en, this message translates to:
  /// **'Updated {count} photo(s) from disk'**
  String noticeSidecarsUpdated(int count);

  /// Notice when re-syncing sidecars updates photos with conflicts.
  ///
  /// In en, this message translates to:
  /// **'Updated {count} photo(s) from disk · {conflicts} conflict(s)'**
  String noticeSidecarsUpdatedWithConflicts(int count, int conflicts);

  /// Notice when running Write marks into JPEG files with no marked JPEGs.
  ///
  /// In en, this message translates to:
  /// **'No marked JPEGs in this folder'**
  String get noticeNoMarkedJpegs;

  /// Confirmation dialog title before embedding XMP marks into JPEG files.
  ///
  /// In en, this message translates to:
  /// **'Write marks into JPEG files'**
  String get embedJpegsDialogTitle;

  /// Confirmation dialog body before embedding XMP marks into JPEG files.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Write the rating, colour label, pick/reject and keywords into 1 JPEG file, so Lightroom Classic can read them?\n\nThis changes the original files. Only those fields are updated: the image data is not re-compressed and other metadata stays as it is. The .xmp sidecars are kept.} other{Write the rating, colour label, pick/reject and keywords into {count} JPEG files, so Lightroom Classic can read them?\n\nThis changes the original files. Only those fields are updated: the image data is not re-compressed and other metadata stays as it is. The .xmp sidecars are kept.}}'**
  String embedJpegsDialogBody(int count);

  /// Confirm button in the Write marks into JPEG files dialog.
  ///
  /// In en, this message translates to:
  /// **'Write marks'**
  String get embedJpegsConfirmButton;

  /// Base summary after embedding marks into JPEGs.
  ///
  /// In en, this message translates to:
  /// **'Wrote marks into {written} JPEG(s)'**
  String noticeEmbeddedJpegs(int written);

  /// Segment appended in batch result notices for unchanged items.
  ///
  /// In en, this message translates to:
  /// **'{count} unchanged'**
  String noticeUnchangedCount(int count);

  /// Segment appended in batch result notices for failed items.
  ///
  /// In en, this message translates to:
  /// **'{count} failed'**
  String noticeFailedCount(int count);

  /// Warning notice when trying to apply a template before one exists.
  ///
  /// In en, this message translates to:
  /// **'No metadata template set up — add one in Settings'**
  String get noticeNoMetadataTemplate;

  /// Notice when trying to apply a template with nothing selected.
  ///
  /// In en, this message translates to:
  /// **'Select photos to apply the template to'**
  String get noticeSelectPhotosForTemplate;

  /// Success notice after applying the metadata template.
  ///
  /// In en, this message translates to:
  /// **'Applied the metadata template to {count} photo(s)'**
  String noticeAppliedTemplate(int count);

  /// Warning notice when geocoding with no photos selected.
  ///
  /// In en, this message translates to:
  /// **'Select photos to fill their location from GPS'**
  String get noticeGeocodeNoTargets;

  /// Segment in the geocode summary for photos lacking GPS coordinates.
  ///
  /// In en, this message translates to:
  /// **'{count} without GPS'**
  String noticeGeocodeWithoutGps(int count);

  /// Segment in the geocode summary when no city/place was found near the GPS coordinates.
  ///
  /// In en, this message translates to:
  /// **'{count} with no place nearby'**
  String noticeGeocodeNoPlaceNearby(int count);

  /// Warning notice when geocoding could not fill any photo.
  ///
  /// In en, this message translates to:
  /// **'No location filled — {details}'**
  String noticeGeocodeNoneFilled(String details);

  /// Success notice after geocoding photos.
  ///
  /// In en, this message translates to:
  /// **'Filled location on {count} photo(s)'**
  String noticeGeocodeFilled(int count);

  /// Warning notice on startup when remembered folders no longer exist.
  ///
  /// In en, this message translates to:
  /// **'{count} saved folder(s) no longer available'**
  String noticeSavedFoldersMissing(int count);

  /// Warning notice when refreshing an unavailable or empty folder.
  ///
  /// In en, this message translates to:
  /// **'Can\'t refresh: the folder is missing or empty — is the card or drive connected? Nothing was removed.'**
  String get noticeRefreshUnavailable;

  /// Warning notice when a folder refresh encountered unreadable entries.
  ///
  /// In en, this message translates to:
  /// **'Refreshed: +{added} photo(s), but {unreadable} item(s) in the folder couldn\'t be read — nothing was removed. Check the card or drive and its permissions.'**
  String noticeRefreshUnreadable(int added, int unreadable);

  /// Notice when refreshing a folder finds no changes.
  ///
  /// In en, this message translates to:
  /// **'Folder up to date'**
  String get noticeFolderUpToDate;

  /// Notice summarising changes found by refreshing a folder.
  ///
  /// In en, this message translates to:
  /// **'Refreshed: {details}'**
  String noticeRefreshedSummary(String details);

  /// Segment in refresh summary showing added and removed photos.
  ///
  /// In en, this message translates to:
  /// **'+{added} / −{removed} photo(s)'**
  String noticeRefreshAddedRemovedPhotos(int added, int removed);

  /// Segment in refresh summary showing modified files.
  ///
  /// In en, this message translates to:
  /// **'{count} changed'**
  String noticeRefreshChangedFiles(int count);

  /// Segment in refresh/sync summary showing marks read from sidecars.
  ///
  /// In en, this message translates to:
  /// **'{count} mark(s) from disk'**
  String noticeRefreshMarksFromDisk(int count);

  /// Segment in refresh/sync summary showing XMP conflicts.
  ///
  /// In en, this message translates to:
  /// **'{count} conflict(s)'**
  String noticeRefreshConflicts(int count);

  /// Background resync summary when reopening a folder.
  ///
  /// In en, this message translates to:
  /// **'Synced {details}'**
  String noticeSyncedSummary(String details);

  /// Segment in background resync summary showing added and removed files.
  ///
  /// In en, this message translates to:
  /// **'+{added} / −{removed} file(s)'**
  String noticeSyncAddedRemovedFiles(int added, int removed);

  /// Segment in background resync summary for unreadable directory entries.
  ///
  /// In en, this message translates to:
  /// **'{count} item(s) couldn\'t be read'**
  String noticeSyncUnreadableItems(int count);

  /// File type filter label for CSV/TXT selection lists.
  ///
  /// In en, this message translates to:
  /// **'Lists'**
  String get filePickerLists;

  /// Notice after importing a filename selection list.
  ///
  /// In en, this message translates to:
  /// **'Selected {matched} of {total} from {fileName}'**
  String noticeSelectedFromFile(int matched, int total, String fileName);

  /// Notice after importing a filename selection list when auto-expand brackets added frames.
  ///
  /// In en, this message translates to:
  /// **'Selected {matched} of {total} from {fileName} (+{extra} bracket frames)'**
  String noticeSelectedFromFileWithBrackets(
    int matched,
    int total,
    String fileName,
    int extra,
  );

  /// Notice after pasting filenames in Find by filename.
  ///
  /// In en, this message translates to:
  /// **'Selected {matched} of {total} name(s)'**
  String noticeSelectedByNames(int matched, int total);

  /// Notice after pasting filenames when auto-expand brackets added frames.
  ///
  /// In en, this message translates to:
  /// **'Selected {matched} of {total} name(s) (+{extra} bracket frames)'**
  String noticeSelectedByNamesWithBrackets(int matched, int total, int extra);

  /// Warning notice when an action requires a selection.
  ///
  /// In en, this message translates to:
  /// **'Select photos first'**
  String get noticeSelectPhotosFirst;

  /// Notice when expanding selection to brackets adds no new photos.
  ///
  /// In en, this message translates to:
  /// **'No bracket members to add'**
  String get noticeNoBracketMembersToAdd;

  /// Success notice after expanding the selection to include bracket siblings.
  ///
  /// In en, this message translates to:
  /// **'Expanded {before} → {after} photos'**
  String noticeExpandedBrackets(int before, int after);

  /// Warning notice when applying marks to a bracket finds no sibling frames.
  ///
  /// In en, this message translates to:
  /// **'No bracket siblings to update'**
  String get noticeNoBracketSiblings;

  /// Success notice after copying marks to bracket siblings.
  ///
  /// In en, this message translates to:
  /// **'Applied marks to {count} bracket frame(s)'**
  String noticeAppliedMarksToBracket(int count);

  /// Warning notice when trying to stack fewer than two photos.
  ///
  /// In en, this message translates to:
  /// **'Select 2+ photos to stack'**
  String get noticeSelectTwoToStack;

  /// Success notice after manually stacking photos into a bracket.
  ///
  /// In en, this message translates to:
  /// **'Stacked {count} photos'**
  String noticeStackedPhotos(int count);

  /// Warning notice when trying to unstack with nothing selected.
  ///
  /// In en, this message translates to:
  /// **'Select photos to unstack'**
  String get noticeSelectPhotosToUnstack;

  /// Success notice after removing photos from a bracket.
  ///
  /// In en, this message translates to:
  /// **'Unstacked {count} photos'**
  String noticeUnstackedPhotos(int count);

  /// Checkbox title in Find by filename and Import selection list dialogs.
  ///
  /// In en, this message translates to:
  /// **'Only RAWs (skip JPEG twins)'**
  String get findOnlyRawsTitle;

  /// Checkbox subtitle explaining RAW-only matching.
  ///
  /// In en, this message translates to:
  /// **'When a name has both a RAW and a JPEG, select just the RAW. A JPEG with no RAW twin is still selected.'**
  String get findOnlyRawsSubtitle;

  /// Dialog title for pasting a list of filenames.
  ///
  /// In en, this message translates to:
  /// **'Find photos by filename'**
  String get findByListTitle;

  /// Instructions in the Find photos by filename dialog.
  ///
  /// In en, this message translates to:
  /// **'Paste a list of filenames (from Capture One, Lightroom or ContactSheet). Any separator works, and the extension is optional — a JPEG list still selects your RAWs.'**
  String get findByListDescription;

  /// Example filename list placeholder.
  ///
  /// In en, this message translates to:
  /// **'_AIV9551 _AIV9555 _AIV9562 …'**
  String get findByListHint;

  /// Dialog title when confirming an imported CSV/TXT selection list.
  ///
  /// In en, this message translates to:
  /// **'Import selection list'**
  String get importListTitle;

  /// Line in Import selection list dialog showing how many names were parsed.
  ///
  /// In en, this message translates to:
  /// **'{count} name(s) from {fileName}.'**
  String importListSummary(int count, String fileName);

  /// Warning notice when trying to save an empty selection.
  ///
  /// In en, this message translates to:
  /// **'Select photos first to save a selection'**
  String get noticeSelectPhotosToSave;

  /// Dialog title for naming a saved selection.
  ///
  /// In en, this message translates to:
  /// **'Save selection'**
  String get saveSelectionTitle;

  /// Placeholder text in the Save selection dialog.
  ///
  /// In en, this message translates to:
  /// **'Selection name'**
  String get saveSelectionHint;

  /// Success notice after saving a named selection.
  ///
  /// In en, this message translates to:
  /// **'Saved \"{name}\" ({count} photo(s))'**
  String noticeSavedSelection(String name, int count);

  /// Notice after loading a saved selection.
  ///
  /// In en, this message translates to:
  /// **'Loaded \"{name}\" ({count})'**
  String noticeLoadedSelection(String name, int count);

  /// Notice after deleting a saved selection.
  ///
  /// In en, this message translates to:
  /// **'Deleted \"{name}\"'**
  String noticeDeletedSelection(String name);

  /// Notice when running Delete rejected photos with no rejected photos.
  ///
  /// In en, this message translates to:
  /// **'No rejected photos in this folder'**
  String get noticeNoRejectedPhotos;

  /// Notice after moving photos to the OS Trash.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Moved 1 photo to the Trash} other{Moved {count} photos to the Trash}}'**
  String noticeMovedToTrash(int count);

  /// Notice after moving photos into the _Rejected fallback folder.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Moved 1 photo to {folder}} other{Moved {count} photos to {folder}}}'**
  String noticeMovedToRejectedFolder(int count, String folder);

  /// Notice after permanently deleting photos.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Deleted 1 photo permanently} other{Deleted {count} photos permanently}}'**
  String noticeDeletedPermanently(int count);

  /// Warning notice when building a rename plan fails due to folder access.
  ///
  /// In en, this message translates to:
  /// **'Cannot check all sidecars. Check folder access before renaming.'**
  String get noticeRenameCannotCheckSidecars;

  /// Summary segment after renaming photos.
  ///
  /// In en, this message translates to:
  /// **'Renamed {count} photo(s)'**
  String noticeRenamedPhotos(int count);

  /// Notice when handing photos to an external editor.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Opening 1 photo in {editor}} other{Opening {count} photos in {editor}}}'**
  String noticeOpeningInEditor(int count, String editor);

  /// Warning notice when launching an external editor fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open {editor}: {error}'**
  String noticeCouldNotOpenEditor(String editor, String error);

  /// Warning notice when pressing Cmd/Ctrl+E with no Send-to editors configured.
  ///
  /// In en, this message translates to:
  /// **'No editors configured yet — add one in Settings'**
  String get noticeNoEditorsConfigured;

  /// Warning notice after changing the performance preset in Settings.
  ///
  /// In en, this message translates to:
  /// **'Performance set to {preset} — restart Cullimingo to apply'**
  String noticePerformanceChanged(String preset);

  /// Warning notice when running Find similar with fewer than two photos.
  ///
  /// In en, this message translates to:
  /// **'Open a folder with photos first'**
  String get noticeOpenFolderWithPhotosFirst;

  /// Notice after clearing similarity groups.
  ///
  /// In en, this message translates to:
  /// **'Cleared similar grouping'**
  String get noticeClearedSimilar;

  /// Notice when pressing Undo with an empty history.
  ///
  /// In en, this message translates to:
  /// **'Nothing to undo'**
  String get noticeNothingToUndo;

  /// Notice when pressing Redo with an empty redo stack.
  ///
  /// In en, this message translates to:
  /// **'Nothing to redo'**
  String get noticeNothingToRedo;

  /// Notice after undoing a star rating change.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Undid rating} other{Undid rating ({count} photos)}}'**
  String noticeUndidRating(int count);

  /// Notice after redoing a star rating change.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Redid rating} other{Redid rating ({count} photos)}}'**
  String noticeRedidRating(int count);

  /// Notice after undoing a pick/reject flag change.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Undid flag} other{Undid flag ({count} photos)}}'**
  String noticeUndidFlag(int count);

  /// Notice after redoing a pick/reject flag change.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Redid flag} other{Redid flag ({count} photos)}}'**
  String noticeRedidFlag(int count);

  /// Notice after undoing a colour label change.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Undid colour label} other{Undid colour label ({count} photos)}}'**
  String noticeUndidColorLabel(int count);

  /// Notice after redoing a colour label change.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Redid colour label} other{Redid colour label ({count} photos)}}'**
  String noticeRedidColorLabel(int count);

  /// Notice after undoing a rotation.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Undid rotation} other{Undid rotation ({count} photos)}}'**
  String noticeUndidRotation(int count);

  /// Notice after redoing a rotation.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Redid rotation} other{Redid rotation ({count} photos)}}'**
  String noticeRedidRotation(int count);

  /// Notice after undoing a manual bracket stack.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Undid stack} other{Undid stack ({count} photos)}}'**
  String noticeUndidStack(int count);

  /// Notice after redoing a manual bracket stack.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Redid stack} other{Redid stack ({count} photos)}}'**
  String noticeRedidStack(int count);

  /// Notice after undoing a manual bracket unstack.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Undid unstack} other{Undid unstack ({count} photos)}}'**
  String noticeUndidUnstack(int count);

  /// Notice after redoing a manual bracket unstack.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Redid unstack} other{Redid unstack ({count} photos)}}'**
  String noticeRedidUnstack(int count);

  /// Notice when keyboard file-type toggle switches to all files.
  ///
  /// In en, this message translates to:
  /// **'Showing all files'**
  String get noticeShowingAllFiles;

  /// Notice when keyboard file-type toggle switches to RAW only.
  ///
  /// In en, this message translates to:
  /// **'Showing RAW only'**
  String get noticeShowingRawOnly;

  /// Notice when keyboard file-type toggle switches to JPEG only.
  ///
  /// In en, this message translates to:
  /// **'Showing JPEG only'**
  String get noticeShowingJpegOnly;

  /// Notice when pressing O to stack brackets in a folder without brackets.
  ///
  /// In en, this message translates to:
  /// **'No exposure brackets in this folder'**
  String get noticeNoExposureBrackets;

  /// Notice when turning bracket stacking on via keyboard.
  ///
  /// In en, this message translates to:
  /// **'Brackets stacked: one photo per bracket'**
  String get noticeBracketsStacked;

  /// Notice when turning bracket stacking off via keyboard.
  ///
  /// In en, this message translates to:
  /// **'Showing every bracket frame'**
  String get noticeShowingEveryBracketFrame;

  /// Warning notice when opening compare view with fewer than two photos selected.
  ///
  /// In en, this message translates to:
  /// **'Select 2+ photos to compare'**
  String get noticeSelectTwoToCompare;

  /// Warning notice when pressing B to compare a standalone photo.
  ///
  /// In en, this message translates to:
  /// **'This photo isn’t part of a group'**
  String get noticePhotoNotInGroup;

  /// Success notice after exporting photos without failures.
  ///
  /// In en, this message translates to:
  /// **'Exported {count} photo(s)'**
  String noticeExportedPhotos(int count);

  /// Warning notice after exporting photos with some failures.
  ///
  /// In en, this message translates to:
  /// **'Exported {count} photo(s) · {failed} failed'**
  String noticeExportedPhotosWithFailed(int count, int failed);

  /// Notice when the user cancels a running export.
  ///
  /// In en, this message translates to:
  /// **'Export cancelled'**
  String get noticeExportCancelled;

  /// Warning notice when a delivered export produced zero files.
  ///
  /// In en, this message translates to:
  /// **'Nothing was rendered to upload'**
  String get noticeNothingRenderedToUpload;

  /// Warning notice when an FTP/SFTP delivery throws an error.
  ///
  /// In en, this message translates to:
  /// **'Delivery failed: {error}'**
  String noticeDeliveryFailed(String error);

  /// Base summary segment after uploading photos to a delivery server.
  ///
  /// In en, this message translates to:
  /// **'Delivered {count} photo(s) to {server}'**
  String noticeDeliveredPhotos(int count, String server);

  /// Segment in delivery summary when some photos failed rendering.
  ///
  /// In en, this message translates to:
  /// **'{count} failed to render'**
  String noticeFailedToRender(int count);

  /// Segment in delivery summary when some uploads failed.
  ///
  /// In en, this message translates to:
  /// **'{count} failed to upload ({error})'**
  String noticeFailedToUpload(int count, String error);

  /// Action button on a failed delivery notice to retry uploading failed files.
  ///
  /// In en, this message translates to:
  /// **'Retry failed'**
  String get noticeRetryFailed;

  /// Warning notice when a second transfer is triggered while one is initializing.
  ///
  /// In en, this message translates to:
  /// **'A copy or move is already starting'**
  String get noticeTransferAlreadyStarting;

  /// Warning notice when destination checks block a move.
  ///
  /// In en, this message translates to:
  /// **'Move not started: {problems}'**
  String noticeMoveNotStarted(String problems);

  /// Warning notice when destination checks block a copy.
  ///
  /// In en, this message translates to:
  /// **'Copy not started: {problems}'**
  String noticeCopyNotStarted(String problems);

  /// Summary segment after moving photos.
  ///
  /// In en, this message translates to:
  /// **'Moved {count} photo(s)'**
  String noticeMovedPhotos(int count);

  /// Summary segment after copying photos.
  ///
  /// In en, this message translates to:
  /// **'Copied {count} photo(s)'**
  String noticeCopiedPhotos(int count);

  /// Segment in transfer summary for conflicting filenames.
  ///
  /// In en, this message translates to:
  /// **'{count} skipped (name in use)'**
  String noticeTransferSkippedNameInUse(int count);

  /// Segment in transfer summary for files modified too recently.
  ///
  /// In en, this message translates to:
  /// **'{count} still being written (retry)'**
  String noticeTransferStillBeingWritten(int count);

  /// Notice when the user cancels a copy/move transfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer cancelled'**
  String get noticeTransferCancelled;

  /// Success notice after uploading photos to an existing ContactSheet gallery.
  ///
  /// In en, this message translates to:
  /// **'Sent {count} photo(s) to ContactSheet'**
  String noticeCsSentPhotos(int count);

  /// Success notice after uploading photos to a newly created ContactSheet gallery.
  ///
  /// In en, this message translates to:
  /// **'Sent {count} photo(s) to ContactSheet · “{gallery}”'**
  String noticeCsSentPhotosNamed(int count, String gallery);

  /// Action button on the ContactSheet upload success notice.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get noticeCsCopyLink;

  /// Notice after copying a ContactSheet share link.
  ///
  /// In en, this message translates to:
  /// **'Gallery link copied'**
  String get noticeCsGalleryLinkCopied;

  /// Warning notice when uploading to ContactSheet fails.
  ///
  /// In en, this message translates to:
  /// **'Send failed: {error}'**
  String noticeCsSendFailed(String error);

  /// Warning notice when a second ContactSheet job is started while one is running.
  ///
  /// In en, this message translates to:
  /// **'A ContactSheet upload or pull is already running'**
  String get noticeCsBusy;

  /// Notice when the user cancels a ContactSheet send or pull.
  ///
  /// In en, this message translates to:
  /// **'Send cancelled'**
  String get noticeCsSendCancelled;

  /// Notice when pulling marks from ContactSheet finds no matching client marks.
  ///
  /// In en, this message translates to:
  /// **'{filter, select, liked{No matching liked client marks in “{gallery}”} rated{No matching rated client marks in “{gallery}”} red{No matching red client marks in “{gallery}”} yellow{No matching yellow client marks in “{gallery}”} green{No matching green client marks in “{gallery}”} blue{No matching blue client marks in “{gallery}”} other{No matching client marks in “{gallery}”}}'**
  String noticeCsPullNoMatchingMarks(String filter, String gallery);

  /// Photo count segment in the ContactSheet pull summary.
  ///
  /// In en, this message translates to:
  /// **'{filter, select, liked{{count} liked photo(s)} rated{{count} rated photo(s)} red{{count} red photo(s)} yellow{{count} yellow photo(s)} green{{count} green photo(s)} blue{{count} blue photo(s)} other{{count} photo(s)}}'**
  String noticeCsPulledPhotosPart(String filter, int count);

  /// Photo count segment in the ContactSheet pull summary when bracket frames were also selected.
  ///
  /// In en, this message translates to:
  /// **'{filter, select, liked{{count} liked photo(s) (+{extra} bracket frames selected)} rated{{count} rated photo(s) (+{extra} bracket frames selected)} red{{count} red photo(s) (+{extra} bracket frames selected)} yellow{{count} yellow photo(s) (+{extra} bracket frames selected)} green{{count} green photo(s) (+{extra} bracket frames selected)} blue{{count} blue photo(s) (+{extra} bracket frames selected)} other{{count} photo(s) (+{extra} bracket frames selected)}}'**
  String noticeCsPulledPhotosWithBracketsPart(
    String filter,
    int count,
    int extra,
  );

  /// Collection count segment in the ContactSheet pull summary.
  ///
  /// In en, this message translates to:
  /// **'{count} collection(s)'**
  String noticeCsPulledCollectionsPart(int count);

  /// Success notice after pulling marks and/or collections from ContactSheet.
  ///
  /// In en, this message translates to:
  /// **'Pulled {details} from “{gallery}”'**
  String noticeCsPulledSummary(String details, String gallery);

  /// Warning notice when pulling marks from ContactSheet fails.
  ///
  /// In en, this message translates to:
  /// **'Pull failed: {error}'**
  String noticeCsPullFailed(String error);

  /// Notice when Find similar finds zero groups.
  ///
  /// In en, this message translates to:
  /// **'No similar photos found ({sensitivity} sensitivity)'**
  String noticeFindSimilarNone(String sensitivity);

  /// Success notice after Find similar finds groups.
  ///
  /// In en, this message translates to:
  /// **'Found {groups} similar group(s), {photos} photos · {sensitivity} (Similar filter)'**
  String noticeFindSimilarFound(int groups, int photos, String sensitivity);

  /// Warning notice when Find similar throws an error.
  ///
  /// In en, this message translates to:
  /// **'Find similar failed: {error}'**
  String noticeFindSimilarFailed(String error);

  /// Tooltip or button to clear a search field or input.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// Generic Edit button.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// Button to browse for a folder or file.
  ///
  /// In en, this message translates to:
  /// **'Browse…'**
  String get commonBrowseEllipsis;

  /// Grouping filter menu item when perceptual-hash similarity groups are active.
  ///
  /// In en, this message translates to:
  /// **'Similar'**
  String get filterSimilar;

  /// Grouping filter menu item for capture-time bursts.
  ///
  /// In en, this message translates to:
  /// **'Bursts'**
  String get filterBursts;

  /// Filter bar chip showing total photo count.
  ///
  /// In en, this message translates to:
  /// **'All ({count})'**
  String filterAllCount(int count);

  /// Filter bar chip for showing only selected photos.
  ///
  /// In en, this message translates to:
  /// **'Selected ({count})'**
  String filterSelectedCount(int count);

  /// Filter bar chip for showing picked photos.
  ///
  /// In en, this message translates to:
  /// **'Picks ({count})'**
  String filterPicksCount(int count);

  /// Filter bar chip for showing rejected photos.
  ///
  /// In en, this message translates to:
  /// **'Rejected ({count})'**
  String filterRejectedCount(int count);

  /// Filter bar chip for showing unflagged photos.
  ///
  /// In en, this message translates to:
  /// **'Unflagged ({count})'**
  String filterUnflaggedCount(int count);

  /// Filter bar chip for showing unrated photos.
  ///
  /// In en, this message translates to:
  /// **'Unrated ({count})'**
  String filterUnratedCount(int count);

  /// Filter bar dropdown trigger for metadata filters.
  ///
  /// In en, this message translates to:
  /// **'Metadata'**
  String get filterMetadataMenu;

  /// Metadata filter checkbox for photos with keywords.
  ///
  /// In en, this message translates to:
  /// **'Keyworded ({count})'**
  String filterKeywordedCount(int count);

  /// Metadata filter checkbox for photos without a caption.
  ///
  /// In en, this message translates to:
  /// **'Needs caption ({count})'**
  String filterNeedsCaptionCount(int count);

  /// Filter bar dropdown trigger for burst, bracket, and file-type filters.
  ///
  /// In en, this message translates to:
  /// **'Grouping'**
  String get filterGroupingMenu;

  /// Grouping filter checkbox showing Bursts or Similar with member count.
  ///
  /// In en, this message translates to:
  /// **'{label} ({count})'**
  String filterGroupWithCount(String label, int count);

  /// Grouping filter checkbox to collapse exposure brackets to one frame each.
  ///
  /// In en, this message translates to:
  /// **'Stack brackets ({count})'**
  String filterStackBracketsCount(int count);

  /// Grouping filter checkbox to hide the JPEG half of RAW+JPEG pairs.
  ///
  /// In en, this message translates to:
  /// **'Hide JPEG ({count})'**
  String filterHideJpegCount(int count);

  /// Radio option in Grouping filter menu to show all file types.
  ///
  /// In en, this message translates to:
  /// **'All file types'**
  String get filterAllFileTypes;

  /// Radio option in Grouping filter menu to show only RAW files.
  ///
  /// In en, this message translates to:
  /// **'RAW only ({count})'**
  String filterRawOnlyCount(int count);

  /// Radio option in Grouping filter menu to show only JPEG files.
  ///
  /// In en, this message translates to:
  /// **'JPEG only ({count})'**
  String filterJpegOnlyCount(int count);

  /// Placeholder text in the filter bar's live filename search box.
  ///
  /// In en, this message translates to:
  /// **'Search filename…'**
  String get filterSearchHint;

  /// Star filter includes this many stars or more.
  ///
  /// In en, this message translates to:
  /// **'≥ At least'**
  String get filterRatingAtLeast;

  /// Star filter includes only this many stars.
  ///
  /// In en, this message translates to:
  /// **'= Exactly'**
  String get filterRatingExactly;

  /// Star filter includes only ratings above this many stars.
  ///
  /// In en, this message translates to:
  /// **'> More than'**
  String get filterRatingGreaterThan;

  /// Tooltip on a star threshold toggle in the filter bar.
  ///
  /// In en, this message translates to:
  /// **'Rating {comparison} {star}'**
  String filterRatingTooltip(String comparison, int star);

  /// Tooltip on an active colour filter dot in the filter bar.
  ///
  /// In en, this message translates to:
  /// **'{color} label — showing only these'**
  String filterColorActiveTooltip(String color);

  /// Tooltip on an inactive colour filter dot in the filter bar.
  ///
  /// In en, this message translates to:
  /// **'Filter: {color} label'**
  String filterColorInactiveTooltip(String color);

  /// Tooltip on the filter presets menu button in the filter bar.
  ///
  /// In en, this message translates to:
  /// **'Filter presets'**
  String get filterPresetsTooltip;

  /// Menu item to save the active filter as a preset.
  ///
  /// In en, this message translates to:
  /// **'Save current filter…'**
  String get filterSaveCurrent;

  /// Dialog title when saving a filter preset.
  ///
  /// In en, this message translates to:
  /// **'Save filter preset'**
  String get filterSavePresetTitle;

  /// Text field placeholder for naming a preset.
  ///
  /// In en, this message translates to:
  /// **'Preset name'**
  String get filterPresetNameHint;

  /// Header title of the metadata inspector side panel.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get inspectorTitle;

  /// Tooltip on the close chevron of the inspector panel.
  ///
  /// In en, this message translates to:
  /// **'Hide inspector (I)'**
  String get inspectorHideTooltip;

  /// Section heading in the inspector panel.
  ///
  /// In en, this message translates to:
  /// **'Marks'**
  String get inspectorSectionMarks;

  /// Placeholder in the inspector when a photo has no rating, flag, or colour label.
  ///
  /// In en, this message translates to:
  /// **'No marks'**
  String get inspectorNoMarks;

  /// Section heading in the inspector panel for IPTC metadata.
  ///
  /// In en, this message translates to:
  /// **'IPTC'**
  String get inspectorSectionIptc;

  /// Placeholder in the inspector when all IPTC fields are empty.
  ///
  /// In en, this message translates to:
  /// **'No caption or credit'**
  String get inspectorNoCaptionOrCredit;

  /// Tooltip on the + Add field button in the inspector.
  ///
  /// In en, this message translates to:
  /// **'Add a metadata field'**
  String get inspectorAddFieldTooltip;

  /// Button in the inspector to add an inline IPTC field.
  ///
  /// In en, this message translates to:
  /// **'+ Add field'**
  String get inspectorAddFieldButton;

  /// Structured IPTC table heading.
  ///
  /// In en, this message translates to:
  /// **'Locations shown'**
  String get inspectorTableLocationsShown;

  /// Structured IPTC table heading.
  ///
  /// In en, this message translates to:
  /// **'Artwork or object'**
  String get inspectorTableArtwork;

  /// Structured IPTC table heading.
  ///
  /// In en, this message translates to:
  /// **'Image creators'**
  String get inspectorTableImageCreators;

  /// Structured IPTC table heading.
  ///
  /// In en, this message translates to:
  /// **'Copyright owners'**
  String get inspectorTableCopyrightOwners;

  /// Structured IPTC table heading.
  ///
  /// In en, this message translates to:
  /// **'Licensors'**
  String get inspectorTableLicensors;

  /// Structured IPTC table heading.
  ///
  /// In en, this message translates to:
  /// **'Registry entries'**
  String get inspectorTableRegistryEntries;

  /// Section heading in the inspector panel for camera EXIF.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get inspectorSectionCamera;

  /// EXIF row label in the inspector.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get inspectorFieldCamera;

  /// EXIF row label in the inspector.
  ///
  /// In en, this message translates to:
  /// **'Lens'**
  String get inspectorFieldLens;

  /// EXIF row label for shutter speed in the inspector.
  ///
  /// In en, this message translates to:
  /// **'Exposure'**
  String get inspectorFieldExposure;

  /// EXIF row label in the inspector.
  ///
  /// In en, this message translates to:
  /// **'Aperture'**
  String get inspectorFieldAperture;

  /// EXIF row label in the inspector.
  ///
  /// In en, this message translates to:
  /// **'ISO'**
  String get inspectorFieldIso;

  /// EXIF row label in the inspector.
  ///
  /// In en, this message translates to:
  /// **'Focal length'**
  String get inspectorFieldFocalLength;

  /// EXIF row label for exposure compensation in the inspector.
  ///
  /// In en, this message translates to:
  /// **'Exp. comp.'**
  String get inspectorFieldExpComp;

  /// Section heading in the inspector panel for image dimensions and capture time.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get inspectorSectionImage;

  /// Image row label for pixel dimensions in the inspector.
  ///
  /// In en, this message translates to:
  /// **'Dimensions'**
  String get inspectorFieldDimensions;

  /// Image row label for megapixel count in the inspector.
  ///
  /// In en, this message translates to:
  /// **'Resolution'**
  String get inspectorFieldResolution;

  /// Image row label in the inspector.
  ///
  /// In en, this message translates to:
  /// **'Orientation'**
  String get inspectorFieldOrientation;

  /// Image row label in the inspector.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get inspectorFieldCrop;

  /// Crop value in the inspector showing Lightroom/Camera Raw crop dimensions and angle.
  ///
  /// In en, this message translates to:
  /// **'Cropped (LR) · {details}'**
  String inspectorCroppedLr(String details);

  /// Image row label for capture timestamp in the inspector.
  ///
  /// In en, this message translates to:
  /// **'Captured'**
  String get inspectorFieldCaptured;

  /// Empty state inside the inspector when no photo is focused.
  ///
  /// In en, this message translates to:
  /// **'No photo selected'**
  String get inspectorNoPhotoSelected;

  /// EXIF orientation 1 label.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get orientationNormal;

  /// EXIF orientation 2 label.
  ///
  /// In en, this message translates to:
  /// **'Mirrored'**
  String get orientationMirrored;

  /// EXIF orientation 3 label.
  ///
  /// In en, this message translates to:
  /// **'Rotated 180°'**
  String get orientationRotated180;

  /// EXIF orientation 4 label.
  ///
  /// In en, this message translates to:
  /// **'Mirrored, 180°'**
  String get orientationMirrored180;

  /// EXIF orientation 5 label.
  ///
  /// In en, this message translates to:
  /// **'Mirrored, 90° CCW'**
  String get orientationMirrored90Ccw;

  /// EXIF orientation 6 label.
  ///
  /// In en, this message translates to:
  /// **'Rotated 90° CW'**
  String get orientationRotated90Cw;

  /// EXIF orientation 7 label.
  ///
  /// In en, this message translates to:
  /// **'Mirrored, 90° CW'**
  String get orientationMirrored90Cw;

  /// EXIF orientation 8 label.
  ///
  /// In en, this message translates to:
  /// **'Rotated 90° CCW'**
  String get orientationRotated90Ccw;

  /// IPTC editor and template section title.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get iptcGroupDescription;

  /// IPTC editor and template section title.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get iptcGroupLocation;

  /// IPTC editor and template section title.
  ///
  /// In en, this message translates to:
  /// **'Credit & rights'**
  String get iptcGroupCredit;

  /// IPTC editor and template section title.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get iptcGroupStatus;

  /// IPTC editor and template section title.
  ///
  /// In en, this message translates to:
  /// **'Models & releases'**
  String get iptcGroupReleases;

  /// IPTC editor and template section title.
  ///
  /// In en, this message translates to:
  /// **'AI & provenance'**
  String get iptcGroupAi;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Caption'**
  String get iptcFieldCaption;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Headline'**
  String get iptcFieldHeadline;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Date created'**
  String get iptcFieldDateCreated;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Title / Slug'**
  String get iptcFieldTitle;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Alt text'**
  String get iptcFieldAltText;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Media topics'**
  String get iptcFieldSubjectCodes;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Description writers'**
  String get iptcFieldDescriptionWriters;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Persons shown'**
  String get iptcFieldPersonsShown;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Featured org'**
  String get iptcFieldFeaturedOrgName;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Featured org code'**
  String get iptcFieldFeaturedOrgCode;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Intellectual genre'**
  String get iptcFieldIntellectualGenre;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'IPTC scene'**
  String get iptcFieldIptcScene;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get iptcFieldEvent;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Sublocation'**
  String get iptcFieldLocation;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get iptcFieldCity;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'State / Province'**
  String get iptcFieldState;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get iptcFieldCountry;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'ISO code'**
  String get iptcFieldCountryCode;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'World region'**
  String get iptcFieldWorldRegion;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Location ID'**
  String get iptcFieldLocationId;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Creator'**
  String get iptcFieldCreator;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Job title'**
  String get iptcFieldAuthorTitle;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Creator email'**
  String get iptcFieldCreatorEmail;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Creator website'**
  String get iptcFieldCreatorWebsite;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Creator address'**
  String get iptcFieldCreatorAddress;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Creator city'**
  String get iptcFieldCreatorCity;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Creator state/region'**
  String get iptcFieldCreatorRegion;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Creator postcode'**
  String get iptcFieldCreatorPostalCode;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Creator country'**
  String get iptcFieldCreatorCountry;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Creator phone'**
  String get iptcFieldCreatorPhone;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get iptcFieldCredit;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get iptcFieldSource;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Copyright'**
  String get iptcFieldCopyright;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Copyright status'**
  String get iptcFieldCopyrightStatus;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Usage terms'**
  String get iptcFieldUsageTerms;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Rights URL'**
  String get iptcFieldWebStatement;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Instructions'**
  String get iptcFieldInstructions;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Job ID / Transmission'**
  String get iptcFieldJobId;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Image supplier'**
  String get iptcFieldImageSupplierName;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Supplier ID'**
  String get iptcFieldImageSupplierId;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Supplier image ID'**
  String get iptcFieldImageSupplierImageId;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get iptcFieldCategory;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Supplemental categories'**
  String get iptcFieldSupplementalCategories;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Urgency'**
  String get iptcFieldUrgency;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Edit status'**
  String get iptcFieldEditStatus;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Image GUID'**
  String get iptcFieldDigImageGuid;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Model release'**
  String get iptcFieldModelReleaseStatus;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Model release IDs'**
  String get iptcFieldModelReleaseIds;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Property release'**
  String get iptcFieldPropertyReleaseStatus;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Property release IDs'**
  String get iptcFieldPropertyReleaseIds;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Additional model info'**
  String get iptcFieldAdditionalModelInfo;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Model age'**
  String get iptcFieldModelAge;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Minor model age disclosure'**
  String get iptcFieldMinorModelAgeDisclosure;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'Source type'**
  String get iptcFieldDigitalSourceType;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'AI system'**
  String get iptcFieldAiSystemUsed;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'AI system version'**
  String get iptcFieldAiSystemVersion;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'AI prompt'**
  String get iptcFieldAiPromptInfo;

  /// IPTC field label.
  ///
  /// In en, this message translates to:
  /// **'AI prompt writer'**
  String get iptcFieldAiPromptWriter;

  /// Free disk space line shown under a destination folder in the Import dialog.
  ///
  /// In en, this message translates to:
  /// **'{size} free on {mountPoint}'**
  String freeSpaceOnMount(String size, String mountPoint);

  /// Title of the Import photos (card ingest) dialog.
  ///
  /// In en, this message translates to:
  /// **'Import photos'**
  String get ingestTitle;

  /// Error in Import dialog when pending XMP writes did not drain in time.
  ///
  /// In en, this message translates to:
  /// **'Still saving marks. Retry when syncing finishes.'**
  String get ingestStillSavingMarks;

  /// Card heading in the Import dialog.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get ingestSectionSource;

  /// Card heading in the Import and Export dialogs.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get ingestSectionDestination;

  /// Card heading in the Import and Export dialogs.
  ///
  /// In en, this message translates to:
  /// **'Naming'**
  String get ingestSectionNaming;

  /// Checkbox label in Import dialog to import only picked photos from the active tab.
  ///
  /// In en, this message translates to:
  /// **'Only import picks'**
  String get ingestOnlyImportPicks;

  /// Trailing count next to Only import picks when the Picks filter is active.
  ///
  /// In en, this message translates to:
  /// **'{count} from the filtered grid'**
  String ingestPicksFromFilteredGrid(int count);

  /// Trailing count next to Only import picks when the Picks filter is not active.
  ///
  /// In en, this message translates to:
  /// **'{count} from the open folder'**
  String ingestPicksFromOpenFolder(int count);

  /// Checkbox label in Import dialog.
  ///
  /// In en, this message translates to:
  /// **'Include JPEGs'**
  String get ingestIncludeJpegs;

  /// Tooltip on the Include JPEGs checkbox.
  ///
  /// In en, this message translates to:
  /// **'Uncheck to import RAW files only'**
  String get ingestIncludeJpegsTooltip;

  /// Checkbox label in Import dialog.
  ///
  /// In en, this message translates to:
  /// **'Include videos'**
  String get ingestIncludeVideos;

  /// Tooltip on the Include videos checkbox.
  ///
  /// In en, this message translates to:
  /// **'Videos are copied alongside the photos'**
  String get ingestIncludeVideosTooltip;

  /// Placeholder text for the primary destination in the Import dialog.
  ///
  /// In en, this message translates to:
  /// **'Choose where the photos are copied…'**
  String get ingestDestHint;

  /// Checkbox label in Import dialog.
  ///
  /// In en, this message translates to:
  /// **'Verify each copy by checksum (recommended)'**
  String get ingestVerifyChecksum;

  /// Checkbox label in Import dialog.
  ///
  /// In en, this message translates to:
  /// **'Also copy to a backup destination (always verified)'**
  String get ingestBackupCheckbox;

  /// Placeholder text for the backup destination in the Import dialog.
  ///
  /// In en, this message translates to:
  /// **'Choose backup…'**
  String get ingestBackupHint;

  /// Dropdown entry for a detected camera card volume.
  ///
  /// In en, this message translates to:
  /// **'{name}  •  card'**
  String ingestCardEntry(String name);

  /// Dropdown placeholder in the Import dialog's Source card.
  ///
  /// In en, this message translates to:
  /// **'Select a card or folder'**
  String get ingestSelectCardOrFolderHint;

  /// Header above the capture-date chips in the Import dialog.
  ///
  /// In en, this message translates to:
  /// **'Days on this card — {included} of {total} included'**
  String ingestDaysHeader(int included, int total);

  /// Quick button to keep only the most recent capture date in Import.
  ///
  /// In en, this message translates to:
  /// **'Newest day'**
  String get ingestNewestDay;

  /// Quick button to include all capture dates in Import.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get ingestDaysAll;

  /// Quick button to exclude all capture dates in Import.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get ingestDaysNone;

  /// Short month and day label on a capture-date chip in Import (e.g. 'Jul 2' in English, '2. Jul.' in German, '2 juil.' in French).
  ///
  /// In en, this message translates to:
  /// **'{month, select, 1{Jan {day}} 2{Feb {day}} 3{Mar {day}} 4{Apr {day}} 5{May {day}} 6{Jun {day}} 7{Jul {day}} 8{Aug {day}} 9{Sep {day}} 10{Oct {day}} 11{Nov {day}} other{Dec {day}}}'**
  String ingestMonthDay(String month, int day);

  /// Date chip label for today's photos in Import.
  ///
  /// In en, this message translates to:
  /// **'Today · {date}'**
  String ingestDayToday(String date);

  /// Date chip label for yesterday's photos in Import.
  ///
  /// In en, this message translates to:
  /// **'Yesterday · {date}'**
  String ingestDayYesterday(String date);

  /// Notice when the user picks a non-card drive root in Import.
  ///
  /// In en, this message translates to:
  /// **'That looks like a whole drive. Choose a folder on it with Browse… (or insert a camera card) to scan.'**
  String get ingestWholeDriveNotice;

  /// Status line while scanning the import source.
  ///
  /// In en, this message translates to:
  /// **'Scanning…'**
  String get ingestScanning;

  /// Error shown when scanning the import source fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t scan this source: {error}'**
  String ingestScanError(String error);

  /// Hint when no import source is selected.
  ///
  /// In en, this message translates to:
  /// **'Select a card or folder to scan.'**
  String get ingestSelectSourceToScan;

  /// Message when Only import picks matches zero files on the selected card.
  ///
  /// In en, this message translates to:
  /// **'No matching picks on this source. Turn off “Only import picks” to include other files.'**
  String get ingestNoMatchingPicks;

  /// Message when day/type filters exclude every file on the card.
  ///
  /// In en, this message translates to:
  /// **'Everything is filtered out — re-include a day or file type.'**
  String get ingestAllFilteredOut;

  /// Message when the selected import source contains no supported files.
  ///
  /// In en, this message translates to:
  /// **'No photos found in the source.'**
  String get ingestNoPhotosFound;

  /// Warning in Import dialog when some files or subfolders on the source could not be read.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item on the source couldn\'t be read and won\'t be imported. Don\'t format the card until you\'ve checked it.} other{{count} items on the source couldn\'t be read and won\'t be imported. Don\'t format the card until you\'ve checked it.}}'**
  String ingestUnreadableWarning(int count);

  /// Overflow line after listing up to 5 unreadable paths in Import.
  ///
  /// In en, this message translates to:
  /// **'• …and {count} more'**
  String ingestAndMoreBullet(int count);

  /// Progress text while checking destination drives and free space.
  ///
  /// In en, this message translates to:
  /// **'Checking destinations…'**
  String get ingestCheckingDestinations;

  /// Live copy progress line in the Import dialog.
  ///
  /// In en, this message translates to:
  /// **'Copying {done} / {total}  ·  {speed}  —  {fileName}'**
  String ingestCopyingProgress(
    int done,
    int total,
    String speed,
    String fileName,
  );

  /// Summary heading when an import was cancelled.
  ///
  /// In en, this message translates to:
  /// **'Import cancelled'**
  String get ingestSummaryCancelled;

  /// Summary heading when an import succeeded cleanly.
  ///
  /// In en, this message translates to:
  /// **'Import complete'**
  String get ingestSummaryComplete;

  /// Summary heading when an import had conflicts, failures, or unreadable items.
  ///
  /// In en, this message translates to:
  /// **'Import finished with issues'**
  String get ingestSummaryWithIssues;

  /// Summary row label when copies were verified by checksum.
  ///
  /// In en, this message translates to:
  /// **'Copied & verified'**
  String get ingestStatCopiedVerified;

  /// Summary row label when primary verify was off but a verified backup was written.
  ///
  /// In en, this message translates to:
  /// **'Copied (only the backup verified)'**
  String get ingestStatCopiedBackupOnly;

  /// Summary row label when verification was turned off.
  ///
  /// In en, this message translates to:
  /// **'Copied (not verified)'**
  String get ingestStatCopiedNotVerified;

  /// Summary row label for identical files already at the destination.
  ///
  /// In en, this message translates to:
  /// **'Already present (skipped)'**
  String get ingestStatSkipped;

  /// Summary row label when Only import picks excluded other files.
  ///
  /// In en, this message translates to:
  /// **'Excluded by filters'**
  String get ingestStatExcludedByFilters;

  /// Summary row label for files not started before cancellation.
  ///
  /// In en, this message translates to:
  /// **'Not copied (cancelled)'**
  String get ingestStatNotCopiedCancelled;

  /// Summary row label for filename conflicts.
  ///
  /// In en, this message translates to:
  /// **'Conflicts (kept existing)'**
  String get ingestStatConflicts;

  /// Summary row label for recently modified source files held back.
  ///
  /// In en, this message translates to:
  /// **'Still being written (import again)'**
  String get ingestStatStillBeingWritten;

  /// Summary row label for failed file copies.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get ingestStatFailed;

  /// Summary row label for unreadable items on the source card.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read on the source'**
  String get ingestStatUnreadable;

  /// Warning in the import summary when the source had unreadable entries.
  ///
  /// In en, this message translates to:
  /// **'Part of the source couldn\'t be read, so its files weren\'t imported. Don\'t format the card until you\'ve checked it.'**
  String get ingestSummaryUnreadableWarning;

  /// Button at the end of an import to open the imported folder in the cull grid.
  ///
  /// In en, this message translates to:
  /// **'Open in library'**
  String get ingestOpenInLibrary;

  /// Cancel button text while waiting for in-flight copies to finish.
  ///
  /// In en, this message translates to:
  /// **'Cancelling…'**
  String get ingestCancelling;

  /// Primary button text while an import is running.
  ///
  /// In en, this message translates to:
  /// **'Importing…'**
  String get ingestImporting;

  /// Primary button text in the Import dialog once a plan is ready.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Import 1 photo} other{Import {count} photos}}'**
  String ingestImportPhotosButton(int count);

  /// Footer hint explaining why Import is disabled when no source is picked.
  ///
  /// In en, this message translates to:
  /// **'Select a source above'**
  String get ingestFooterSelectSource;

  /// Footer hint explaining why Import is disabled when no destination is picked.
  ///
  /// In en, this message translates to:
  /// **'Choose a destination to import'**
  String get ingestFooterChooseDest;

  /// Footer hint explaining why Import is disabled when backup is checked without a folder.
  ///
  /// In en, this message translates to:
  /// **'Choose the backup destination'**
  String get ingestFooterChooseBackup;

  /// Running total in the Import dialog footer.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photo · {size}} other{{count} photos · {size}}}'**
  String ingestFooterPlanSummary(int count, String size);

  /// Long-edge size dropdown option keeping the original resolution.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get exportSizeOriginal;

  /// Long-edge size dropdown option revealing a custom pixel field.
  ///
  /// In en, this message translates to:
  /// **'Custom…'**
  String get exportSizeCustom;

  /// Dialog title of the Export dialog.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Export 1 photo} other{Export {count} photos}}'**
  String exportTitle(int count);

  /// Destination dropdown option for local export (no upload server).
  ///
  /// In en, this message translates to:
  /// **'Local folder'**
  String get exportLocalFolder;

  /// Destination dropdown option for uploading to a configured delivery server.
  ///
  /// In en, this message translates to:
  /// **'Upload to {server} ({protocol})'**
  String exportUploadToServer(String server, String protocol);

  /// Checkbox label when exporting to a delivery server.
  ///
  /// In en, this message translates to:
  /// **'Also keep a local copy'**
  String get exportKeepLocalCopy;

  /// Local destination mode: write all exports into one chosen folder.
  ///
  /// In en, this message translates to:
  /// **'Into one folder'**
  String get exportIntoOneFolder;

  /// Local destination mode: write each export beside its source photo.
  ///
  /// In en, this message translates to:
  /// **'Same folder as originals'**
  String get exportSameFolderAsOriginals;

  /// Field label for the per-source subfolder name.
  ///
  /// In en, this message translates to:
  /// **'Subfolder'**
  String get exportSubfolderLabel;

  /// Placeholder text for the subfolder input in Export.
  ///
  /// In en, this message translates to:
  /// **'Exports (blank = alongside)'**
  String get exportSubfolderHint;

  /// Placeholder when no destination folder is chosen.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder…'**
  String get exportChooseFolderHint;

  /// Checkbox label in Export and Transfer dialogs.
  ///
  /// In en, this message translates to:
  /// **'Open folder when done'**
  String get exportOpenFolderWhenDone;

  /// Card heading in the Export dialog.
  ///
  /// In en, this message translates to:
  /// **'Size & quality'**
  String get exportSectionSizeQuality;

  /// Field label for the output image long-edge size.
  ///
  /// In en, this message translates to:
  /// **'Long edge'**
  String get exportLongEdgeLabel;

  /// Field label for the output compression quality slider.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get exportQualityLabel;

  /// Field label for the output image format dropdown.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get exportFormatLabel;

  /// Checkbox label in the Export dialog.
  ///
  /// In en, this message translates to:
  /// **'Sharpen after resize'**
  String get exportSharpenAfterResize;

  /// Checkbox label before the max MB input in the Export dialog.
  ///
  /// In en, this message translates to:
  /// **'Limit file size to'**
  String get exportLimitFileSize;

  /// Card heading for the live output filename preview in the Export dialog.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get exportSectionOutput;

  /// Live example output filename line in the Export dialog.
  ///
  /// In en, this message translates to:
  /// **'e.g.  {preview}'**
  String exportOutputExample(String preview);

  /// Caveat note in the Export dialog's Output card.
  ///
  /// In en, this message translates to:
  /// **'Embedded-preview export — the in-camera look (great for proofs/web), not a Capture One / Lightroom render.'**
  String get exportEmbeddedPreviewNote;

  /// Primary confirm button in the Export dialog for local export.
  ///
  /// In en, this message translates to:
  /// **'Export {count}'**
  String exportSubmitButton(int count);

  /// Primary confirm button in the Export dialog when uploading to a delivery server.
  ///
  /// In en, this message translates to:
  /// **'Export & upload {count}'**
  String exportSubmitUploadButton(int count);

  /// Dialog title of the in-place Rename dialog.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Rename 1 photo} other{Rename {count} photos}}'**
  String renameTitle(int count);

  /// Placeholder text for the job name field in the Rename dialog.
  ///
  /// In en, this message translates to:
  /// **'Job name (the Job-name element)'**
  String get renameJobNameHint;

  /// Section heading above the old -> new filename preview in the Rename dialog.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get renameSectionPreview;

  /// Overflow note below the first 4 preview rows in the Rename dialog.
  ///
  /// In en, this message translates to:
  /// **'…and {count} more'**
  String renameAndMore(int count);

  /// Explanatory note at the bottom of the Rename dialog.
  ///
  /// In en, this message translates to:
  /// **'Renames the files in place (with their .xmp sidecars). Name clashes get a _2, _3… suffix.'**
  String get renameInPlaceNote;

  /// Primary confirm button in the Rename dialog.
  ///
  /// In en, this message translates to:
  /// **'Rename {count}'**
  String renameSubmitButton(int count);

  /// Disclosure toggle in NameBuilder when folder pattern is shown.
  ///
  /// In en, this message translates to:
  /// **'Customise filename & folders'**
  String get nameBuilderCustomiseFilenameFolders;

  /// Disclosure toggle in NameBuilder when only filename pattern is shown.
  ///
  /// In en, this message translates to:
  /// **'Customise filename'**
  String get nameBuilderCustomiseFilename;

  /// Row label for the filename pattern field in NameBuilder.
  ///
  /// In en, this message translates to:
  /// **'Filename'**
  String get nameBuilderFilenameLabel;

  /// Placeholder in the filename pattern field.
  ///
  /// In en, this message translates to:
  /// **'Type here, or insert elements below…'**
  String get nameBuilderFilenameHint;

  /// Row label for the folder pattern field in NameBuilder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get nameBuilderFolderLabel;

  /// Placeholder in the folder pattern field.
  ///
  /// In en, this message translates to:
  /// **'Optional sub-folders, e.g. {example}'**
  String nameBuilderFolderHint(String example);

  /// Section heading above the insertable naming elements palette.
  ///
  /// In en, this message translates to:
  /// **'Elements'**
  String get nameBuilderSectionElements;

  /// Row label for the shoot/job name input in NameBuilder.
  ///
  /// In en, this message translates to:
  /// **'Job name'**
  String get nameBuilderJobNameLabel;

  /// Placeholder for the job name input in NameBuilder.
  ///
  /// In en, this message translates to:
  /// **'e.g. Wedding-Anna (used by the Job-name element)'**
  String get nameBuilderJobNameHint;

  /// Dropdown placeholder when the current naming pattern does not match a saved preset.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get nameBuilderCustomPreset;

  /// Tooltip on the naming preset menu button.
  ///
  /// In en, this message translates to:
  /// **'Preset actions'**
  String get nameBuilderPresetActionsTooltip;

  /// Menu item to save the current naming pattern as a preset.
  ///
  /// In en, this message translates to:
  /// **'Save as new preset…'**
  String get nameBuilderSaveAsNewPreset;

  /// Menu item to delete a user-saved naming preset.
  ///
  /// In en, this message translates to:
  /// **'Delete \'{name}\''**
  String nameBuilderDeletePreset(String name);

  /// Row label for the live filename example in NameBuilder.
  ///
  /// In en, this message translates to:
  /// **'Example'**
  String get nameBuilderExampleLabel;

  /// Element palette group heading in NameBuilder.
  ///
  /// In en, this message translates to:
  /// **'Job'**
  String get nameBuilderGroupJob;

  /// Element palette group heading in NameBuilder.
  ///
  /// In en, this message translates to:
  /// **'Date & time'**
  String get nameBuilderGroupDateTime;

  /// Element palette group heading in NameBuilder.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get nameBuilderGroupFile;

  /// Counter width menu item in NameBuilder.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 digit} other{{count} digits}}'**
  String nameBuilderDigitsCount(int count);

  /// Dialog title when saving a naming preset.
  ///
  /// In en, this message translates to:
  /// **'Save naming preset'**
  String get nameBuilderSavePresetTitle;

  /// Naming element: the job name typed by the user. Must differ from the other naming elements and contain no braces.
  ///
  /// In en, this message translates to:
  /// **'Job name'**
  String get nameElementJobName;

  /// Naming element: a running number; the digit count is added after it. Must differ from the other naming elements and contain no braces.
  ///
  /// In en, this message translates to:
  /// **'Counter'**
  String get nameElementCounter;

  /// Naming element: the capture date or time, opens a format menu. Must differ from the other naming elements and contain no braces.
  ///
  /// In en, this message translates to:
  /// **'Date / time'**
  String get nameElementDateTime;

  /// Naming element: the filename before renaming. Must differ from the other naming elements and contain no braces.
  ///
  /// In en, this message translates to:
  /// **'Original filename'**
  String get nameElementOriginalFilename;

  /// Naming element: the digits in the original filename. Must differ from the other naming elements and contain no braces.
  ///
  /// In en, this message translates to:
  /// **'Original counter'**
  String get nameElementOriginalCounter;

  /// Naming element: the camera model. Must differ from the other naming elements and contain no braces.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get nameElementCamera;

  /// Naming element: the camera serial number. Must differ from the other naming elements and contain no braces.
  ///
  /// In en, this message translates to:
  /// **'Camera serial'**
  String get nameElementCameraSerial;

  /// Naming element: the total number of shutter releases. Must differ from the other naming elements and contain no braces.
  ///
  /// In en, this message translates to:
  /// **'Shutter count'**
  String get nameElementShutterCount;

  /// Naming element: a full date; an example follows in brackets. Must differ from the other naming elements and contain no braces.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get nameElementDate;

  /// Naming element: year and month; an example follows in brackets. Must differ from the other naming elements and contain no braces.
  ///
  /// In en, this message translates to:
  /// **'Year-month'**
  String get nameElementYearMonth;

  /// Naming element: the year; an example follows in brackets. Must differ from the other naming elements and contain no braces.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get nameElementYear;

  /// Naming element: the month as a number; an example follows in brackets. Must differ from the other naming elements and contain no braces.
  ///
  /// In en, this message translates to:
  /// **'Month number'**
  String get nameElementMonthNumber;

  /// Naming element: the month name; an example follows in brackets. Must differ from the other naming elements and contain no braces.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get nameElementMonth;

  /// Naming element: the day of the week; an example follows in brackets. Must differ from the other naming elements and contain no braces.
  ///
  /// In en, this message translates to:
  /// **'Weekday'**
  String get nameElementWeekday;

  /// Naming element: the time of day; an example follows in brackets. Must differ from the other naming elements and contain no braces.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get nameElementTime;

  /// Display name for the built-in Keep filenames naming preset.
  ///
  /// In en, this message translates to:
  /// **'Keep filenames'**
  String get namePresetKeepFilenames;

  /// Display name for the built-in Year / date_shoot / name naming preset.
  ///
  /// In en, this message translates to:
  /// **'Year / date_shoot / name'**
  String get namePresetYearDateShoot;

  /// Display name for the built-in Year / month / name naming preset.
  ///
  /// In en, this message translates to:
  /// **'Year / month / name'**
  String get namePresetYearMonth;

  /// Display name for the built-in Timestamped naming preset.
  ///
  /// In en, this message translates to:
  /// **'Timestamped'**
  String get namePresetTimestamped;

  /// Tooltip on the Send to external editor toolbar button.
  ///
  /// In en, this message translates to:
  /// **'Send the selection to {editor} ({shortcut})'**
  String sendToTooltip(String editor, String shortcut);

  /// Button and menu label for sending photos to an external editor.
  ///
  /// In en, this message translates to:
  /// **'Send to {editor}'**
  String sendToEditorLabel(String editor);

  /// Tooltip on the dropdown arrow next to the Send to toolbar button.
  ///
  /// In en, this message translates to:
  /// **'Send to another editor'**
  String get sendToAnotherEditorTooltip;

  /// Title of the transfer dialog when moving photos.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Move 1 photo} other{Move {count} photos}}'**
  String transferMoveTitle(int count);

  /// Title of the transfer dialog when copying photos.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Copy 1 photo} other{Copy {count} photos}}'**
  String transferCopyTitle(int count);

  /// Section heading in the Copy/Move dialog.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get transferDestinationSection;

  /// Placeholder when no destination folder has been chosen in the Copy/Move dialog.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder…'**
  String get transferChooseFolderHint;

  /// Hint text for the optional subfolder input in the Copy/Move dialog.
  ///
  /// In en, this message translates to:
  /// **'Subfolder (optional, e.g. selects)'**
  String get transferSubfolderHint;

  /// Checkbox label in the Copy/Move dialog.
  ///
  /// In en, this message translates to:
  /// **'Include XMP sidecars'**
  String get transferIncludeSidecars;

  /// Checkbox label in the Copy/Move dialog.
  ///
  /// In en, this message translates to:
  /// **'Open folder when done'**
  String get transferOpenFolderWhenDone;

  /// Explanatory footnote in the Move dialog.
  ///
  /// In en, this message translates to:
  /// **'Move copies the originals to the destination and removes them from their current folder — only after each copy is verified.'**
  String get transferMoveHelp;

  /// Explanatory footnote in the Copy dialog.
  ///
  /// In en, this message translates to:
  /// **'Copy duplicates the originals; the files stay where they are.'**
  String get transferCopyHelp;

  /// Primary submit button in the Move dialog.
  ///
  /// In en, this message translates to:
  /// **'Move {count}'**
  String transferMoveButton(int count);

  /// Primary submit button in the Copy dialog.
  ///
  /// In en, this message translates to:
  /// **'Copy {count}'**
  String transferCopyButton(int count);

  /// Title of the ContactSheet upload/pull dialog.
  ///
  /// In en, this message translates to:
  /// **'ContactSheet'**
  String get csDialogTitle;

  /// Segmented button option to send photos to ContactSheet.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get csModeSend;

  /// Segmented button option and submit button to pull client marks from ContactSheet.
  ///
  /// In en, this message translates to:
  /// **'Pull marks'**
  String get csPullMarksButton;

  /// Submit button when sending all visible photos because nothing is selected.
  ///
  /// In en, this message translates to:
  /// **'Send all {count}'**
  String csSendAllButton(int count);

  /// Submit button when sending selected photos to ContactSheet.
  ///
  /// In en, this message translates to:
  /// **'Send {count}'**
  String csSendCountButton(int count);

  /// Section heading for the ContactSheet server settings.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get csSectionServer;

  /// Button to expand collapsed ContactSheet server or layout settings.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get csChangeButton;

  /// Placeholder URL for the ContactSheet server field.
  ///
  /// In en, this message translates to:
  /// **'https://contactsheet.example.com'**
  String get csServerUrlHint;

  /// Placeholder for the ContactSheet personal access token field.
  ///
  /// In en, this message translates to:
  /// **'Access token (cs_pat_…)'**
  String get csAccessTokenHint;

  /// Warning banner in ContactSheet dialog when sending all visible photos.
  ///
  /// In en, this message translates to:
  /// **'Nothing is selected — this sends all {count} visible photos. Select photos first to send only those.'**
  String csNothingSelectedWarning(int count);

  /// Section heading for choosing a ContactSheet gallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get csSectionGallery;

  /// Segmented button option to pick an existing gallery or create a manual chain.
  ///
  /// In en, this message translates to:
  /// **'Pick gallery'**
  String get csPickGallery;

  /// Segmented button option to create/reuse a structured shoot gallery hierarchy.
  ///
  /// In en, this message translates to:
  /// **'New shoot'**
  String get csNewShoot;

  /// Status line while fetching the gallery tree from ContactSheet.
  ///
  /// In en, this message translates to:
  /// **'Loading galleries…'**
  String get csLoadingGalleries;

  /// Prompt in New shoot mode before galleries have been loaded.
  ///
  /// In en, this message translates to:
  /// **'Load the galleries to choose where the shoot goes.'**
  String get csLoadGalleriesForShootHint;

  /// Button to load galleries in New shoot mode.
  ///
  /// In en, this message translates to:
  /// **'Load'**
  String get csLoadButton;

  /// Field label for the parent gallery in New shoot mode.
  ///
  /// In en, this message translates to:
  /// **'Parent'**
  String get csJobParentLabel;

  /// Dropdown option meaning the root level of ContactSheet (no parent gallery).
  ///
  /// In en, this message translates to:
  /// **'(Top level)'**
  String get csTopLevel;

  /// Field label and layout summary token for the year level in New shoot mode.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get csJobYearLabel;

  /// Field label and layout summary token for the shoot gallery name.
  ///
  /// In en, this message translates to:
  /// **'Shoot'**
  String get csJobShootLabel;

  /// Example shoot name placeholder in New shoot mode.
  ///
  /// In en, this message translates to:
  /// **'e.g. Smith Wedding'**
  String get csJobShootHint;

  /// Checkbox to place shoots inside a year parent gallery.
  ///
  /// In en, this message translates to:
  /// **'Group shoots by year'**
  String get csJobGroupByYear;

  /// Field label for the upload sub-gallery name in New shoot mode.
  ///
  /// In en, this message translates to:
  /// **'Upload into'**
  String get csJobUploadIntoLabel;

  /// Hint text for the upload sub-gallery field in New shoot mode.
  ///
  /// In en, this message translates to:
  /// **'Blank = straight into the shoot'**
  String get csJobUploadIntoHint;

  /// Field label for sibling sub-galleries to create alongside the upload gallery.
  ///
  /// In en, this message translates to:
  /// **'Also create'**
  String get csJobAlsoCreateLabel;

  /// Hint text for the sibling sub-galleries field in New shoot mode.
  ///
  /// In en, this message translates to:
  /// **'Optional, comma-separated, e.g. Final'**
  String get csJobAlsoCreateHint;

  /// Checkbox to create the upload gallery in ContactSheet Review mode.
  ///
  /// In en, this message translates to:
  /// **'Create the upload gallery in Review mode'**
  String get csJobCreateReviewMode;

  /// Collapsed summary of the shoot gallery layout without Review mode.
  ///
  /// In en, this message translates to:
  /// **'Layout: {summary}'**
  String csJobLayoutSummary(String summary);

  /// Collapsed summary of the shoot gallery layout with Review mode enabled.
  ///
  /// In en, this message translates to:
  /// **'Layout: {summary} (Review)'**
  String csJobLayoutSummaryReview(String summary);

  /// Appends sibling gallery names to the collapsed layout summary.
  ///
  /// In en, this message translates to:
  /// **'{base} + {siblings}'**
  String csJobLayoutWithSiblings(String base, String siblings);

  /// Hint when year or shoot name is missing in New shoot mode.
  ///
  /// In en, this message translates to:
  /// **'Fill in year and shoot.'**
  String get csJobFillYearAndShoot;

  /// Hint when shoot name is missing in New shoot mode without year grouping.
  ///
  /// In en, this message translates to:
  /// **'Fill in the shoot.'**
  String get csJobFillShoot;

  /// Preview status for an existing gallery that already contains photos.
  ///
  /// In en, this message translates to:
  /// **'exists · {count} photos'**
  String csJobStatusExistsPhotos(int count);

  /// Preview status for an existing empty gallery or parent level.
  ///
  /// In en, this message translates to:
  /// **'exists'**
  String get csJobStatusExists;

  /// Preview status for a gallery that will be created.
  ///
  /// In en, this message translates to:
  /// **'new'**
  String get csJobStatusNew;

  /// Preview warning when multiple sibling galleries share the same name.
  ///
  /// In en, this message translates to:
  /// **'{count} with this name — rename one on ContactSheet'**
  String csJobStatusAmbiguous(int count);

  /// Preview note on the target gallery when it will be created in Review mode.
  ///
  /// In en, this message translates to:
  /// **'upload here · Review'**
  String get csJobNoteUploadHereReview;

  /// Preview note on the target gallery receiving uploads.
  ///
  /// In en, this message translates to:
  /// **'upload here'**
  String get csJobNoteUploadHere;

  /// Prompt in Pull mode before galleries have been loaded.
  ///
  /// In en, this message translates to:
  /// **'Load the gallery the client reviewed.'**
  String get csPullLoadGalleryHint;

  /// Prompt in Send mode before galleries have been loaded.
  ///
  /// In en, this message translates to:
  /// **'Create a new gallery, or load existing ones.'**
  String get csSendLoadGalleryHint;

  /// Count of loaded ContactSheet galleries.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 gallery} other{{count} galleries}}'**
  String csGalleryCount(int count);

  /// Button label while loading galleries from ContactSheet.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get csLoading;

  /// Button to fetch existing galleries from ContactSheet.
  ///
  /// In en, this message translates to:
  /// **'Load existing'**
  String get csLoadExisting;

  /// Button to refresh the loaded gallery list from ContactSheet.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get csReload;

  /// Shows the selected gallery path in Pull mode.
  ///
  /// In en, this message translates to:
  /// **'From: {path}'**
  String csSelectedFrom(String path);

  /// Shows the selected destination gallery path in Send mode.
  ///
  /// In en, this message translates to:
  /// **'Into: {path}'**
  String csSelectedInto(String path);

  /// Placeholder for the top-level new gallery name before loading existing galleries.
  ///
  /// In en, this message translates to:
  /// **'New gallery name'**
  String get csNewGalleryNameHint;

  /// Section heading for Pull options in the ContactSheet dialog.
  ///
  /// In en, this message translates to:
  /// **'Pull'**
  String get csSectionPull;

  /// Explanatory text under the Pull section in the ContactSheet dialog.
  ///
  /// In en, this message translates to:
  /// **'Fetches client ratings + colours and applies them to the matching photos by filename (selecting the ones the client marked).'**
  String get csPullDescription;

  /// Field label for choosing which client marks to pull.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get csPullApplyLabel;

  /// Pull filter option to apply every photo the client rated, coloured, or liked.
  ///
  /// In en, this message translates to:
  /// **'All marked'**
  String get csPullFilterAll;

  /// Pull filter option for liked photos only.
  ///
  /// In en, this message translates to:
  /// **'Liked'**
  String get csPullFilterLiked;

  /// Pull filter option for rated photos only.
  ///
  /// In en, this message translates to:
  /// **'Rated'**
  String get csPullFilterRated;

  /// Checkbox to import client-made collections as saved selections.
  ///
  /// In en, this message translates to:
  /// **'Import collections as saved selections'**
  String get csPullImportCollections;

  /// Section heading for JPEG size and quality in the ContactSheet dialog.
  ///
  /// In en, this message translates to:
  /// **'Size & quality'**
  String get csSectionSizeQuality;

  /// Field label for the exported JPEG long-edge size in ContactSheet.
  ///
  /// In en, this message translates to:
  /// **'Long edge'**
  String get csLongEdgeLabel;

  /// Pixel size choice in the ContactSheet long-edge dropdown.
  ///
  /// In en, this message translates to:
  /// **'{pixels} px'**
  String csSizePixels(int pixels);

  /// Field label for JPEG quality slider in ContactSheet.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get csQualityLabel;

  /// Explanatory footnote in Send mode of the ContactSheet dialog.
  ///
  /// In en, this message translates to:
  /// **'Renders JPEGs (in-camera look) and uploads them to the gallery.'**
  String get csSendDescription;

  /// Search field placeholder in the ContactSheet gallery picker.
  ///
  /// In en, this message translates to:
  /// **'Search galleries…'**
  String get csSearchGalleriesHint;

  /// Empty state in the ContactSheet gallery picker when search matches nothing.
  ///
  /// In en, this message translates to:
  /// **'No galleries match.'**
  String get csNoGalleriesMatch;

  /// Row in the ContactSheet gallery picker to create a new top-level gallery.
  ///
  /// In en, this message translates to:
  /// **'New gallery…'**
  String get csNewGalleryRow;

  /// Tooltip on the + button next to an existing gallery row.
  ///
  /// In en, this message translates to:
  /// **'New sub-gallery'**
  String get csNewSubGalleryTooltip;

  /// Inline text field placeholder when naming a new gallery in the picker.
  ///
  /// In en, this message translates to:
  /// **'New gallery name…'**
  String get csNewGalleryInlineHint;

  /// Tooltip on the + button to nest another new gallery level.
  ///
  /// In en, this message translates to:
  /// **'Nested sub-gallery'**
  String get csNestedSubGalleryTooltip;

  /// Error when ContactSheet cannot be reached over the network.
  ///
  /// In en, this message translates to:
  /// **'Could not reach ContactSheet ({error})'**
  String csErrorUnreachable(String error);

  /// Error when ContactSheet returns HTTP 401 or 403.
  ///
  /// In en, this message translates to:
  /// **'Not authorised — check the token and its scopes'**
  String get csErrorNotAuthorised;

  /// Error when ContactSheet returns HTTP 404.
  ///
  /// In en, this message translates to:
  /// **'Not found — check the URL or gallery'**
  String get csErrorNotFound;

  /// Error when ContactSheet returns another unexpected HTTP status.
  ///
  /// In en, this message translates to:
  /// **'Server returned {statusCode}'**
  String csErrorServerStatus(int statusCode);

  /// Error when the chosen parent gallery disappeared before uploading.
  ///
  /// In en, this message translates to:
  /// **'The parent gallery no longer exists on ContactSheet'**
  String get csErrorParentGone;

  /// Error when multiple galleries share the same name at one level.
  ///
  /// In en, this message translates to:
  /// **'{count} galleries are named “{name}” at the same level — rename one on ContactSheet or pick the gallery by hand'**
  String csErrorAmbiguousName(int count, String name);

  /// Error when a ContactSheet send has no resolved gallery ID.
  ///
  /// In en, this message translates to:
  /// **'No gallery to upload into'**
  String get csErrorNoGallery;

  /// Error when no JPEG files were produced for ContactSheet upload.
  ///
  /// In en, this message translates to:
  /// **'Nothing was rendered to upload'**
  String get csErrorNothingRendered;

  /// Error when pulling ContactSheet marks with no folder open.
  ///
  /// In en, this message translates to:
  /// **'No folder is open'**
  String get csErrorNoFolderOpen;

  /// Suffix in the ContactSheet pull notice when some marks belonged to files uploaded from a different folder.
  ///
  /// In en, this message translates to:
  /// **'{count} skipped (uploaded from another folder)'**
  String noticeCsPullSkippedOtherFolder(int count);

  /// Dialog title when adding a new FTP/FTPS/SFTP delivery server.
  ///
  /// In en, this message translates to:
  /// **'Add server'**
  String get deliveryAddServerTitle;

  /// Dialog title when editing an existing delivery server.
  ///
  /// In en, this message translates to:
  /// **'Edit server'**
  String get deliveryEditServerTitle;

  /// Hint text for the delivery server display name field.
  ///
  /// In en, this message translates to:
  /// **'Name (e.g. AP wire)'**
  String get deliveryNameHint;

  /// Dropdown option for explicit FTP over TLS.
  ///
  /// In en, this message translates to:
  /// **'FTPS (explicit TLS)'**
  String get deliveryProtocolFtps;

  /// Security note shown when plain FTP is selected.
  ///
  /// In en, this message translates to:
  /// **'Plain FTP sends the password unencrypted — fine on a LAN/VPN, avoid on the open internet.'**
  String get deliveryPlainFtpWarning;

  /// Hint text for the delivery server hostname field.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get deliveryHostHint;

  /// Hint text for the delivery server port field.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get deliveryPortHint;

  /// Checkbox to allow self-signed TLS certificates on FTPS servers.
  ///
  /// In en, this message translates to:
  /// **'Accept self-signed certificate'**
  String get deliveryAcceptSelfSigned;

  /// Hint text for the delivery server username field.
  ///
  /// In en, this message translates to:
  /// **'Username (empty = anonymous)'**
  String get deliveryUsernameHint;

  /// Hint text for the SFTP private key file path.
  ///
  /// In en, this message translates to:
  /// **'Private key file (empty = password auth)'**
  String get deliveryKeyFileHint;

  /// Tooltip on the folder icon button to choose an SFTP private key file.
  ///
  /// In en, this message translates to:
  /// **'Choose key file'**
  String get deliveryChooseKeyFileTooltip;

  /// Hint text for the password field when an SFTP key file is set.
  ///
  /// In en, this message translates to:
  /// **'Key passphrase (empty = unencrypted key)'**
  String get deliveryKeyPassphraseHint;

  /// Hint text for the delivery server password field.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get deliveryPasswordHint;

  /// Hint text for the delivery server remote directory field.
  ///
  /// In en, this message translates to:
  /// **'Remote folder (e.g. incoming/photos)'**
  String get deliveryRemoteFolderHint;

  /// Button to verify delivery server login and remote folder.
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get deliveryTestConnectionButton;

  /// Success message after Test connection succeeds.
  ///
  /// In en, this message translates to:
  /// **'Connection OK — logged in, folder reachable.'**
  String get deliveryConnectionOk;

  /// darktable status when the sidecar shows no development edits.
  ///
  /// In en, this message translates to:
  /// **'No edits detected'**
  String get darktableStatusNoEdits;

  /// darktable status when the sidecar contains development edits.
  ///
  /// In en, this message translates to:
  /// **'Edited in darktable'**
  String get darktableStatusEdited;

  /// darktable status when the sidecar could not be inspected.
  ///
  /// In en, this message translates to:
  /// **'Edit status unknown'**
  String get darktableStatusUnknown;

  /// Badge line showing the number of darktable duplicate sidecars.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{darktable · 1 duplicate} other{darktable · {count} duplicates}}'**
  String darktableBadgeDuplicates(int count);

  /// Tooltip on the darktable badge when there are no duplicates.
  ///
  /// In en, this message translates to:
  /// **'{title}\nPreview excludes darktable edits.'**
  String darktableTooltip(String title);

  /// Tooltip on the darktable badge when duplicates can be opened by clicking.
  ///
  /// In en, this message translates to:
  /// **'{title}\nPreview excludes darktable edits.\nClick to manage duplicates.'**
  String darktableTooltipWithDuplicates(String title);

  /// Title of the dialog listing darktable duplicate sidecars.
  ///
  /// In en, this message translates to:
  /// **'darktable duplicates'**
  String get darktableDialogTitle;

  /// Error shown in the darktable duplicates dialog when saving a sidecar fails.
  ///
  /// In en, this message translates to:
  /// **'Could not save {filename}. Refresh the folder and check file permissions.'**
  String darktableSaveError(String filename);

  /// Heading for the original version in the darktable duplicates dialog.
  ///
  /// In en, this message translates to:
  /// **'Original · {status}'**
  String darktableOriginalStatus(String status);

  /// Explanation of how darktable versions share a preview.
  ///
  /// In en, this message translates to:
  /// **'All versions share one preview. Edit the original in the grid. Open darktable to view edits or delete a duplicate.'**
  String get darktableOriginalNote;

  /// Heading for a numbered duplicate in the darktable duplicates dialog.
  ///
  /// In en, this message translates to:
  /// **'Duplicate {number} · {status}'**
  String darktableDuplicateStatus(int number, String status);

  /// Notice when a darktable duplicate XMP is not writable.
  ///
  /// In en, this message translates to:
  /// **'Read only. Check the XMP and its original.'**
  String get darktableReadOnly;

  /// Footer instructions in the darktable duplicates dialog.
  ///
  /// In en, this message translates to:
  /// **'Marks save directly to each XMP. In darktable, enable checking for updated XMP files at startup and reload them. Picks are only visible in Cullimingo.'**
  String get darktableFooterNote;

  /// Shown when the keyword field is prefilled with the last used keywords.
  ///
  /// In en, this message translates to:
  /// **'Last used. Enter applies them, typing replaces them.'**
  String get keywordsLastUsed;

  /// Title of the question before saving would remove keywords the editor did not show.
  ///
  /// In en, this message translates to:
  /// **'Remove other keywords?'**
  String get keywordsReplaceTitle;

  /// Body of that question, ending with the keywords that would be lost.
  ///
  /// In en, this message translates to:
  /// **'Saving removes keywords that weren’t shown here: {keywords}'**
  String keywordsReplaceBody(String keywords);

  /// Button that confirms removing those keywords.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get keywordsReplaceConfirm;

  /// Title of the Keywords dialog and label for the Keywords template field.
  ///
  /// In en, this message translates to:
  /// **'Keywords'**
  String get keywordsDialogTitle;

  /// Example keywords placeholder in the Keywords dialog.
  ///
  /// In en, this message translates to:
  /// **'sunset, beach, portrait'**
  String get keywordsDialogHint;

  /// Subtitle in the Keywords dialog when editing multiple photos.
  ///
  /// In en, this message translates to:
  /// **'Applies to {count} photos (replaces their keywords)'**
  String keywordsAppliesToPhotos(int count);

  /// How to type keywords, under the field in the Keywords dialog and the Metadata template. | is the separator itself.
  ///
  /// In en, this message translates to:
  /// **'Separate with commas; use | for levels (e.g. animals | dogs)'**
  String get keywordsCommaSeparated;

  /// Tooltip on the remove-row icon button in structured IPTC tables.
  ///
  /// In en, this message translates to:
  /// **'Remove row'**
  String get iptcTableRemoveRowTooltip;

  /// Button to append a row to a structured IPTC table.
  ///
  /// In en, this message translates to:
  /// **'Add row'**
  String get iptcTableAddRow;

  /// Heading for the IPTC Locations Shown structured table.
  ///
  /// In en, this message translates to:
  /// **'Locations shown'**
  String get iptcTableLocationsShown;

  /// Heading for the IPTC Artwork or Object structured table.
  ///
  /// In en, this message translates to:
  /// **'Artwork or object'**
  String get iptcTableArtworkOrObject;

  /// Heading for the PLUS Image Creators structured table.
  ///
  /// In en, this message translates to:
  /// **'Image creators'**
  String get iptcTableImageCreators;

  /// Heading for the PLUS Copyright Owners structured table.
  ///
  /// In en, this message translates to:
  /// **'Copyright owners'**
  String get iptcTableCopyrightOwners;

  /// Heading for the PLUS Licensors structured table.
  ///
  /// In en, this message translates to:
  /// **'Licensors'**
  String get iptcTableLicensors;

  /// Heading for the IPTC Registry Entries structured table.
  ///
  /// In en, this message translates to:
  /// **'Registry entries'**
  String get iptcTableRegistryEntries;

  /// Column header in the Locations shown IPTC table.
  ///
  /// In en, this message translates to:
  /// **'Sublocation'**
  String get iptcColSublocation;

  /// Column header in the Locations shown IPTC table.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get iptcColCity;

  /// Column header in the Locations shown IPTC table.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get iptcColState;

  /// Column header in the Locations shown IPTC table.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get iptcColCountry;

  /// Column header for ISO country code in the Locations shown IPTC table.
  ///
  /// In en, this message translates to:
  /// **'ISO'**
  String get iptcColIso;

  /// Column header in the Locations shown IPTC table.
  ///
  /// In en, this message translates to:
  /// **'World region'**
  String get iptcColWorldRegion;

  /// Column header in the Locations shown IPTC table.
  ///
  /// In en, this message translates to:
  /// **'Location ID'**
  String get iptcColLocationId;

  /// Column header in the Artwork or object IPTC table.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get iptcColTitle;

  /// Column header in the Artwork or object IPTC table.
  ///
  /// In en, this message translates to:
  /// **'Creator'**
  String get iptcColCreator;

  /// Column header in the Artwork or object IPTC table.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get iptcColSource;

  /// Column header in the Artwork or object IPTC table.
  ///
  /// In en, this message translates to:
  /// **'Copyright'**
  String get iptcColCopyright;

  /// Column header in entity and licensor IPTC tables.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get iptcColName;

  /// Column header in entity IPTC tables.
  ///
  /// In en, this message translates to:
  /// **'Identifier'**
  String get iptcColIdentifier;

  /// Column header in the Licensors IPTC table.
  ///
  /// In en, this message translates to:
  /// **'ID'**
  String get iptcColId;

  /// Column header in the Licensors IPTC table.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get iptcColPhone;

  /// Column header in the Licensors IPTC table.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get iptcColEmail;

  /// Column header in the Licensors IPTC table.
  ///
  /// In en, this message translates to:
  /// **'URL'**
  String get iptcColUrl;

  /// Column header in the Registry entries IPTC table.
  ///
  /// In en, this message translates to:
  /// **'Item ID'**
  String get iptcColItemId;

  /// Column header in the Registry entries IPTC table.
  ///
  /// In en, this message translates to:
  /// **'Org ID'**
  String get iptcColOrgId;

  /// Left navigation tab in the Metadata and Metadata template editors.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get iptcTabContent;

  /// Left navigation tab in the Metadata and Metadata template editors.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get iptcTabLocation;

  /// Left navigation tab in the Metadata and Metadata template editors.
  ///
  /// In en, this message translates to:
  /// **'Rights'**
  String get iptcTabRights;

  /// Left navigation tab in the Metadata and Metadata template editors.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get iptcTabStatus;

  /// Left navigation tab in the Metadata and Metadata template editors.
  ///
  /// In en, this message translates to:
  /// **'AI'**
  String get iptcTabAi;

  /// Left navigation tab for repeatable structured IPTC tables.
  ///
  /// In en, this message translates to:
  /// **'Tables'**
  String get iptcTabTables;

  /// Left navigation tab for keywords in the Metadata template editor.
  ///
  /// In en, this message translates to:
  /// **'Keywords'**
  String get iptcTabKeywords;

  /// File picker filter label for .xmp metadata template files.
  ///
  /// In en, this message translates to:
  /// **'XMP templates'**
  String get xmpTemplatesFileTypeLabel;

  /// Error dialog title when loading an XMP template file fails.
  ///
  /// In en, this message translates to:
  /// **'Could not load the template'**
  String get iptcLoadTemplateErrorTitle;

  /// Error dialog title when saving an XMP template file fails.
  ///
  /// In en, this message translates to:
  /// **'Could not save the template'**
  String get iptcSaveTemplateErrorTitle;

  /// Error message when an XMP template file cannot be opened.
  ///
  /// In en, this message translates to:
  /// **'The file could not be opened. Check that it still exists and is readable.'**
  String get templateFileErrorOpenFailed;

  /// Error message when a selected file is not valid XMP.
  ///
  /// In en, this message translates to:
  /// **'This is not an XMP template. Choose a .xmp file saved from a metadata template — by Photo Mechanic, Adobe Bridge, or Cullimingo.'**
  String get templateFileErrorNotXmp;

  /// Error message when an XMP file has no IPTC fields or keywords.
  ///
  /// In en, this message translates to:
  /// **'This XMP file contains no template fields — nothing to load.'**
  String get templateFileErrorEmpty;

  /// Error message when saving an XMP template file fails.
  ///
  /// In en, this message translates to:
  /// **'The file could not be written. Check that the folder exists and is writable.'**
  String get templateFileErrorWriteFailed;

  /// Template apply mode that overwrites the existing field value.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get iptcTextModeReplace;

  /// Template apply mode that prepends text before the existing field value.
  ///
  /// In en, this message translates to:
  /// **'Prefix'**
  String get iptcTextModePrefix;

  /// Template apply mode that appends text after the existing field value.
  ///
  /// In en, this message translates to:
  /// **'Append'**
  String get iptcTextModeAppend;

  /// Template keyword mode that merges template keywords into existing ones.
  ///
  /// In en, this message translates to:
  /// **'Add to existing'**
  String get iptcKeywordModeAdd;

  /// Title of the Metadata template editor dialog.
  ///
  /// In en, this message translates to:
  /// **'Metadata template'**
  String get iptcTemplateDialogTitle;

  /// Explanatory hint at the top of the Metadata template dialog.
  ///
  /// In en, this message translates to:
  /// **'Tick the fields to stamp onto photos. Unticked fields are left untouched. Use {exampleVars} variables and =code= replacements — they expand per photo when applied.'**
  String iptcTemplateHint(String exampleVars);

  /// Tooltip on Clear in the Metadata template dialog.
  ///
  /// In en, this message translates to:
  /// **'Empty every field, keyword and table'**
  String get iptcTemplateClearTooltip;

  /// Utility button to load a Photo Mechanic or Bridge XMP template.
  ///
  /// In en, this message translates to:
  /// **'Load XMP…'**
  String get iptcTemplateLoadXmp;

  /// Tooltip on Load XMP… in the Metadata template dialog.
  ///
  /// In en, this message translates to:
  /// **'Load an XMP template file (Photo Mechanic / Bridge)'**
  String get iptcTemplateLoadXmpTooltip;

  /// Utility button to save an XMP template file.
  ///
  /// In en, this message translates to:
  /// **'Save XMP…'**
  String get iptcTemplateSaveXmp;

  /// Tooltip on Save XMP… in the Metadata template dialog.
  ///
  /// In en, this message translates to:
  /// **'Save these values as an XMP template file'**
  String get iptcTemplateSaveXmpTooltip;

  /// Tooltip on the per-field recent values dropdown in the Metadata template dialog.
  ///
  /// In en, this message translates to:
  /// **'Recent values'**
  String get iptcTemplateRecentValuesTooltip;

  /// Example keywords placeholder in the Metadata template dialog.
  ///
  /// In en, this message translates to:
  /// **'sport, munich, final'**
  String get iptcTemplateKeywordsHint;

  /// Title of the IPTC metadata editor dialog.
  ///
  /// In en, this message translates to:
  /// **'Metadata'**
  String get iptcEditorDialogTitle;

  /// Title of the prompt when saving current IPTC fields as a named template.
  ///
  /// In en, this message translates to:
  /// **'Save as template'**
  String get iptcEditorSaveAsTemplateTitle;

  /// Tooltip on Clear in the Metadata editor.
  ///
  /// In en, this message translates to:
  /// **'Empty every field and table'**
  String get iptcEditorClearTooltip;

  /// Utility menu button to stamp a template onto the Metadata editor fields.
  ///
  /// In en, this message translates to:
  /// **'Load'**
  String get iptcEditorLoadButton;

  /// Tooltip on the Load template menu in the Metadata editor.
  ///
  /// In en, this message translates to:
  /// **'Stamp a metadata template onto the fields'**
  String get iptcEditorLoadTooltip;

  /// Menu item under Load to open a Photo Mechanic or Bridge XMP template file.
  ///
  /// In en, this message translates to:
  /// **'From XMP file…'**
  String get iptcEditorLoadFromXmpFile;

  /// Utility button to save current Metadata editor fields as a named template.
  ///
  /// In en, this message translates to:
  /// **'Save as…'**
  String get iptcEditorSaveAsButton;

  /// Tooltip on Save as… in the Metadata editor.
  ///
  /// In en, this message translates to:
  /// **'Save these fields as a named metadata template'**
  String get iptcEditorSaveAsTooltip;

  /// Utility button to copy all IPTC fields in the Metadata editor.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get iptcEditorCopyButton;

  /// Tooltip on Copy in the Metadata editor.
  ///
  /// In en, this message translates to:
  /// **'Copy all IPTC fields ({shortcut})'**
  String iptcEditorCopyTooltip(String shortcut);

  /// Utility button to paste copied IPTC fields in the Metadata editor.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get iptcEditorPasteButton;

  /// Tooltip on Paste in the Metadata editor.
  ///
  /// In en, this message translates to:
  /// **'Paste copied IPTC fields ({shortcut})'**
  String iptcEditorPasteTooltip(String shortcut);

  /// Button to reverse-geocode location fields from the photo's GPS coordinates.
  ///
  /// In en, this message translates to:
  /// **'From GPS'**
  String get iptcEditorFromGps;

  /// Disabled tooltip on From GPS when the photo lacks coordinates.
  ///
  /// In en, this message translates to:
  /// **'This photo has no GPS position'**
  String get iptcEditorNoGpsTooltip;

  /// Tooltip on From GPS when coordinates are available.
  ///
  /// In en, this message translates to:
  /// **'Fill city/state/country from the photo’s GPS position'**
  String get iptcEditorFromGpsTooltip;

  /// Position indicator in serial-captioning mode of the Metadata editor.
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String iptcEditorSerialCounter(int current, int total);

  /// Tooltip on the previous-photo chevron in serial-captioning mode.
  ///
  /// In en, this message translates to:
  /// **'Previous photo — saves edits ({pgUp} or {shiftEnter})'**
  String iptcEditorPrevPhotoTooltip(String pgUp, String shiftEnter);

  /// Tooltip on the next-photo chevron in serial-captioning mode.
  ///
  /// In en, this message translates to:
  /// **'Next photo — saves edits ({pgDn} or {enter})'**
  String iptcEditorNextPhotoTooltip(String pgDn, String enter);

  /// Banner shown at the top of the Metadata editor when editing multiple photos.
  ///
  /// In en, this message translates to:
  /// **'Editing {count} photos — only fields you change are applied.'**
  String iptcEditorBatchBanner(int count);

  /// Field placeholder when selected photos have different values in batch mode.
  ///
  /// In en, this message translates to:
  /// **'Mixed — leave to keep each photo’s value'**
  String get iptcEditorMixedHint;

  /// Placeholder in the Media topics autocomplete field.
  ///
  /// In en, this message translates to:
  /// **'Type to search the IPTC vocabulary…'**
  String get iptcEditorSearchTopicsHint;

  /// Button label when Date created is unset and no capture time is known.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get iptcEditorDateNotSet;

  /// Tooltip on the button that clears an explicit Date created value.
  ///
  /// In en, this message translates to:
  /// **'Clear (use capture time)'**
  String get iptcEditorClearDateTooltip;

  /// Footnote showing Date created currently falls back to the photo's EXIF capture time.
  ///
  /// In en, this message translates to:
  /// **'From capture time'**
  String get iptcEditorFromCaptureTime;

  /// Title of the Hot codes editor dialog.
  ///
  /// In en, this message translates to:
  /// **'Hot codes'**
  String get hotCodesDialogTitle;

  /// Explanatory paragraph at the top of the Hot codes editor.
  ///
  /// In en, this message translates to:
  /// **'A hot code fills several metadata fields at once: type its =code= in any Metadata-editor field and every field below is stamped (the field you typed in keeps its other text). Values may use =text codes= and {variablesToken}. Uses the same delimiter as the code replacements.'**
  String hotCodesHelp(String variablesToken);

  /// Button to add a new hot code card.
  ///
  /// In en, this message translates to:
  /// **'Add hot code'**
  String get hotCodesAddButton;

  /// Field label for the hot code name.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get hotCodesCodeLabel;

  /// Placeholder for a hot code name.
  ///
  /// In en, this message translates to:
  /// **'e.g. arena'**
  String get hotCodesCodeHint;

  /// Tooltip on the delete button for a hot code card.
  ///
  /// In en, this message translates to:
  /// **'Remove hot code'**
  String get hotCodesRemoveCodeTooltip;

  /// Button to add another IPTC field mapping to a hot code.
  ///
  /// In en, this message translates to:
  /// **'Add field'**
  String get hotCodesAddFieldButton;

  /// Placeholder for the stamped field value in a hot code.
  ///
  /// In en, this message translates to:
  /// **'value'**
  String get hotCodesValueHint;

  /// Tooltip on the remove button for one field row of a hot code.
  ///
  /// In en, this message translates to:
  /// **'Remove field'**
  String get hotCodesRemoveFieldTooltip;

  /// Title of the Code replacements editor dialog.
  ///
  /// In en, this message translates to:
  /// **'Code replacements'**
  String get codeTableDialogTitle;

  /// Explanatory paragraph at the top of the Code replacements editor.
  ///
  /// In en, this message translates to:
  /// **'Type a code between the delimiter (e.g. =ff=) in any template field and it expands to its text. Separate alternates with “ | ” — =ff#2= picks the second.'**
  String get codeTableHelp;

  /// Label for the single-character code delimiter field.
  ///
  /// In en, this message translates to:
  /// **'Delimiter'**
  String get codeTableDelimiterLabel;

  /// Section heading above the code-to-replacement rows.
  ///
  /// In en, this message translates to:
  /// **'Codes'**
  String get codeTableCodesSection;

  /// Button to append a code replacement row.
  ///
  /// In en, this message translates to:
  /// **'Add code'**
  String get codeTableAddCodeButton;

  /// Section heading above the live expansion preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get codeTablePreviewSection;

  /// Placeholder in the live preview input of the Code replacements dialog.
  ///
  /// In en, this message translates to:
  /// **'Type text with a =code= to preview…'**
  String get codeTablePreviewHint;

  /// Placeholder for the short code column.
  ///
  /// In en, this message translates to:
  /// **'code'**
  String get codeTableCodeHint;

  /// Placeholder for the replacement text column.
  ///
  /// In en, this message translates to:
  /// **'replacement  (alt1 | alt2)'**
  String get codeTableReplacementHint;

  /// Import problem line: the source file is gone.
  ///
  /// In en, this message translates to:
  /// **'Source not found'**
  String get copyIssueSourceMissing;

  /// Import problem line: the source file changed seconds ago.
  ///
  /// In en, this message translates to:
  /// **'Changed seconds ago (still being written?) — not copied, import again in a moment'**
  String get copyIssueSourceBusy;

  /// Import problem line: a folder or link has the destination name.
  ///
  /// In en, this message translates to:
  /// **'Destination exists and isn\'t a plain file: {path}'**
  String copyIssueNotPlainFile(String path);

  /// Import problem line: a different file has the destination name.
  ///
  /// In en, this message translates to:
  /// **'Destination exists and differs: {path}'**
  String copyIssueDiffers(String path);

  /// Import problem line: the copy failed its checksum check.
  ///
  /// In en, this message translates to:
  /// **'Hash mismatch after copy: {path}'**
  String copyIssueHashMismatch(String path);

  /// Import problem line: the source file changed during the copy.
  ///
  /// In en, this message translates to:
  /// **'Source changed while copying (still being written?)'**
  String get copyIssueSourceChanged;

  /// Import problem line: another file took the destination name during the copy.
  ///
  /// In en, this message translates to:
  /// **'Destination appeared during the copy and differs: {path}'**
  String copyIssueAppeared(String path);

  /// Import problem line: the destination drive was disconnected.
  ///
  /// In en, this message translates to:
  /// **'Destination drive isn\'t connected any more ({path})'**
  String copyIssueDriveGone(String path);

  /// Import problem line: a copy made no progress for too long.
  ///
  /// In en, this message translates to:
  /// **'Stopped responding (drive disconnected or network share hung?)'**
  String get copyIssueStalled;

  /// Import problem line: the import was cancelled while this file was being copied.
  ///
  /// In en, this message translates to:
  /// **'Cancelled mid-copy — check this file before relying on it'**
  String get copyIssueAbandoned;

  /// Import problem line: the copy ended without a result.
  ///
  /// In en, this message translates to:
  /// **'Copy stopped unexpectedly'**
  String get copyIssueStopped;

  /// Import problem line: the photo's darktable version would belong to another photo at the destination.
  ///
  /// In en, this message translates to:
  /// **'A darktable version would attach to {path}.'**
  String copyIssueDarktableClash(String path);

  /// Reason after a path that a folder scan could not read because the device stopped answering.
  ///
  /// In en, this message translates to:
  /// **'stalled (device unresponsive)'**
  String get scanProblemStalled;

  /// Reason in the orphaned XMP dialog when the folder is empty.
  ///
  /// In en, this message translates to:
  /// **'No files to check. Make sure the drive is connected.'**
  String get scanProblemEmpty;

  /// Linux error when the gio command is missing. Keep the package names.
  ///
  /// In en, this message translates to:
  /// **'`gio` was not found — install glib2 (gvfs) to enable Move to Trash.'**
  String get trashErrorGioMissing;

  /// Error when the OS tool that moves files to the Trash cannot be started.
  ///
  /// In en, this message translates to:
  /// **'Could not run {tool}: {error}'**
  String trashErrorToolFailed(String tool, String error);

  /// Delivery error: no connection to the server.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to {address} — {error}'**
  String deliveryErrorConnect(String address, String error);

  /// Delivery error: the encrypted connection could not be set up.
  ///
  /// In en, this message translates to:
  /// **'TLS handshake with {host} failed — {error}'**
  String deliveryErrorTls(String host, String error);

  /// Delivery error: wrong username, password or key.
  ///
  /// In en, this message translates to:
  /// **'{host} refused the login'**
  String deliveryErrorLogin(String host);

  /// Delivery error: the server refused a protocol command.
  ///
  /// In en, this message translates to:
  /// **'{host} refused {step}'**
  String deliveryErrorRefused(String host, String step);

  /// Delivery error: the remote folder could not be created.
  ///
  /// In en, this message translates to:
  /// **'Could not create “{folder}” on {host}'**
  String deliveryErrorCreateFolder(String folder, String host);

  /// Delivery error: one file could not be uploaded.
  ///
  /// In en, this message translates to:
  /// **'Upload of “{file}” to {host} failed — {error}'**
  String deliveryErrorUpload(String file, String host, String error);

  /// Delivery error: the private key file could not be read.
  ///
  /// In en, this message translates to:
  /// **'Could not read the key “{path}” — {error}'**
  String deliveryErrorKeyFile(String path, String error);

  /// Delivery error: the server closed the connection or it broke.
  ///
  /// In en, this message translates to:
  /// **'Lost the connection to {host}'**
  String deliveryErrorConnectionLost(String host);

  /// Delivery error: the server did not reply within the timeout.
  ///
  /// In en, this message translates to:
  /// **'{host} did not answer in time'**
  String deliveryErrorTimeout(String host);

  /// Title of the approval dialog when an AI assistant wants to export.
  ///
  /// In en, this message translates to:
  /// **'Export photos?'**
  String get approvalExportTitle;

  /// Title of the approval dialog when an AI assistant wants to move photos.
  ///
  /// In en, this message translates to:
  /// **'Move photos?'**
  String get approvalMoveTitle;

  /// Title of the approval dialog when an AI assistant wants to copy photos.
  ///
  /// In en, this message translates to:
  /// **'Copy photos?'**
  String get approvalCopyTitle;

  /// Title of the approval dialog when an AI assistant wants to upload.
  ///
  /// In en, this message translates to:
  /// **'Upload to ContactSheet?'**
  String get approvalUploadTitle;

  /// Approval dialog line: source folder and photo count.
  ///
  /// In en, this message translates to:
  /// **'From: {folder}, {count} photo(s)'**
  String approvalFrom(String folder, int count);

  /// Approval dialog line: source folder and photo count, sidecars included.
  ///
  /// In en, this message translates to:
  /// **'From: {folder}, {count} photo(s) with sidecars'**
  String approvalFromWithSidecars(String folder, int count);

  /// Approval dialog line: destination folder or gallery.
  ///
  /// In en, this message translates to:
  /// **'To: {destination}'**
  String approvalTo(String destination);

  /// Approval dialog line: export settings at the original resolution.
  ///
  /// In en, this message translates to:
  /// **'As: {format}, original size, quality {quality}'**
  String approvalExportAsOriginalSize(String format, int quality);

  /// Approval dialog line: export settings with a long-edge limit.
  ///
  /// In en, this message translates to:
  /// **'As: {format}, {pixels} px long edge, quality {quality}'**
  String approvalExportAsLongEdge(String format, int pixels, int quality);

  /// Approval dialog line: existing files the export overwrites.
  ///
  /// In en, this message translates to:
  /// **'Replaces {count} file(s) there: {names}'**
  String approvalReplacesFiles(int count, String names);

  /// Approval dialog line: a move removes the originals from this folder.
  ///
  /// In en, this message translates to:
  /// **'The originals leave {folder}.'**
  String approvalOriginalsLeave(String folder);

  /// Confirm button of the approval dialog for an upload.
  ///
  /// In en, this message translates to:
  /// **'Upload {count}'**
  String approvalUploadButton(int count);

  /// Approval dialog line: galleries that will be created.
  ///
  /// In en, this message translates to:
  /// **'New: {path}'**
  String approvalNewGalleries(String path);

  /// Approval dialog line: galleries that will be created, in ContactSheet Review mode.
  ///
  /// In en, this message translates to:
  /// **'New: {path} (Review)'**
  String approvalNewGalleriesReview(String path);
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
