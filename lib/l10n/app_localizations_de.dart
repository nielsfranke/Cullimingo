// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Cullimingo';

  @override
  String get windowMinimize => 'Minimieren';

  @override
  String get windowMaximize => 'Maximieren';

  @override
  String get windowRestore => 'Wiederherstellen';

  @override
  String get windowClose => 'Fenster schließen';

  @override
  String get settingsSystemTitleBar =>
      'Nach dem Neustart die Titelleiste des Systems verwenden';

  @override
  String get commonCancel => 'Abbrechen';

  @override
  String get commonApply => 'Anwenden';

  @override
  String get commonOk => 'OK';

  @override
  String get commonClose => 'Schließen';

  @override
  String get commonChooseEllipsis => 'Wählen…';

  @override
  String get commonRemove => 'Entfernen';

  @override
  String get commonAdd => 'Hinzufügen';

  @override
  String get filePickerApplications => 'Programme';

  @override
  String get filePickerPrograms => 'Programme';

  @override
  String get promptNameDefaultHint => 'Name des Kunden oder Auftrags';

  @override
  String get discardChangesTitle => 'Änderungen verwerfen?';

  @override
  String get discardChangesBody =>
      'Deine Änderungen sind noch nicht gespeichert.';

  @override
  String get discardChangesDiscard => 'Verwerfen';

  @override
  String get discardChangesKeepEditing => 'Weiter bearbeiten';

  @override
  String get copyFilePathTooltip => 'Dateipfad kopieren';

  @override
  String get colorLabelNone => 'Keine';

  @override
  String get colorLabelRed => 'Rot';

  @override
  String get colorLabelYellow => 'Gelb';

  @override
  String get colorLabelGreen => 'Grün';

  @override
  String get colorLabelBlue => 'Blau';

  @override
  String get colorLabelPurple => 'Lila';

  @override
  String get filmstripPositionBottom => 'Unten';

  @override
  String get filmstripPositionLeft => 'Links';

  @override
  String get filmstripPositionRight => 'Rechts';

  @override
  String get perfPresetLeanLabel => 'Sparsam';

  @override
  String get perfPresetLeanBlurb =>
      'Braucht weniger Speicher, Miniaturen weniger scharf';

  @override
  String get perfPresetBalancedLabel => 'Ausgewogen';

  @override
  String get perfPresetBalancedBlurb =>
      'Scharfe Miniaturen, Speicher passend zum RAM';

  @override
  String get perfPresetMaxLabel => 'Maximal';

  @override
  String get perfPresetMaxBlurb =>
      'Hält am meisten im Speicher, scrollt am schnellsten zurück';

  @override
  String get perfPresetRecommended => 'Empfohlen';

  @override
  String perfPresetDetails(String blurb, int thumbPx, int ramMb) {
    return '$blurb  ·  $thumbPx px · $ramMb MB';
  }

  @override
  String get updateFailureNetwork =>
      'Das Update konnte nicht geladen werden. Prüfe die Verbindung.';

  @override
  String get updateFailureManifest =>
      'Diese Version enthält keine Update-Informationen.';

  @override
  String get updateFailureNoPackage =>
      'Für diese Installation gibt es kein Update-Paket.';

  @override
  String get updateFailureSignature =>
      'Die Signatur des Updates ist ungültig. Es wurde nicht installiert.';

  @override
  String get updateFailureDisk =>
      'Das Update konnte nicht gespeichert werden. Ist die Festplatte voll?';

  @override
  String get updateFailurePermission =>
      'Cullimingo darf sich in seinem Ordner nicht selbst ersetzen.';

  @override
  String get destCheckNotResponding =>
      'Das Ziel antwortet nicht (Laufwerk getrennt oder Netzlaufwerk hängt?).';

  @override
  String destCheckDriveDisconnectedRechoose(
    String folderName,
    String mountPoint,
  ) {
    return '$folderName: Das Laufwerk ist nicht verbunden (erwartet unter $mountPoint). Verbinde es, oder wähle den Ordner neu, falls er verschoben wurde.';
  }

  @override
  String destCheckDriveDisconnectedRetry(String folderName, String mountPoint) {
    return '$folderName: Das Laufwerk ist nicht verbunden (erwartet unter $mountPoint). Verbinde es und versuche es noch einmal.';
  }

  @override
  String destCheckFolderNotFound(String folderName, String fullPath) {
    return '$folderName: Ordner nicht gefunden ($fullPath). Ist das Laufwerk verbunden?';
  }

  @override
  String destCheckNotEnoughSpace(
    String mountPoint,
    String needed,
    String available,
  ) {
    return 'Zu wenig Platz auf $mountPoint: $needed nötig, $available frei.';
  }

  @override
  String get logsScreenTitle => 'Cullimingo-Protokoll';

  @override
  String get aboutLegalese => 'Open Source · github.com/nielsfranke/Cullimingo';

  @override
  String get aboutDescription =>
      'Eine schnelle App zum Sichten von Fotos, für alle Systeme. Importieren, sichten, filtern, exportieren, übergeben: Tempo steht an erster Stelle.';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsTabGeneral => 'Allgemein';

  @override
  String get settingsTabMetadata => 'Metadaten';

  @override
  String get settingsTabDelivery => 'Lieferung';

  @override
  String get settingsTabAi => 'KI-Zugriff';

  @override
  String get settingsTabAbout => 'Über';

  @override
  String get settingsSectionPerformance => 'Leistung';

  @override
  String get settingsPerformanceRestartNote =>
      'Gilt ab dem nächsten Start von Cullimingo.';

  @override
  String get settingsSectionInterface => 'Oberfläche';

  @override
  String get settingsLanguageLabel => 'Sprache';

  @override
  String get settingsLanguageSystem => 'System';

  @override
  String get settingsTheme => 'Design';

  @override
  String get themeDark => 'Dunkel';

  @override
  String get themeLight => 'Hell';

  @override
  String get themeSystem => 'System';

  @override
  String get settingsPhotoBackground => 'Fotohintergrund';

  @override
  String get photoBackgroundStandard => 'Standard';

  @override
  String get photoBackgroundBlack => 'Schwarz';

  @override
  String get photoBackgroundDarkGrey => 'Dunkelgrau';

  @override
  String get photoBackgroundMiddleGrey => 'Mittelgrau (50 %)';

  @override
  String get photoBackgroundLightGrey => 'Hellgrau';

  @override
  String get photoBackgroundWhite => 'Weiß';

  @override
  String get settingsDefaultSort => 'Standardsortierung für neue Tabs';

  @override
  String get settingsShowTooltips => 'Tooltips für Schaltflächen zeigen';

  @override
  String get settingsAutoAdvance =>
      'Nach Bewertung oder Flagge automatisch zum nächsten Foto';

  @override
  String get settingsMarkConfirmation =>
      'Beim Markieren kurz eine Bestätigung über der Lupe zeigen';

  @override
  String get settingsLoupeFilmstripPosition =>
      'Position des Filmstreifens in der Lupe';

  @override
  String get settingsSectionRawJpegPairs => 'RAW+JPEG-Paare';

  @override
  String get settingsPropagateMarksToPair =>
      'Bewertungen, Flaggen und Farben auf beide Dateien eines Paars anwenden';

  @override
  String get settingsSectionJpegMetadata => 'JPEG-Metadaten';

  @override
  String get settingsEmbedXmpInJpeg =>
      'Bewertungen, Farbmarkierungen und Stichwörter auch in JPEG-Dateien schreiben (für Lightroom Classic)';

  @override
  String get settingsEmbedXmpInJpegNote =>
      'Lightroom Classic ignoriert .xmp-Sidecars bei JPEGs. Ist die Option an, aktualisiert Cullimingo auch das XMP in jedem JPEG, das du markierst. Die Bilddaten werden nie neu komprimiert, und das Sidecar wird weiterhin geschrieben.';

  @override
  String get settingsSectionDarktable => 'darktable';

  @override
  String get settingsDarktableSidecars =>
      'Sidecars so schreiben, wie darktable sie liest';

  @override
  String get settingsDarktableSidecarsNote =>
      'Markierungen landen in IMG_0001.CR2.xmp statt in IMG_0001.xmp, abgelehnte Fotos erhalten die Bewertung -1 und Farbmarkierungen werden zu darktable-Farbmarkierungen. darktable liest Sidecars beim Import eines Ordners: Sichte also zuerst und importiere danach (oder schalte in darktable die Suche nach aktualisierten XMP-Dateien beim Start ein). Lightroom und Capture One sehen neue Markierungen an RAW-Dateien dann nicht mehr.';

  @override
  String get settingsSectionExposureBrackets => 'Belichtungsreihen';

  @override
  String get settingsPropagateMarksToStack =>
      'Bewertungen, Flaggen und Farben auf die ganze Belichtungsreihe anwenden';

  @override
  String get settingsAutoExpandBrackets =>
      'Übernommene Kundenauswahl (Suchen / ContactSheet) automatisch auf ganze Belichtungsreihen erweitern';

  @override
  String get settingsSectionIngest => 'Import';

  @override
  String get settingsAutoOpenImportOnCard =>
      'Import automatisch öffnen, wenn eine Speicherkarte eingelegt wird';

  @override
  String get settingsSectionStartup => 'Start';

  @override
  String get settingsReopenLastFolders =>
      'Letzte Ordner beim Start wieder öffnen';

  @override
  String get settingsCheckForUpdates => 'Beim Start nach Updates suchen';

  @override
  String get settingsSectionCache => 'Cache';

  @override
  String get settingsClearCache => 'Miniaturen-Cache leeren';

  @override
  String get settingsCacheCleared => 'Miniaturen-Cache geleert';

  @override
  String get settingsSectionMetadataTemplates => 'Metadatenvorlagen';

  @override
  String settingsMetadataTemplatesNote(String exampleVars) {
    return 'Bildunterschrift, Bildnachweis, Ort… zum Eintragen in Fotos, gespeichert als benannte Vorlagen, die du je Kunde oder Auftrag wechselst. Möglich sind Variablen wie $exampleVars… und =code=-Ersetzungen. Die aktive Vorlage wendest du mit dem Menü ⋮, mit T oder automatisch beim Import an.';
  }

  @override
  String get settingsNoSavedTemplates => 'Keine Vorlagen gespeichert';

  @override
  String get settingsNewTemplate => 'Neue Vorlage';

  @override
  String get settingsRenameTemplate => 'Vorlage umbenennen';

  @override
  String get settingsDeleteTemplate => 'Vorlage löschen';

  @override
  String get settingsSetUpTemplate => 'Vorlage einrichten…';

  @override
  String settingsEditTemplateWithCount(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Felder',
      one: 'Feld',
    );
    return '„$name“ bearbeiten ($count $_temp0)…';
  }

  @override
  String get settingsCodeReplacements => 'Code-Ersetzungen…';

  @override
  String settingsCodeReplacementsCount(int count) {
    return 'Code-Ersetzungen ($count)…';
  }

  @override
  String get settingsHotCodes => 'Hot Codes…';

  @override
  String settingsHotCodesCount(int count) {
    return 'Hot Codes ($count)…';
  }

  @override
  String get settingsApplyTemplateOnIngest =>
      'Beim Import auf die Fotos anwenden';

  @override
  String get settingsSectionContactSheet => 'ContactSheet';

  @override
  String get settingsContactSheetUrlHint => 'https://contactsheet.example.com';

  @override
  String get settingsContactSheetTokenHint => 'Zugriffstoken (cs_pat_…)';

  @override
  String get settingsSectionSendToEditors => 'An Editoren senden';

  @override
  String settingsSendToEditorsNote(String shortcut) {
    return 'Übergib die ausgewählten Fotos per Rechtsklick an eine andere App. Den ersten Editor erreichst du mit $shortcut.';
  }

  @override
  String get settingsAddEditor => 'Editor hinzufügen…';

  @override
  String get settingsEnterEditorCommand => 'Befehl eingeben…';

  @override
  String get editorCommandTitle => 'Editor-Befehl';

  @override
  String get editorCommandNameHint => 'Name im Menü (optional)';

  @override
  String get editorCommandNote =>
      'Die Pfade der ausgewählten Fotos werden automatisch am Ende angehängt oder dort eingesetzt, wo %f steht. Setz Pfade mit Leerzeichen in gerade Anführungszeichen (\"). Kürzel wie ~ und Umgebungsvariablen funktionieren hier nicht.';

  @override
  String get editorCommandEmpty => 'Gib einen Befehl ein.';

  @override
  String get editorCommandOpenQuote =>
      'Ein Anführungszeichen ist nicht geschlossen.';

  @override
  String get editorCommandBatchFile =>
      'Batch-Dateien (.bat, .cmd) gehen hier nicht. Gib das Programm selbst an.';

  @override
  String get editorCommandTwoPlaceholders => 'Verwende %f oder %F nur einmal.';

  @override
  String get editorCommandDuplicate =>
      'Dieser Befehl steht schon in der Liste.';

  @override
  String get settingsAddStoreApp => 'Store-App hinzufügen…';

  @override
  String get settingsAddStoreAppTitle => 'Store-App hinzufügen';

  @override
  String get settingsNoStoreAppsFound =>
      'Keine Store-Apps mit Befehlszeilen-Alias gefunden.';

  @override
  String get settingsSectionDeliveryServers => 'Server für die Lieferung';

  @override
  String get settingsDeliveryServersNote =>
      'FTP-, FTPS- und SFTP-Ziele, zu denen der Export hochladen kann (Lieferung an Agenturen). Passwörter liegen im Schlüsselbund des Systems, nicht in der Einstellungsdatei.';

  @override
  String get settingsEditServer => 'Server bearbeiten';

  @override
  String get settingsRemoveServer => 'Server entfernen';

  @override
  String get settingsAddServer => 'Server hinzufügen…';

  @override
  String settingsVersionLine(String version) {
    return 'Cullimingo · Version $version';
  }

  @override
  String get settingsViewLogs => 'Protokoll ansehen';

  @override
  String get settingsShowLogFile => 'Protokolldatei zeigen';

  @override
  String get settingsAboutAndLicenses => 'Über & Lizenzen';

  @override
  String get mcpSectionTitle => 'KI-Zugriff (MCP)';

  @override
  String get mcpSectionDescription =>
      'Lässt einen KI-Assistenten auf diesem Computer (Claude Code, Codex, …) Cullimingo über MCP bedienen: Ordner öffnen, Fotos auflisten, auswählen und markieren sowie an ContactSheet senden oder von dort holen. Nur von diesem Computer aus erreichbar und nur mit dem Schlüssel unten. Vor jedem Hochladen wirst du hier gefragt.';

  @override
  String get mcpEnableCheckbox => 'KI-Assistenten dürfen Cullimingo steuern';

  @override
  String get mcpPortLabel => 'Port';

  @override
  String mcpStatusListening(String url) {
    return 'Erreichbar unter $url';
  }

  @override
  String get mcpStatusStarting => 'Startet…';

  @override
  String mcpPortInUse(int port) {
    return 'Port $port ist belegt. Ist noch ein Cullimingo-Fenster offen? Wähle einen anderen Port.';
  }

  @override
  String get mcpCopyClaudeCodeCommand => 'Claude-Code-Befehl kopieren';

  @override
  String get mcpCopyJsonConfig => 'JSON-Konfiguration kopieren';

  @override
  String get mcpNewKey => 'Neuer Schlüssel';

  @override
  String get mcpCopiedClaudeCode =>
      'Claude-Code-Befehl kopiert. Er enthält den Schlüssel, gib ihn nicht weiter.';

  @override
  String get mcpCopiedJsonConfig =>
      'JSON-Konfiguration kopiert. Sie enthält den Schlüssel, gib sie nicht weiter.';

  @override
  String get mcpNewKeyNote =>
      'Neuer Schlüssel: Verbundene Assistenten funktionieren erst wieder, wenn du die Einrichtung neu kopierst.';

  @override
  String get approvalIntro =>
      'Ein mit Cullimingo verbundener KI-Assistent bittet um Folgendes:';

  @override
  String approvalTimeoutNote(int seconds) {
    return 'Wird nach $seconds s automatisch abgelehnt.';
  }

  @override
  String get approvalDecline => 'Ablehnen';

  @override
  String get commonDelete => 'Löschen';

  @override
  String get commonSave => 'Speichern';

  @override
  String get commonDone => 'Fertig';

  @override
  String get commonDismiss => 'Ausblenden';

  @override
  String get commonOpen => 'Öffnen';

  @override
  String get commonImport => 'Importieren';

  @override
  String get commonFind => 'Suchen';

  @override
  String get commonGotIt => 'Verstanden';

  @override
  String get revealInFinder => 'Im Finder zeigen';

  @override
  String get showInExplorer => 'Im Explorer zeigen';

  @override
  String get showInFileManager => 'Im Dateimanager zeigen';

  @override
  String get sortCaptureTime => 'Aufnahmezeit';

  @override
  String get sortModificationTime => 'Änderungszeit';

  @override
  String get sortFilename => 'Dateiname';

  @override
  String get sortRating => 'Bewertung';

  @override
  String get sortColorClass => 'Farbmarkierung';

  @override
  String get sortCamera => 'Kamera';

  @override
  String get sortLens => 'Objektiv';

  @override
  String get sortWidth => 'Breite';

  @override
  String get sortHeight => 'Höhe';

  @override
  String get sortByTooltip => 'Sortieren nach';

  @override
  String get sortAscendingTooltip => 'Aufsteigend';

  @override
  String get sortDescendingTooltip => 'Absteigend';

  @override
  String get topBarLibrary => 'Bibliothek';

  @override
  String topBarPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return '$count $_temp0';
  }

  @override
  String topBarFindByFilenameTooltip(String shortcut) {
    return 'Nach Dateinamen suchen ($shortcut)';
  }

  @override
  String get topBarHideInfoTooltip => 'Info ausblenden (I)';

  @override
  String get topBarShowInfoTooltip => 'Info einblenden (I)';

  @override
  String get topBarSubfoldersIncludedTooltip =>
      'Ordner öffnen: mit Unterordnern';

  @override
  String get topBarSubfoldersTopOnlyTooltip =>
      'Ordner öffnen: nur oberste Ebene';

  @override
  String get topBarOpenFolder => 'Ordner öffnen';

  @override
  String topBarOpenFolderTooltip(String shortcut) {
    return 'Ordner öffnen ($shortcut)';
  }

  @override
  String get topBarShortcutsTooltip => 'Tastenkürzel (?)';

  @override
  String get topBarMoreTooltip => 'Mehr';

  @override
  String get moreCompareSelected => 'Auswahl vergleichen (C)';

  @override
  String get moreExpandBrackets => 'Auswahl auf Belichtungsreihe erweitern (G)';

  @override
  String get moreApplyMarksToBracket =>
      'Markierungen auf ganze Belichtungsreihe anwenden';

  @override
  String get moreApplyMarksToPair => 'Markierungen auf RAW+JPEG-Paar anwenden';

  @override
  String get moreFindSimilar => 'Ähnliche Fotos finden';

  @override
  String get moreClearSimilar => 'Ähnlichkeitsgruppen aufheben';

  @override
  String get moreEditKeywords => 'Stichwörter bearbeiten (K)';

  @override
  String get moreEditMetadata => 'Metadaten bearbeiten (M)';

  @override
  String get moreApplyTemplate => 'Metadatenvorlage anwenden (T)';

  @override
  String get moreFillLocationFromGps => 'Ort aus GPS eintragen';

  @override
  String get moreImportSelectionList => 'Auswahlliste importieren…';

  @override
  String get moreContactSheet => 'ContactSheet…';

  @override
  String moreRefreshFolder(String shortcut) {
    return 'Ordner aktualisieren ($shortcut)';
  }

  @override
  String get moreResyncSidecars => 'Sidecars neu einlesen';

  @override
  String get moreFindOrphanedXmps => 'Verwaiste XMP-Dateien suchen…';

  @override
  String get moreWriteMarksIntoJpegs =>
      'Markierungen in JPEG-Dateien schreiben…';

  @override
  String moreDeleteRejected(String shortcut) {
    return 'Abgelehnte Fotos löschen… ($shortcut)';
  }

  @override
  String get syncIndicatorTooltip => 'Schreibt Markierungen in XMP-Sidecars';

  @override
  String syncIndicatorText(int count) {
    return 'Schreibt $count…';
  }

  @override
  String get savedSelectionsTooltip => 'Gespeicherte Auswahlen';

  @override
  String get savedSelectionsSaveCurrent => 'Aktuelle Auswahl speichern…';

  @override
  String get tabBarOpenAnotherTooltip => 'Weiteren Ordner öffnen';

  @override
  String get tabBarOpenOrRecentTooltip => 'Ordner öffnen / zuletzt geöffnet';

  @override
  String get tabBarOpenFolderEllipsis => 'Ordner öffnen…';

  @override
  String get emptyTagline =>
      'Öffne einen Ordner mit RAWs oder JPEGs und leg los';

  @override
  String emptyVersion(String version) {
    return 'Version $version';
  }

  @override
  String get noMatchesMessage => 'Kein Foto passt zum aktuellen Filter';

  @override
  String get noMatchesClearFilters => 'Filter zurücksetzen';

  @override
  String statusBarTotalPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos',
      one: '1 Foto',
    );
    return '$_temp0';
  }

  @override
  String statusBarFilteredOfTotal(int filtered, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return '$filtered von $total $_temp0';
  }

  @override
  String statusBarSelected(int count) {
    return '$count ausgewählt';
  }

  @override
  String statusBarSelectedHidden(int count, int hidden) {
    return '$count ausgewählt ($hidden durch Filter verborgen)';
  }

  @override
  String statusBarSelectedBatch(int count) {
    return '$count ausgewählt · Esc hebt auf';
  }

  @override
  String statusBarSelectedBatchHidden(int count, int hidden) {
    return '$count ausgewählt ($hidden durch Filter verborgen) · Esc hebt auf';
  }

  @override
  String statusBarExportSelected(int count) {
    return 'Auswahl exportieren ($count)';
  }

  @override
  String statusBarExportPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos exportieren',
      one: '1 Foto exportieren',
    );
    return '$_temp0';
  }

  @override
  String statusBarExportTooltip(String shortcut) {
    return 'Exportieren ($shortcut)';
  }

  @override
  String get jobVerbExporting => 'Export';

  @override
  String get jobVerbUploading => 'Hochladen';

  @override
  String get jobVerbPreparing => 'Vorbereiten';

  @override
  String get jobVerbRendering => 'Rendern';

  @override
  String get jobVerbPulling => 'Holen';

  @override
  String get jobVerbApplying => 'Anwenden';

  @override
  String get jobVerbFindingSimilar => 'Ähnliche suchen';

  @override
  String get jobVerbCopying => 'Kopieren';

  @override
  String get jobVerbMoving => 'Verschieben';

  @override
  String jobProgressLabel(String verb, int done, int total) {
    return '$verb: $done von $total…';
  }

  @override
  String get cullToolbarKeywordsTooltip => 'Stichwörter (K)';

  @override
  String cullToolbarKeywordsListTooltip(String keywords) {
    return 'Stichwörter: $keywords';
  }

  @override
  String get cullToolbarRotateLeft => 'Nach links drehen';

  @override
  String get cullToolbarRotateRight => 'Nach rechts drehen';

  @override
  String cullToolbarRateN(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: 'Sterne',
      one: 'Stern',
    );
    return '$stars $_temp0';
  }

  @override
  String get cullToolbarPick => 'Pick';

  @override
  String get cullToolbarPickShortcut => 'Pick (P)';

  @override
  String get cullToolbarReject => 'Abgelehnt';

  @override
  String get cullToolbarRejectShortcut => 'Abgelehnt (X)';

  @override
  String cullToolbarColorWithKey(String color, String key) {
    return '$color ($key)';
  }

  @override
  String get photoCellXmpConflictTooltip =>
      'Sidecar wurde außerhalb von Cullimingo geändert (die neuere Fassung gilt)';

  @override
  String get photoCellCroppedTooltip =>
      'In Lightroom / Camera Raw zugeschnitten';

  @override
  String get photoCellEditMetadataTooltip => 'Metadaten bearbeiten';

  @override
  String contextMenuPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return '$count $_temp0';
  }

  @override
  String get contextMenuEditMetadata => 'Metadaten bearbeiten…';

  @override
  String get contextMenuEditKeywords => 'Stichwörter bearbeiten…';

  @override
  String get contextMenuApplyTemplate => 'Metadatenvorlage anwenden';

  @override
  String get contextMenuExpandBrackets =>
      'Auswahl auf Belichtungsreihe erweitern';

  @override
  String get contextMenuApplyMarksToBracket =>
      'Markierungen auf Belichtungsreihe anwenden';

  @override
  String get contextMenuStackAsBracket => 'Als Belichtungsreihe stapeln';

  @override
  String get contextMenuRemoveFromBracket => 'Aus Belichtungsreihe entfernen';

  @override
  String get contextMenuRename => 'Umbenennen…';

  @override
  String get contextMenuCopyToFolder => 'In Ordner kopieren…';

  @override
  String get contextMenuMoveToFolder => 'In Ordner verschieben…';

  @override
  String get contextMenuExport => 'Exportieren…';

  @override
  String get contextMenuSendToContactSheet => 'An ContactSheet senden…';

  @override
  String get contextMenuPullFromContactSheet =>
      'Markierungen von ContactSheet holen…';

  @override
  String get contextMenuOpenInDefaultApp => 'In Standard-App öffnen';

  @override
  String contextMenuOpenInEditor(String editor) {
    return 'In $editor öffnen';
  }

  @override
  String get contextMenuDelete => 'Löschen…';

  @override
  String get loupeCantDisplayFile => 'Diese Datei lässt sich nicht anzeigen';

  @override
  String get loupeOpenInSystemPlayer => 'Im Player des Systems öffnen';

  @override
  String get loupeHideCropOutline => 'Zuschnittrahmen ausblenden';

  @override
  String get loupeShowCropOutline => 'Zuschnittrahmen einblenden';

  @override
  String get loupeCloseTooltip => 'Lupe schließen (Esc)';

  @override
  String get loupeHideFilmstrip => 'Filmstreifen ausblenden';

  @override
  String get loupeShowFilmstrip => 'Filmstreifen einblenden';

  @override
  String get loupeAnalysisOverlaysTooltip => 'Analyse-Overlays';

  @override
  String get loupeOverlayHistogram => 'Histogramm';

  @override
  String get loupeOverlayClipping => 'Beschneidungswarnung';

  @override
  String get loupeOverlayFocusPeaking => 'Fokus-Peaking';

  @override
  String get loupeZoomFit => 'Einpassen';

  @override
  String get loupeFlashNoRating => 'Keine Bewertung';

  @override
  String get loupeFlashRejected => 'Abgelehnt';

  @override
  String get loupeFlashFlagCleared => 'Flagge entfernt';

  @override
  String get loupeFlashColorCleared => 'Farbe entfernt';

  @override
  String compareTitle(int count) {
    return '$count Fotos vergleichen';
  }

  @override
  String get compareZoomLinkedTooltip =>
      'Zoom gilt für alle Bilder. Klicken, um einzeln zu zoomen';

  @override
  String get compareZoomSeparateTooltip =>
      'Zoom gilt für jedes Bild einzeln. Klicken, um zu verbinden';

  @override
  String get compareHints =>
      'Mausrad zoomt · Z Einpassen/100 % · Ziehen verschiebt · Pfeile wechseln Bild · Esc schließt';

  @override
  String get compareCloseTooltip => 'Vergleich schließen (Esc)';

  @override
  String get compareRemoveTileTooltip => 'Aus Vergleich entfernen';

  @override
  String get similarityStrictLabel => 'Streng';

  @override
  String get similarityStrictBlurb => 'Nur fast gleiche Fotos';

  @override
  String get similarityBalancedLabel => 'Ausgewogen';

  @override
  String get similarityBalancedBlurb => 'Gleiches Motiv / Serie';

  @override
  String get similarityLooseLabel => 'Locker';

  @override
  String get similarityLooseBlurb => 'Ähnliche Szenen';

  @override
  String get findSimilarSensitivityLabel => 'Empfindlichkeit';

  @override
  String get findSimilarConfirmButton => 'Ähnliche finden';

  @override
  String get deleteRejectsTitle => 'Abgelehnte Fotos löschen';

  @override
  String deleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos löschen',
      one: 'Foto löschen',
    );
    return '$_temp0';
  }

  @override
  String deleteRejectsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count abgelehnte Fotos in den Papierkorb legen?\n\nDu kannst die Originale und ihre Haupt-XMP-Dateien aus dem Papierkorb zurückholen.',
      one:
          '1 abgelehntes Foto in den Papierkorb legen?\n\nDu kannst das Original und seine Haupt-XMP-Datei aus dem Papierkorb zurückholen.',
    );
    return '$_temp0';
  }

  @override
  String deleteSelectedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Fotos in den Papierkorb legen?\n\nDu kannst die Originale und ihre Haupt-XMP-Dateien aus dem Papierkorb zurückholen.',
      one:
          '1 Foto in den Papierkorb legen?\n\nDu kannst das Original und seine Haupt-XMP-Datei aus dem Papierkorb zurückholen.',
    );
    return '$_temp0';
  }

  @override
  String deleteDarktableDuplicatesWarning(int duplicates) {
    String _temp0 = intl.Intl.pluralLogic(
      duplicates,
      locale: localeName,
      other:
          'Ohne das Original sind alle seine darktable-Versionen betroffen ($duplicates Duplikate). Die nummerierten XMP-Dateien bleiben im Ordner. Ein einzelnes Duplikat entfernst du in darktable.',
      one:
          'Ohne das Original sind alle seine darktable-Versionen betroffen (1 Duplikat). Die nummerierten XMP-Dateien bleiben im Ordner. Ein einzelnes Duplikat entfernst du in darktable.',
    );
    return '$_temp0';
  }

  @override
  String get deleteMoveToTrashButton => 'In den Papierkorb';

  @override
  String get trashUnavailableTitle => 'Papierkorb nicht verfügbar';

  @override
  String trashUnavailableDefaultReason(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Fotos konnten nicht in den Papierkorb gelegt werden. Vielleicht sind die Dateien in einer anderen App offen, oder das Laufwerk bzw. Netzlaufwerk hat keinen Papierkorb.',
      one:
          '1 Foto konnte nicht in den Papierkorb gelegt werden. Vielleicht ist die Datei in einer anderen App offen, oder das Laufwerk bzw. Netzlaufwerk hat keinen Papierkorb.',
    );
    return '$_temp0';
  }

  @override
  String trashUnavailableFallbackOffer(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Stattdessen in den Ordner „$folder“ neben den Fotos verschieben? Es wird nichts gelöscht: Cullimingo überspringt diesen Ordner, und du kannst ihn jederzeit leeren oder Fotos zurücklegen.',
      one:
          'Stattdessen in den Ordner „$folder“ neben dem Foto verschieben? Es wird nichts gelöscht: Cullimingo überspringt diesen Ordner, und du kannst ihn jederzeit leeren oder Fotos zurücklegen.',
    );
    return '$_temp0';
  }

  @override
  String get trashUnavailableDeletePermanentlyEllipsis => 'Endgültig löschen…';

  @override
  String trashUnavailableMoveToFolder(String folder) {
    return 'In $folder verschieben';
  }

  @override
  String deletePermanentlyTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos endgültig löschen?',
      one: '1 Foto endgültig löschen?',
    );
    return '$_temp0';
  }

  @override
  String deletePermanentlyBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Die Fotos und ihre .xmp-Sidecars werden sofort gelöscht. Das lässt sich nicht rückgängig machen.',
      one:
          'Das Foto und sein .xmp-Sidecar werden sofort gelöscht. Das lässt sich nicht rückgängig machen.',
    );
    return '$_temp0';
  }

  @override
  String get deletePermanentlyButton => 'Endgültig löschen';

  @override
  String get orphanXmpTitle => 'Verwaiste XMP-Dateien';

  @override
  String get orphanXmpScopeRecursive => 'Ordner und Unterordner';

  @override
  String get orphanXmpScopeTopOnly => 'Nur dieser Ordner';

  @override
  String get orphanXmpScanIncomplete =>
      'Suche unvollständig. Es werden keine Ergebnisse gezeigt.';

  @override
  String orphanXmpResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien haben kein passendes Foto in ihrem Ordner.',
      one: '1 Datei hat kein passendes Foto in ihrem Ordner.',
      zero: 'Keine verwaisten XMP-Dateien gefunden.',
    );
    return '$_temp0';
  }

  @override
  String get orphanXmpHintMoved =>
      'Vielleicht wurde das Foto verschoben, umbenannt oder in den Papierkorb gelegt. Sieh auch im Ordner _Rejected nach.';

  @override
  String get orphanXmpMethodNote =>
      'Geprüft werden Sidecars wie IMG.CR2.xmp und IMG_01.CR2.xmp. Einfache IMG.xmp-Dateien werden übersprungen. Es wird nichts geändert.';

  @override
  String get orphanXmpCouldNotCheck =>
      'Der Ordner konnte nicht geprüft werden. Versuche es noch einmal.';

  @override
  String get orphanXmpChecking => 'XMP-Dateien werden geprüft…';

  @override
  String orphanXmpNoMatchOne(String filename) {
    return '$filename fehlt';
  }

  @override
  String orphanXmpNoMatchTwo(String filename, String originalFilename) {
    return '$filename und $originalFilename fehlen';
  }

  @override
  String get shortcutGroupRateFlagLabel => 'Bewerten, Flagge & Farbe';

  @override
  String get shortcutGroupViewSelect => 'Ansicht & Auswahl';

  @override
  String get shortcutGroupLoupeOverlays => 'Overlays in der Lupe';

  @override
  String get shortcutGroupNavigationApp => 'Navigation & App';

  @override
  String get shortcutActionClearRating => 'Bewertung entfernen';

  @override
  String get shortcutActionColorRed => 'Farbe: Rot';

  @override
  String get shortcutActionColorYellow => 'Farbe: Gelb';

  @override
  String get shortcutActionColorGreen => 'Farbe: Grün';

  @override
  String get shortcutActionColorBlue => 'Farbe: Blau';

  @override
  String get shortcutActionColorPurple => 'Farbe: Lila';

  @override
  String get shortcutActionSelect => 'Auswählen';

  @override
  String get shortcutActionLoupe => 'Lupe';

  @override
  String get shortcutActionCompare => 'Auswahl vergleichen';

  @override
  String get shortcutActionCompareBurst =>
      'Gruppe des aktiven Fotos vergleichen';

  @override
  String get shortcutActionInspector => 'Info-Bereich';

  @override
  String get shortcutActionKeywords => 'Stichwörter bearbeiten';

  @override
  String get shortcutActionZoomToggle => 'Lupenzoom: Einpassen / 100 %';

  @override
  String get shortcutActionToggleHistogram => 'Lupe: Histogramm';

  @override
  String get shortcutActionToggleClipping => 'Lupe: Beschneidungswarnung';

  @override
  String get shortcutActionToggleFocusPeaking => 'Lupe: Fokus-Peaking';

  @override
  String get shortcutActionZoomFit => 'Lupenzoom: Einpassen';

  @override
  String get shortcutActionZoom50 => 'Lupenzoom: 50 %';

  @override
  String get shortcutActionZoom100 => 'Lupenzoom: 100 %';

  @override
  String get shortcutActionZoom200 => 'Lupenzoom: 200 %';

  @override
  String get shortcutActionCycleFileType => 'Zeigen: alle / RAW / JPEG';

  @override
  String get shortcutActionShowRawOnly => 'Zeigen: nur RAW';

  @override
  String get shortcutActionShowJpegOnly => 'Zeigen: nur JPEG';

  @override
  String get shortcutActionCyclePhotoBackground => 'Fotohintergrund wechseln';

  @override
  String get shortcutActionStackBrackets =>
      'Belichtungsreihen stapeln (ein Foto je Reihe)';

  @override
  String get shortcutKeyCtrl => 'Strg';

  @override
  String get shortcutKeyShift => 'Umschalt';

  @override
  String get shortcutKeyEsc => 'Esc';

  @override
  String get byteUnit => 'B';

  @override
  String get shortcutKeySpace => 'Leertaste';

  @override
  String get shortcutKeyBackspace => 'Rücktaste';

  @override
  String get shortcutKeyDelete => 'Entf';

  @override
  String get shortcutKeyEnter => 'Enter';

  @override
  String get shortcutKeyTab => 'Tab';

  @override
  String get shortcutKeyHome => 'Pos1';

  @override
  String get shortcutKeyEnd => 'Ende';

  @override
  String get shortcutKeyPageUp => 'Bild auf';

  @override
  String get shortcutKeyPageDown => 'Bild ab';

  @override
  String get shortcutKeyDoubleClick => 'Doppelklick';

  @override
  String get shortcutKeyHomeEnd => 'Pos1 / Ende';

  @override
  String get shortcutKeyPageUpDown => 'Bild auf / ab';

  @override
  String get shortcutFixedMoveFocus => 'Fokus bewegen';

  @override
  String get shortcutFixedFirstLastPhoto => 'Erstes / letztes Foto';

  @override
  String get shortcutFixedPageUpDown => 'Eine Seite nach oben / unten';

  @override
  String get shortcutFixedDoubleClick => 'Lupe öffnen / Video abspielen';

  @override
  String get shortcutFixedEnterLoupe => 'Lupe (öffnet sie auch)';

  @override
  String get shortcutFixedPrevNextLoupe =>
      'Voriges / nächstes Foto in der Lupe';

  @override
  String get shortcutFixedEsc =>
      'Lupe / Vergleich schließen, Suche oder Dialog abbrechen';

  @override
  String get shortcutFixedNewTab => 'Neuer Tab';

  @override
  String get shortcutFixedCloseTab => 'Tab schließen';

  @override
  String get shortcutFixedSelectAll => 'Alle auswählen (gefilterte)';

  @override
  String get shortcutFixedRefreshFolder => 'Ordner aktualisieren';

  @override
  String get shortcutFixedFindByFilename => 'Nach Dateinamen suchen';

  @override
  String get shortcutFixedExport => 'Exportieren';

  @override
  String get shortcutFixedUndoMark => 'Markierung rückgängig machen';

  @override
  String get shortcutFixedRedoMark => 'Markierung wiederherstellen';

  @override
  String get shortcutFixedDeleteRejected => 'Abgelehnte Fotos löschen…';

  @override
  String get shortcutFixedMetadataSaveNext =>
      'Metadaten: speichern & nächstes Foto';

  @override
  String get shortcutFixedMetadataPrev => 'Metadaten: voriges Foto';

  @override
  String get shortcutFixedShowThisList => 'Diese Liste zeigen';

  @override
  String get shortcutsWelcomeTitle => 'Willkommen bei Cullimingo';

  @override
  String get shortcutsDialogTitle => 'Tastenkürzel';

  @override
  String get shortcutsCustomizeButton => 'Anpassen…';

  @override
  String get shortcutsWelcomeIntro =>
      'Gesichtet wird hier vor allem mit der Tastatur. Das Wichtigste für den Anfang:';

  @override
  String get shortcutsWelcomeMove => 'Zwischen Fotos wechseln';

  @override
  String get shortcutsWelcomeRate => '1 bis 5 Sterne vergeben';

  @override
  String get shortcutsWelcomePickReject => 'Pick / Abgelehnt';

  @override
  String get shortcutsWelcomeColors => 'Farbmarkierungen';

  @override
  String get shortcutsWelcomeSelect => 'Zur Auswahl hinzufügen';

  @override
  String get shortcutsWelcomeLoupe => 'Lupe öffnen';

  @override
  String get shortcutsWelcomeFooter =>
      'Mit ? siehst du jederzeit die ganze Liste. Über „Anpassen…“ belegst du die Tasten neu.';

  @override
  String get shortcutEditorTitle => 'Tastenkürzel anpassen';

  @override
  String shortcutEditorArmedPrompt(String action) {
    return 'Drücke eine Taste für „$action“ (Esc bricht ab)';
  }

  @override
  String shortcutEditorIntro(String modifier) {
    return 'Klicke auf eine Taste, um sie neu zu belegen. Pfeile, Pos1, Ende, Bild auf, Bild ab, Esc, Enter und die Kombinationen mit $modifier sind fest.';
  }

  @override
  String shortcutEditorReservedError(String key) {
    return '„$key“ ist für die Navigation reserviert und kann nicht belegt werden.';
  }

  @override
  String shortcutEditorConflictError(String key, String action) {
    return '„$key“ ist schon mit „$action“ belegt.';
  }

  @override
  String get shortcutEditorResetDefaults => 'Auf Standard zurücksetzen';

  @override
  String get shortcutEditorPressKey => 'Taste drücken…';

  @override
  String cullErrorPrefix(String error) {
    return 'Fehler: $error';
  }

  @override
  String noticeSidecarWriteError(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Markierungen gespeichert, aber das .xmp-Sidecar konnte nicht geschrieben werden. Prüfe, ob der Ordner beschreibbar ist.',
      one:
          '1 Markierung gespeichert, aber das .xmp-Sidecar konnte nicht geschrieben werden. Prüfe, ob der Ordner beschreibbar ist.',
    );
    return '$_temp0';
  }

  @override
  String noticeUpdateAvailable(String version) {
    return 'Cullimingo $version ist verfügbar.';
  }

  @override
  String get noticeInstallUpdate => 'Update installieren';

  @override
  String get noticeDownloadUpdate => 'Herunterladen';

  @override
  String get noticeWhatsNew => 'Was ist neu';

  @override
  String get noticeDownloadPage => 'Download-Seite';

  @override
  String noticeDownloadingUpdate(String version, int percent) {
    return 'Cullimingo $version wird geladen… $percent %';
  }

  @override
  String noticeUpdateReady(String version) {
    return 'Cullimingo $version ist bereit zur Installation.';
  }

  @override
  String get noticeRestartNow => 'Jetzt neu starten';

  @override
  String get noticeFolderUnavailable =>
      'Der Ordner ist nicht mehr verfügbar (ausgeworfen oder gelöscht)';

  @override
  String noticeCardDetected(String name) {
    return 'Karte „$name“ erkannt';
  }

  @override
  String noticeIngestTemplateStamped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'importierte Fotos',
      one: 'importiertes Foto',
    );
    return 'Metadatenvorlage auf $count $_temp0 angewendet';
  }

  @override
  String get noticeSidecarsUpToDate => 'Sidecars sind schon aktuell';

  @override
  String noticeSidecarsUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return '$count $_temp0 neu eingelesen';
  }

  @override
  String noticeSidecarsUpdatedWithConflicts(int count, int conflicts) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    String _temp1 = intl.Intl.pluralLogic(
      conflicts,
      locale: localeName,
      other: 'Konflikte',
      one: 'Konflikt',
    );
    return '$count $_temp0 neu eingelesen · $conflicts $_temp1';
  }

  @override
  String get noticeNoMarkedJpegs => 'Keine markierten JPEGs in diesem Ordner';

  @override
  String get embedJpegsDialogTitle => 'Markierungen in JPEG-Dateien schreiben';

  @override
  String embedJpegsDialogBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Bewertung, Farbmarkierung, Pick/Abgelehnt und Stichwörter in $count JPEG-Dateien schreiben, damit Lightroom Classic sie lesen kann?\n\nDas ändert die Originaldateien. Nur diese Felder werden aktualisiert: Die Bilddaten werden nicht neu komprimiert, andere Metadaten bleiben, wie sie sind. Die .xmp-Sidecars bleiben erhalten.',
      one:
          'Bewertung, Farbmarkierung, Pick/Abgelehnt und Stichwörter in 1 JPEG-Datei schreiben, damit Lightroom Classic sie lesen kann?\n\nDas ändert die Originaldatei. Nur diese Felder werden aktualisiert: Die Bilddaten werden nicht neu komprimiert, andere Metadaten bleiben, wie sie sind. Das .xmp-Sidecar bleibt erhalten.',
    );
    return '$_temp0';
  }

  @override
  String get embedJpegsConfirmButton => 'Markierungen schreiben';

  @override
  String noticeEmbeddedJpegs(int written) {
    String _temp0 = intl.Intl.pluralLogic(
      written,
      locale: localeName,
      other: 'JPEGs',
      one: 'JPEG',
    );
    return 'Markierungen in $written $_temp0 geschrieben';
  }

  @override
  String noticeUnchangedCount(int count) {
    return '$count unverändert';
  }

  @override
  String noticeFailedCount(int count) {
    return '$count fehlgeschlagen';
  }

  @override
  String get noticeNoMetadataTemplate =>
      'Keine Metadatenvorlage eingerichtet. Lege eine in den Einstellungen an';

  @override
  String get noticeSelectPhotosForTemplate =>
      'Wähle Fotos aus, auf die die Vorlage angewendet werden soll';

  @override
  String noticeAppliedTemplate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return 'Metadatenvorlage auf $count $_temp0 angewendet';
  }

  @override
  String get noticeGeocodeNoTargets =>
      'Wähle Fotos aus, um ihren Ort aus GPS einzutragen';

  @override
  String noticeGeocodeWithoutGps(int count) {
    return '$count ohne GPS';
  }

  @override
  String noticeGeocodeNoPlaceNearby(int count) {
    return '$count ohne Ort in der Nähe';
  }

  @override
  String noticeGeocodeNoneFilled(String details) {
    return 'Kein Ort eingetragen: $details';
  }

  @override
  String noticeGeocodeFilled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return 'Ort bei $count $_temp0 eingetragen';
  }

  @override
  String noticeSavedFoldersMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'gespeicherte Ordner sind',
      one: 'gespeicherter Ordner ist',
    );
    return '$count $_temp0 nicht mehr verfügbar';
  }

  @override
  String get noticeRefreshUnavailable =>
      'Aktualisieren nicht möglich: Der Ordner fehlt oder ist leer. Ist die Karte oder das Laufwerk verbunden? Es wurde nichts entfernt.';

  @override
  String noticeRefreshUnreadable(int added, int unreadable) {
    String _temp0 = intl.Intl.pluralLogic(
      added,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    String _temp1 = intl.Intl.pluralLogic(
      unreadable,
      locale: localeName,
      other: 'Elemente im Ordner sind',
      one: 'Element im Ordner ist',
    );
    return 'Aktualisiert: +$added $_temp0, aber $unreadable $_temp1 nicht lesbar. Es wurde nichts entfernt. Prüfe die Karte oder das Laufwerk und die Zugriffsrechte.';
  }

  @override
  String get noticeFolderUpToDate => 'Ordner ist aktuell';

  @override
  String noticeRefreshedSummary(String details) {
    return 'Aktualisiert: $details';
  }

  @override
  String noticeRefreshAddedRemovedPhotos(int added, int removed) {
    return '+$added / −$removed Fotos';
  }

  @override
  String noticeRefreshChangedFiles(int count) {
    return '$count geändert';
  }

  @override
  String noticeRefreshMarksFromDisk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Markierungen',
      one: 'Markierung',
    );
    return '$count $_temp0 eingelesen';
  }

  @override
  String noticeRefreshConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Konflikte',
      one: 'Konflikt',
    );
    return '$count $_temp0';
  }

  @override
  String noticeSyncedSummary(String details) {
    return 'Abgeglichen: $details';
  }

  @override
  String noticeSyncAddedRemovedFiles(int added, int removed) {
    return '+$added / −$removed Dateien';
  }

  @override
  String noticeSyncUnreadableItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Elemente',
      one: 'Element',
    );
    return '$count $_temp0 nicht lesbar';
  }

  @override
  String get filePickerLists => 'Listen';

  @override
  String noticeSelectedFromFile(int matched, int total, String fileName) {
    return '$matched von $total aus $fileName ausgewählt';
  }

  @override
  String noticeSelectedFromFileWithBrackets(
    int matched,
    int total,
    String fileName,
    int extra,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      extra,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return '$matched von $total aus $fileName ausgewählt (+$extra $_temp0 aus Belichtungsreihen)';
  }

  @override
  String noticeSelectedByNames(int matched, int total) {
    return '$matched von $total Namen ausgewählt';
  }

  @override
  String noticeSelectedByNamesWithBrackets(int matched, int total, int extra) {
    String _temp0 = intl.Intl.pluralLogic(
      extra,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return '$matched von $total Namen ausgewählt (+$extra $_temp0 aus Belichtungsreihen)';
  }

  @override
  String get noticeSelectPhotosFirst => 'Wähle zuerst Fotos aus';

  @override
  String get noticeNoBracketMembersToAdd =>
      'Keine weiteren Fotos aus Belichtungsreihen';

  @override
  String noticeExpandedBrackets(int before, int after) {
    return 'Auswahl erweitert: $before → $after Fotos';
  }

  @override
  String get noticeNoBracketSiblings =>
      'Keine anderen Fotos in der Belichtungsreihe';

  @override
  String noticeAppliedMarksToBracket(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return 'Markierungen auf $count $_temp0 der Belichtungsreihe angewendet';
  }

  @override
  String get noticeSelectTwoToStack =>
      'Wähle mindestens 2 Fotos zum Stapeln aus';

  @override
  String noticeStackedPhotos(int count) {
    return '$count Fotos gestapelt';
  }

  @override
  String get noticeSelectPhotosToUnstack =>
      'Wähle Fotos aus, um sie aus dem Stapel zu lösen';

  @override
  String noticeUnstackedPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return '$count $_temp0 aus dem Stapel gelöst';
  }

  @override
  String get findOnlyRawsTitle => 'Nur RAWs (JPEG-Zwillinge überspringen)';

  @override
  String get findOnlyRawsSubtitle =>
      'Gibt es zu einem Namen RAW und JPEG, wird nur das RAW ausgewählt. Ein JPEG ohne RAW wird trotzdem ausgewählt.';

  @override
  String get findByListTitle => 'Fotos nach Dateinamen suchen';

  @override
  String get findByListDescription =>
      'Füge eine Liste mit Dateinamen ein (aus Capture One, Lightroom oder ContactSheet). Jedes Trennzeichen geht, und die Endung ist freiwillig: Auch eine JPEG-Liste wählt deine RAWs aus.';

  @override
  String get findByListHint => '_AIV9551 _AIV9555 _AIV9562 …';

  @override
  String get importListTitle => 'Auswahlliste importieren';

  @override
  String importListSummary(int count, String fileName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Namen',
      one: 'Name',
    );
    return '$count $_temp0 aus $fileName.';
  }

  @override
  String get noticeSelectPhotosToSave =>
      'Wähle zuerst Fotos aus, um eine Auswahl zu speichern';

  @override
  String get saveSelectionTitle => 'Auswahl speichern';

  @override
  String get saveSelectionHint => 'Name der Auswahl';

  @override
  String noticeSavedSelection(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return '„$name“ gespeichert ($count $_temp0)';
  }

  @override
  String noticeLoadedSelection(String name, int count) {
    return '„$name“ geladen ($count)';
  }

  @override
  String noticeDeletedSelection(String name) {
    return '„$name“ gelöscht';
  }

  @override
  String get noticeNoRejectedPhotos =>
      'Keine abgelehnten Fotos in diesem Ordner';

  @override
  String noticeMovedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos in den Papierkorb gelegt',
      one: '1 Foto in den Papierkorb gelegt',
    );
    return '$_temp0';
  }

  @override
  String noticeMovedToRejectedFolder(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos nach $folder verschoben',
      one: '1 Foto nach $folder verschoben',
    );
    return '$_temp0';
  }

  @override
  String noticeDeletedPermanently(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos endgültig gelöscht',
      one: '1 Foto endgültig gelöscht',
    );
    return '$_temp0';
  }

  @override
  String get noticeRenameCannotCheckSidecars =>
      'Nicht alle Sidecars lassen sich prüfen. Prüfe vor dem Umbenennen den Zugriff auf den Ordner.';

  @override
  String noticeRenamedPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return '$count $_temp0 umbenannt';
  }

  @override
  String noticeOpeningInEditor(int count, String editor) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos werden in $editor geöffnet',
      one: '1 Foto wird in $editor geöffnet',
    );
    return '$_temp0';
  }

  @override
  String noticeCouldNotOpenEditor(String editor, String error) {
    return '$editor ließ sich nicht öffnen: $error';
  }

  @override
  String get noticeNoEditorsConfigured =>
      'Noch kein Editor eingerichtet. Füge einen in den Einstellungen hinzu';

  @override
  String noticePerformanceChanged(String preset) {
    return 'Leistung auf „$preset“ gestellt. Starte Cullimingo neu, damit es gilt';
  }

  @override
  String get noticeOpenFolderWithPhotosFirst =>
      'Öffne zuerst einen Ordner mit Fotos';

  @override
  String get noticeClearedSimilar => 'Ähnlichkeitsgruppen aufgehoben';

  @override
  String get noticeNothingToUndo => 'Nichts rückgängig zu machen';

  @override
  String get noticeNothingToRedo => 'Nichts wiederherzustellen';

  @override
  String noticeUndidRating(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bewertung rückgängig gemacht ($count Fotos)',
      one: 'Bewertung rückgängig gemacht',
    );
    return '$_temp0';
  }

  @override
  String noticeRedidRating(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bewertung wiederhergestellt ($count Fotos)',
      one: 'Bewertung wiederhergestellt',
    );
    return '$_temp0';
  }

  @override
  String noticeUndidFlag(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Flagge rückgängig gemacht ($count Fotos)',
      one: 'Flagge rückgängig gemacht',
    );
    return '$_temp0';
  }

  @override
  String noticeRedidFlag(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Flagge wiederhergestellt ($count Fotos)',
      one: 'Flagge wiederhergestellt',
    );
    return '$_temp0';
  }

  @override
  String noticeUndidColorLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Farbmarkierung rückgängig gemacht ($count Fotos)',
      one: 'Farbmarkierung rückgängig gemacht',
    );
    return '$_temp0';
  }

  @override
  String noticeRedidColorLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Farbmarkierung wiederhergestellt ($count Fotos)',
      one: 'Farbmarkierung wiederhergestellt',
    );
    return '$_temp0';
  }

  @override
  String noticeUndidRotation(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Drehung rückgängig gemacht ($count Fotos)',
      one: 'Drehung rückgängig gemacht',
    );
    return '$_temp0';
  }

  @override
  String noticeRedidRotation(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Drehung wiederhergestellt ($count Fotos)',
      one: 'Drehung wiederhergestellt',
    );
    return '$_temp0';
  }

  @override
  String noticeUndidStack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Stapeln rückgängig gemacht ($count Fotos)',
      one: 'Stapeln rückgängig gemacht',
    );
    return '$_temp0';
  }

  @override
  String noticeRedidStack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Stapeln wiederhergestellt ($count Fotos)',
      one: 'Stapeln wiederhergestellt',
    );
    return '$_temp0';
  }

  @override
  String noticeUndidUnstack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lösen aus dem Stapel rückgängig gemacht ($count Fotos)',
      one: 'Lösen aus dem Stapel rückgängig gemacht',
    );
    return '$_temp0';
  }

  @override
  String noticeRedidUnstack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lösen aus dem Stapel wiederhergestellt ($count Fotos)',
      one: 'Lösen aus dem Stapel wiederhergestellt',
    );
    return '$_temp0';
  }

  @override
  String get noticeShowingAllFiles => 'Alle Dateien sichtbar';

  @override
  String get noticeShowingRawOnly => 'Nur RAW sichtbar';

  @override
  String get noticeShowingJpegOnly => 'Nur JPEG sichtbar';

  @override
  String get noticeNoExposureBrackets =>
      'Keine Belichtungsreihen in diesem Ordner';

  @override
  String get noticeBracketsStacked =>
      'Belichtungsreihen gestapelt: ein Foto je Reihe';

  @override
  String get noticeShowingEveryBracketFrame =>
      'Alle Fotos der Belichtungsreihen sichtbar';

  @override
  String get noticeSelectTwoToCompare =>
      'Wähle mindestens 2 Fotos zum Vergleichen aus';

  @override
  String get noticePhotoNotInGroup => 'Dieses Foto gehört zu keiner Gruppe';

  @override
  String noticeExportedPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return '$count $_temp0 exportiert';
  }

  @override
  String noticeExportedPhotosWithFailed(int count, int failed) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return '$count $_temp0 exportiert · $failed fehlgeschlagen';
  }

  @override
  String get noticeExportCancelled => 'Export abgebrochen';

  @override
  String get noticeNothingRenderedToUpload =>
      'Es wurde nichts zum Hochladen gerendert';

  @override
  String noticeDeliveryFailed(String error) {
    return 'Lieferung fehlgeschlagen: $error';
  }

  @override
  String noticeDeliveredPhotos(int count, String server) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return '$count $_temp0 an $server geliefert';
  }

  @override
  String noticeFailedToRender(int count) {
    return '$count nicht gerendert';
  }

  @override
  String noticeFailedToUpload(int count, String error) {
    return '$count nicht hochgeladen ($error)';
  }

  @override
  String get noticeRetryFailed => 'Fehlgeschlagene wiederholen';

  @override
  String get noticeTransferAlreadyStarting =>
      'Es startet schon ein Kopier- oder Verschiebevorgang';

  @override
  String noticeMoveNotStarted(String problems) {
    return 'Verschieben nicht gestartet: $problems';
  }

  @override
  String noticeCopyNotStarted(String problems) {
    return 'Kopieren nicht gestartet: $problems';
  }

  @override
  String noticeMovedPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return '$count $_temp0 verschoben';
  }

  @override
  String noticeCopiedPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return '$count $_temp0 kopiert';
  }

  @override
  String noticeTransferSkippedNameInUse(int count) {
    return '$count übersprungen (Name schon vergeben)';
  }

  @override
  String noticeTransferStillBeingWritten(int count) {
    return '$count noch in Arbeit (später wiederholen)';
  }

  @override
  String get noticeTransferCancelled => 'Übertragung abgebrochen';

  @override
  String noticeCsSentPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return '$count $_temp0 an ContactSheet gesendet';
  }

  @override
  String noticeCsSentPhotosNamed(int count, String gallery) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return '$count $_temp0 an ContactSheet gesendet · „$gallery“';
  }

  @override
  String get noticeCsCopyLink => 'Link kopieren';

  @override
  String get noticeCsGalleryLinkCopied => 'Galerie-Link kopiert';

  @override
  String noticeCsSendFailed(String error) {
    return 'Senden fehlgeschlagen: $error';
  }

  @override
  String get noticeCsBusy => 'Es läuft schon eine Übertragung mit ContactSheet';

  @override
  String get noticeCsSendCancelled => 'Übertragung abgebrochen';

  @override
  String noticeCsPullNoMatchingMarks(String filter, String gallery) {
    String _temp0 = intl.Intl.selectLogic(
      filter,
      {
        'liked': 'Keine passenden Kunden-Likes in „$gallery“',
        'rated': 'Keine passenden Kundenbewertungen in „$gallery“',
        'red': 'Keine passenden roten Kundenmarkierungen in „$gallery“',
        'yellow': 'Keine passenden gelben Kundenmarkierungen in „$gallery“',
        'green': 'Keine passenden grünen Kundenmarkierungen in „$gallery“',
        'blue': 'Keine passenden blauen Kundenmarkierungen in „$gallery“',
        'other': 'Keine passenden Kundenmarkierungen in „$gallery“',
      },
    );
    return '$_temp0';
  }

  @override
  String noticeCsPulledPhotosPart(String filter, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'gelikte Fotos',
      one: 'geliktes Foto',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bewertete Fotos',
      one: 'bewertetes Foto',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'rote Fotos',
      one: 'rotes Foto',
    );
    String _temp3 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'gelbe Fotos',
      one: 'gelbes Foto',
    );
    String _temp4 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'grüne Fotos',
      one: 'grünes Foto',
    );
    String _temp5 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'blaue Fotos',
      one: 'blaues Foto',
    );
    String _temp6 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    String _temp7 = intl.Intl.selectLogic(
      filter,
      {
        'liked': '$count $_temp0',
        'rated': '$count $_temp1',
        'red': '$count $_temp2',
        'yellow': '$count $_temp3',
        'green': '$count $_temp4',
        'blue': '$count $_temp5',
        'other': '$count $_temp6',
      },
    );
    return '$_temp7';
  }

  @override
  String noticeCsPulledPhotosWithBracketsPart(
    String filter,
    int count,
    int extra,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'gelikte Fotos',
      one: 'geliktes Foto',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bewertete Fotos',
      one: 'bewertetes Foto',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'rote Fotos',
      one: 'rotes Foto',
    );
    String _temp3 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'gelbe Fotos',
      one: 'gelbes Foto',
    );
    String _temp4 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'grüne Fotos',
      one: 'grünes Foto',
    );
    String _temp5 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'blaue Fotos',
      one: 'blaues Foto',
    );
    String _temp6 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    String _temp7 = intl.Intl.selectLogic(
      filter,
      {
        'liked': '$count $_temp0 (+$extra aus Belichtungsreihen ausgewählt)',
        'rated': '$count $_temp1 (+$extra aus Belichtungsreihen ausgewählt)',
        'red': '$count $_temp2 (+$extra aus Belichtungsreihen ausgewählt)',
        'yellow': '$count $_temp3 (+$extra aus Belichtungsreihen ausgewählt)',
        'green': '$count $_temp4 (+$extra aus Belichtungsreihen ausgewählt)',
        'blue': '$count $_temp5 (+$extra aus Belichtungsreihen ausgewählt)',
        'other': '$count $_temp6 (+$extra aus Belichtungsreihen ausgewählt)',
      },
    );
    return '$_temp7';
  }

  @override
  String noticeCsPulledCollectionsPart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sammlungen',
      one: 'Sammlung',
    );
    return '$count $_temp0';
  }

  @override
  String noticeCsPulledSummary(String details, String gallery) {
    return '$details aus „$gallery“ geholt';
  }

  @override
  String noticeCsPullFailed(String error) {
    return 'Holen fehlgeschlagen: $error';
  }

  @override
  String noticeFindSimilarNone(String sensitivity) {
    return 'Keine ähnlichen Fotos gefunden (Empfindlichkeit: $sensitivity)';
  }

  @override
  String noticeFindSimilarFound(int groups, int photos, String sensitivity) {
    String _temp0 = intl.Intl.pluralLogic(
      groups,
      locale: localeName,
      other: 'ähnliche Gruppen',
      one: 'ähnliche Gruppe',
    );
    return '$groups $_temp0 mit $photos Fotos gefunden · $sensitivity (Filter „Ähnliche“)';
  }

  @override
  String noticeFindSimilarFailed(String error) {
    return 'Suche nach ähnlichen Fotos fehlgeschlagen: $error';
  }

  @override
  String get commonClear => 'Leeren';

  @override
  String get commonEdit => 'Bearbeiten';

  @override
  String get commonBrowseEllipsis => 'Durchsuchen…';

  @override
  String get filterSimilar => 'Ähnliche';

  @override
  String get filterBursts => 'Serien';

  @override
  String filterAllCount(int count) {
    return 'Alle ($count)';
  }

  @override
  String filterSelectedCount(int count) {
    return 'Ausgewählt ($count)';
  }

  @override
  String filterPicksCount(int count) {
    return 'Picks ($count)';
  }

  @override
  String filterRejectedCount(int count) {
    return 'Abgelehnt ($count)';
  }

  @override
  String filterUnflaggedCount(int count) {
    return 'Ohne Flagge ($count)';
  }

  @override
  String filterUnratedCount(int count) {
    return 'Unbewertet ($count)';
  }

  @override
  String get filterMetadataMenu => 'Metadaten';

  @override
  String filterKeywordedCount(int count) {
    return 'Mit Stichwörtern ($count)';
  }

  @override
  String filterNeedsCaptionCount(int count) {
    return 'Ohne Bildunterschrift ($count)';
  }

  @override
  String get filterGroupingMenu => 'Gruppen';

  @override
  String filterGroupWithCount(String label, int count) {
    return '$label ($count)';
  }

  @override
  String filterStackBracketsCount(int count) {
    return 'Belichtungsreihen stapeln ($count)';
  }

  @override
  String filterHideJpegCount(int count) {
    return 'JPEG ausblenden ($count)';
  }

  @override
  String get filterAllFileTypes => 'Alle Dateitypen';

  @override
  String filterRawOnlyCount(int count) {
    return 'Nur RAW ($count)';
  }

  @override
  String filterJpegOnlyCount(int count) {
    return 'Nur JPEG ($count)';
  }

  @override
  String get filterSearchHint => 'Dateiname suchen…';

  @override
  String get filterRatingAtLeast => '≥ Mindestens';

  @override
  String get filterRatingExactly => '= Genau';

  @override
  String get filterRatingGreaterThan => '> Mehr als';

  @override
  String filterRatingTooltip(String comparison, int star) {
    return 'Bewertung $comparison $star';
  }

  @override
  String filterColorActiveTooltip(String color) {
    return 'Farbe $color: nur diese sichtbar';
  }

  @override
  String filterColorInactiveTooltip(String color) {
    return 'Nach Farbe filtern: $color';
  }

  @override
  String get filterPresetsTooltip => 'Filtervorgaben';

  @override
  String get filterSaveCurrent => 'Aktuellen Filter speichern…';

  @override
  String get filterSavePresetTitle => 'Filtervorgabe speichern';

  @override
  String get filterPresetNameHint => 'Name der Vorgabe';

  @override
  String get inspectorTitle => 'Info';

  @override
  String get inspectorHideTooltip => 'Info-Bereich ausblenden (I)';

  @override
  String get inspectorSectionMarks => 'Markierungen';

  @override
  String get inspectorNoMarks => 'Keine Markierungen';

  @override
  String get inspectorSectionIptc => 'IPTC';

  @override
  String get inspectorNoCaptionOrCredit =>
      'Keine Bildunterschrift, kein Bildnachweis';

  @override
  String get inspectorAddFieldTooltip => 'Metadatenfeld hinzufügen';

  @override
  String get inspectorAddFieldButton => '+ Feld hinzufügen';

  @override
  String get inspectorTableLocationsShown => 'Gezeigte Orte';

  @override
  String get inspectorTableArtwork => 'Kunstwerk oder Objekt';

  @override
  String get inspectorTableImageCreators => 'Bildurheber';

  @override
  String get inspectorTableCopyrightOwners => 'Copyright-Inhaber';

  @override
  String get inspectorTableLicensors => 'Lizenzgeber';

  @override
  String get inspectorTableRegistryEntries => 'Registereinträge';

  @override
  String get inspectorSectionCamera => 'Kamera';

  @override
  String get inspectorFieldCamera => 'Kamera';

  @override
  String get inspectorFieldLens => 'Objektiv';

  @override
  String get inspectorFieldExposure => 'Belichtung';

  @override
  String get inspectorFieldAperture => 'Blende';

  @override
  String get inspectorFieldIso => 'ISO';

  @override
  String get inspectorFieldFocalLength => 'Brennweite';

  @override
  String get inspectorFieldExpComp => 'Korrektur';

  @override
  String get inspectorSectionImage => 'Bild';

  @override
  String get inspectorFieldDimensions => 'Maße';

  @override
  String get inspectorFieldResolution => 'Auflösung';

  @override
  String get inspectorFieldOrientation => 'Ausrichtung';

  @override
  String get inspectorFieldCrop => 'Zuschnitt';

  @override
  String inspectorCroppedLr(String details) {
    return 'Zugeschnitten (LR) · $details';
  }

  @override
  String get inspectorFieldCaptured => 'Aufnahme';

  @override
  String get inspectorNoPhotoSelected => 'Kein Foto ausgewählt';

  @override
  String get orientationNormal => 'Normal';

  @override
  String get orientationMirrored => 'Gespiegelt';

  @override
  String get orientationRotated180 => 'Um 180° gedreht';

  @override
  String get orientationMirrored180 => 'Gespiegelt, 180°';

  @override
  String get orientationMirrored90Ccw => 'Gespiegelt, 90° nach links';

  @override
  String get orientationRotated90Cw => '90° nach rechts gedreht';

  @override
  String get orientationMirrored90Cw => 'Gespiegelt, 90° nach rechts';

  @override
  String get orientationRotated90Ccw => '90° nach links gedreht';

  @override
  String get iptcGroupDescription => 'Beschreibung';

  @override
  String get iptcGroupLocation => 'Ort';

  @override
  String get iptcGroupCredit => 'Bildnachweis & Rechte';

  @override
  String get iptcGroupStatus => 'Status';

  @override
  String get iptcGroupReleases => 'Models & Releases';

  @override
  String get iptcGroupAi => 'KI & Herkunft';

  @override
  String get iptcFieldCaption => 'Bildunterschrift';

  @override
  String get iptcFieldHeadline => 'Überschrift';

  @override
  String get iptcFieldDateCreated => 'Erstellungsdatum';

  @override
  String get iptcFieldTitle => 'Titel / Slug';

  @override
  String get iptcFieldAltText => 'Alternativtext';

  @override
  String get iptcFieldSubjectCodes => 'Medienthemen';

  @override
  String get iptcFieldDescriptionWriters => 'Verfasser der Beschreibung';

  @override
  String get iptcFieldPersonsShown => 'Gezeigte Personen';

  @override
  String get iptcFieldFeaturedOrgName => 'Gezeigte Organisation';

  @override
  String get iptcFieldFeaturedOrgCode => 'Code der Organisation';

  @override
  String get iptcFieldIntellectualGenre => 'Genre';

  @override
  String get iptcFieldIptcScene => 'IPTC-Szene';

  @override
  String get iptcFieldEvent => 'Ereignis';

  @override
  String get iptcFieldLocation => 'Ortsdetail';

  @override
  String get iptcFieldCity => 'Stadt';

  @override
  String get iptcFieldState => 'Bundesland / Kanton';

  @override
  String get iptcFieldCountry => 'Land';

  @override
  String get iptcFieldCountryCode => 'ISO-Code';

  @override
  String get iptcFieldWorldRegion => 'Weltregion';

  @override
  String get iptcFieldLocationId => 'Orts-ID';

  @override
  String get iptcFieldCreator => 'Ersteller';

  @override
  String get iptcFieldAuthorTitle => 'Berufsbezeichnung';

  @override
  String get iptcFieldCreatorEmail => 'E-Mail des Erstellers';

  @override
  String get iptcFieldCreatorWebsite => 'Website des Erstellers';

  @override
  String get iptcFieldCreatorAddress => 'Adresse des Erstellers';

  @override
  String get iptcFieldCreatorCity => 'Stadt des Erstellers';

  @override
  String get iptcFieldCreatorRegion => 'Region des Erstellers';

  @override
  String get iptcFieldCreatorPostalCode => 'PLZ des Erstellers';

  @override
  String get iptcFieldCreatorCountry => 'Land des Erstellers';

  @override
  String get iptcFieldCreatorPhone => 'Telefon des Erstellers';

  @override
  String get iptcFieldCredit => 'Bildnachweis';

  @override
  String get iptcFieldSource => 'Quelle';

  @override
  String get iptcFieldCopyright => 'Copyright';

  @override
  String get iptcFieldCopyrightStatus => 'Copyright-Status';

  @override
  String get iptcFieldUsageTerms => 'Nutzungsbedingungen';

  @override
  String get iptcFieldWebStatement => 'Rechte-URL';

  @override
  String get iptcFieldInstructions => 'Anweisungen';

  @override
  String get iptcFieldJobId => 'Auftrags-ID / Übertragung';

  @override
  String get iptcFieldImageSupplierName => 'Bildlieferant';

  @override
  String get iptcFieldImageSupplierId => 'Lieferanten-ID';

  @override
  String get iptcFieldImageSupplierImageId => 'Bild-ID des Lieferanten';

  @override
  String get iptcFieldCategory => 'Kategorie';

  @override
  String get iptcFieldSupplementalCategories => 'Zusatzkategorien';

  @override
  String get iptcFieldUrgency => 'Dringlichkeit';

  @override
  String get iptcFieldEditStatus => 'Bearbeitungsstatus';

  @override
  String get iptcFieldDigImageGuid => 'Bild-GUID';

  @override
  String get iptcFieldModelReleaseStatus => 'Model-Release';

  @override
  String get iptcFieldModelReleaseIds => 'Model-Release-IDs';

  @override
  String get iptcFieldPropertyReleaseStatus => 'Property-Release';

  @override
  String get iptcFieldPropertyReleaseIds => 'Property-Release-IDs';

  @override
  String get iptcFieldAdditionalModelInfo => 'Weitere Angaben zum Model';

  @override
  String get iptcFieldModelAge => 'Alter des Models';

  @override
  String get iptcFieldMinorModelAgeDisclosure =>
      'Altersangabe bei Minderjährigen';

  @override
  String get iptcFieldDigitalSourceType => 'Art der Quelle';

  @override
  String get iptcFieldAiSystemUsed => 'KI-System';

  @override
  String get iptcFieldAiSystemVersion => 'Version des KI-Systems';

  @override
  String get iptcFieldAiPromptInfo => 'KI-Prompt';

  @override
  String get iptcFieldAiPromptWriter => 'Verfasser des KI-Prompts';

  @override
  String freeSpaceOnMount(String size, String mountPoint) {
    return '$size frei auf $mountPoint';
  }

  @override
  String get ingestTitle => 'Fotos importieren';

  @override
  String get ingestStillSavingMarks =>
      'Markierungen werden noch gespeichert. Versuche es danach noch einmal.';

  @override
  String get ingestSectionSource => 'Quelle';

  @override
  String get ingestSectionDestination => 'Ziel';

  @override
  String get ingestSectionNaming => 'Benennung';

  @override
  String get ingestOnlyImportPicks => 'Nur Picks importieren';

  @override
  String ingestPicksFromFilteredGrid(int count) {
    return '$count aus dem gefilterten Raster';
  }

  @override
  String ingestPicksFromOpenFolder(int count) {
    return '$count aus dem offenen Ordner';
  }

  @override
  String get ingestIncludeJpegs => 'Mit JPEGs';

  @override
  String get ingestIncludeJpegsTooltip =>
      'Ausschalten, um nur RAW-Dateien zu importieren';

  @override
  String get ingestIncludeVideos => 'Mit Videos';

  @override
  String get ingestIncludeVideosTooltip =>
      'Videos werden zusammen mit den Fotos kopiert';

  @override
  String get ingestDestHint => 'Wohin sollen die Fotos kopiert werden?';

  @override
  String get ingestVerifyChecksum =>
      'Jede Kopie per Prüfsumme prüfen (empfohlen)';

  @override
  String get ingestBackupCheckbox =>
      'Auch an ein Backup-Ziel kopieren (wird immer geprüft)';

  @override
  String get ingestBackupHint => 'Backup wählen…';

  @override
  String ingestCardEntry(String name) {
    return '$name  •  Karte';
  }

  @override
  String get ingestSelectCardOrFolderHint => 'Karte oder Ordner wählen';

  @override
  String ingestDaysHeader(int included, int total) {
    return 'Tage auf dieser Karte: $included von $total dabei';
  }

  @override
  String get ingestNewestDay => 'Neuester Tag';

  @override
  String get ingestDaysAll => 'Alle';

  @override
  String get ingestDaysNone => 'Keine';

  @override
  String ingestMonthDay(String month, int day) {
    String _temp0 = intl.Intl.selectLogic(
      month,
      {
        '1': '$day. Jan.',
        '2': '$day. Feb.',
        '3': '$day. März',
        '4': '$day. Apr.',
        '5': '$day. Mai',
        '6': '$day. Juni',
        '7': '$day. Juli',
        '8': '$day. Aug.',
        '9': '$day. Sept.',
        '10': '$day. Okt.',
        '11': '$day. Nov.',
        'other': '$day. Dez.',
      },
    );
    return '$_temp0';
  }

  @override
  String ingestDayToday(String date) {
    return 'Heute · $date';
  }

  @override
  String ingestDayYesterday(String date) {
    return 'Gestern · $date';
  }

  @override
  String get ingestWholeDriveNotice =>
      'Das sieht nach einem ganzen Laufwerk aus. Wähle mit „Durchsuchen…“ einen Ordner darauf (oder lege eine Kamerakarte ein).';

  @override
  String get ingestScanning => 'Wird durchsucht…';

  @override
  String ingestScanError(String error) {
    return 'Diese Quelle konnte nicht durchsucht werden: $error';
  }

  @override
  String get ingestSelectSourceToScan =>
      'Wähle eine Karte oder einen Ordner zum Durchsuchen.';

  @override
  String get ingestNoMatchingPicks =>
      'Keine passenden Picks auf dieser Quelle. Schalte „Nur Picks importieren“ aus, um andere Dateien einzuschließen.';

  @override
  String get ingestAllFilteredOut =>
      'Alles ist ausgefiltert. Schließe einen Tag oder Dateityp wieder ein.';

  @override
  String get ingestNoPhotosFound => 'Keine Fotos in der Quelle gefunden.';

  @override
  String ingestUnreadableWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Elemente auf der Quelle sind nicht lesbar und werden nicht importiert. Formatiere die Karte erst, wenn du das geprüft hast.',
      one:
          '1 Element auf der Quelle ist nicht lesbar und wird nicht importiert. Formatiere die Karte erst, wenn du das geprüft hast.',
    );
    return '$_temp0';
  }

  @override
  String ingestAndMoreBullet(int count) {
    return '• …und $count weitere';
  }

  @override
  String get ingestCheckingDestinations => 'Ziele werden geprüft…';

  @override
  String ingestCopyingProgress(
    int done,
    int total,
    String speed,
    String fileName,
  ) {
    return 'Kopiert: $done / $total  ·  $speed  ·  $fileName';
  }

  @override
  String get ingestSummaryCancelled => 'Import abgebrochen';

  @override
  String get ingestSummaryComplete => 'Import abgeschlossen';

  @override
  String get ingestSummaryWithIssues => 'Import mit Problemen abgeschlossen';

  @override
  String get ingestStatCopiedVerified => 'Kopiert & geprüft';

  @override
  String get ingestStatCopiedBackupOnly => 'Kopiert (nur Backup geprüft)';

  @override
  String get ingestStatCopiedNotVerified => 'Kopiert (nicht geprüft)';

  @override
  String get ingestStatSkipped => 'Schon vorhanden (übersprungen)';

  @override
  String get ingestStatExcludedByFilters => 'Durch Filter ausgeschlossen';

  @override
  String get ingestStatNotCopiedCancelled => 'Nicht kopiert (abgebrochen)';

  @override
  String get ingestStatConflicts => 'Konflikte (vorhandene Datei behalten)';

  @override
  String get ingestStatStillBeingWritten =>
      'Noch in Arbeit (erneut importieren)';

  @override
  String get ingestStatFailed => 'Fehlgeschlagen';

  @override
  String get ingestStatUnreadable => 'Auf der Quelle nicht lesbar';

  @override
  String get ingestSummaryUnreadableWarning =>
      'Ein Teil der Quelle war nicht lesbar, diese Dateien wurden nicht importiert. Formatiere die Karte erst, wenn du das geprüft hast.';

  @override
  String get ingestOpenInLibrary => 'In Bibliothek öffnen';

  @override
  String get ingestCancelling => 'Wird abgebrochen…';

  @override
  String get ingestImporting => 'Import läuft…';

  @override
  String ingestImportPhotosButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos importieren',
      one: '1 Foto importieren',
    );
    return '$_temp0';
  }

  @override
  String get ingestFooterSelectSource => 'Wähle oben eine Quelle';

  @override
  String get ingestFooterChooseDest => 'Wähle ein Ziel für den Import';

  @override
  String get ingestFooterChooseBackup => 'Wähle das Backup-Ziel';

  @override
  String ingestFooterPlanSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos · $size',
      one: '1 Foto · $size',
    );
    return '$_temp0';
  }

  @override
  String get exportSizeOriginal => 'Original';

  @override
  String get exportSizeCustom => 'Eigene…';

  @override
  String exportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos exportieren',
      one: '1 Foto exportieren',
    );
    return '$_temp0';
  }

  @override
  String get exportLocalFolder => 'Lokaler Ordner';

  @override
  String exportUploadToServer(String server, String protocol) {
    return 'Hochladen zu $server ($protocol)';
  }

  @override
  String get exportKeepLocalCopy => 'Auch eine lokale Kopie behalten';

  @override
  String get exportIntoOneFolder => 'In einen Ordner';

  @override
  String get exportSameFolderAsOriginals => 'Neben die Originale';

  @override
  String get exportSubfolderLabel => 'Unterordner';

  @override
  String get exportSubfolderHint => 'Exports (leer = direkt daneben)';

  @override
  String get exportChooseFolderHint => 'Ordner wählen…';

  @override
  String get exportOpenFolderWhenDone => 'Ordner danach öffnen';

  @override
  String get exportSectionSizeQuality => 'Größe & Qualität';

  @override
  String get exportLongEdgeLabel => 'Lange Kante';

  @override
  String get exportQualityLabel => 'Qualität';

  @override
  String get exportFormatLabel => 'Format';

  @override
  String get exportSharpenAfterResize => 'Nach dem Skalieren schärfen';

  @override
  String get exportLimitFileSize => 'Dateigröße begrenzen auf';

  @override
  String get exportSectionOutput => 'Ausgabe';

  @override
  String exportOutputExample(String preview) {
    return 'z. B.  $preview';
  }

  @override
  String get exportEmbeddedPreviewNote =>
      'Exportiert wird die eingebettete Vorschau, also der Look der Kamera (gut für Ansichtsbilder und fürs Web), nicht die Entwicklung aus Capture One oder Lightroom.';

  @override
  String exportSubmitButton(int count) {
    return '$count exportieren';
  }

  @override
  String exportSubmitUploadButton(int count) {
    return '$count exportieren & hochladen';
  }

  @override
  String renameTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos umbenennen',
      one: '1 Foto umbenennen',
    );
    return '$_temp0';
  }

  @override
  String get renameJobNameHint => 'Auftragsname (für das gleichnamige Element)';

  @override
  String get renameSectionPreview => 'Vorschau';

  @override
  String renameAndMore(int count) {
    return '…und $count weitere';
  }

  @override
  String get renameInPlaceNote =>
      'Benennt die Dateien an Ort und Stelle um (samt .xmp-Sidecars). Bei gleichen Namen wird _2, _3… angehängt.';

  @override
  String renameSubmitButton(int count) {
    return '$count umbenennen';
  }

  @override
  String get nameBuilderCustomiseFilenameFolders =>
      'Dateiname & Ordner anpassen';

  @override
  String get nameBuilderCustomiseFilename => 'Dateiname anpassen';

  @override
  String get nameBuilderFilenameLabel => 'Dateiname';

  @override
  String get nameBuilderFilenameHint => 'Tippen oder Elemente einfügen…';

  @override
  String get nameBuilderFolderLabel => 'Ordner';

  @override
  String nameBuilderFolderHint(String example) {
    return 'Unterordner, z. B. $example';
  }

  @override
  String get nameBuilderSectionElements => 'Elemente';

  @override
  String get nameBuilderJobNameLabel => 'Auftrag';

  @override
  String get nameBuilderJobNameHint =>
      'z. B. Hochzeit-Anna (für das Element „Auftragsname“)';

  @override
  String get nameBuilderCustomPreset => 'Eigene';

  @override
  String get nameBuilderPresetActionsTooltip => 'Aktionen für Vorgaben';

  @override
  String get nameBuilderSaveAsNewPreset => 'Als neue Vorgabe speichern…';

  @override
  String nameBuilderDeletePreset(String name) {
    return '„$name“ löschen';
  }

  @override
  String get nameBuilderExampleLabel => 'Beispiel';

  @override
  String get nameBuilderGroupJob => 'Auftrag';

  @override
  String get nameBuilderGroupDateTime => 'Datum & Zeit';

  @override
  String get nameBuilderGroupFile => 'Datei';

  @override
  String nameBuilderDigitsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Stellen',
      one: '1 Stelle',
    );
    return '$_temp0';
  }

  @override
  String get nameBuilderSavePresetTitle => 'Namensvorgabe speichern';

  @override
  String get nameElementJobName => 'Auftragsname';

  @override
  String get nameElementCounter => 'Zähler';

  @override
  String get nameElementDateTime => 'Datum / Uhrzeit';

  @override
  String get nameElementOriginalFilename => 'Originaldateiname';

  @override
  String get nameElementOriginalCounter => 'Originalzähler';

  @override
  String get nameElementCamera => 'Kamera';

  @override
  String get nameElementCameraSerial => 'Kameraseriennummer';

  @override
  String get nameElementShutterCount => 'Auslösungen';

  @override
  String get nameElementDate => 'Datum';

  @override
  String get nameElementYearMonth => 'Jahr-Monat';

  @override
  String get nameElementYear => 'Jahr';

  @override
  String get nameElementMonthNumber => 'Monatszahl';

  @override
  String get nameElementMonth => 'Monat';

  @override
  String get nameElementWeekday => 'Wochentag';

  @override
  String get nameElementTime => 'Uhrzeit';

  @override
  String get namePresetKeepFilenames => 'Dateinamen behalten';

  @override
  String get namePresetYearDateShoot => 'Jahr / Datum_Auftrag / Name';

  @override
  String get namePresetYearMonth => 'Jahr / Monat / Name';

  @override
  String get namePresetTimestamped => 'Mit Zeitstempel';

  @override
  String sendToTooltip(String editor, String shortcut) {
    return 'Auswahl an $editor senden ($shortcut)';
  }

  @override
  String sendToEditorLabel(String editor) {
    return 'An $editor senden';
  }

  @override
  String get sendToAnotherEditorTooltip => 'An einen anderen Editor senden';

  @override
  String transferMoveTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos verschieben',
      one: '1 Foto verschieben',
    );
    return '$_temp0';
  }

  @override
  String transferCopyTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos kopieren',
      one: '1 Foto kopieren',
    );
    return '$_temp0';
  }

  @override
  String get transferDestinationSection => 'Ziel';

  @override
  String get transferChooseFolderHint => 'Ordner wählen…';

  @override
  String get transferSubfolderHint => 'Unterordner (optional, z. B. Auswahl)';

  @override
  String get transferIncludeSidecars => 'Mit XMP-Sidecars';

  @override
  String get transferOpenFolderWhenDone => 'Ordner danach öffnen';

  @override
  String get transferMoveHelp =>
      'Die Originale werden ans Ziel kopiert und erst dann aus ihrem jetzigen Ordner entfernt, wenn jede Kopie geprüft ist.';

  @override
  String get transferCopyHelp =>
      'Die Originale werden kopiert und bleiben, wo sie sind.';

  @override
  String transferMoveButton(int count) {
    return '$count verschieben';
  }

  @override
  String transferCopyButton(int count) {
    return '$count kopieren';
  }

  @override
  String get csDialogTitle => 'ContactSheet';

  @override
  String get csModeSend => 'Senden';

  @override
  String get csPullMarksButton => 'Markierungen holen';

  @override
  String csSendAllButton(int count) {
    return 'Alle $count senden';
  }

  @override
  String csSendCountButton(int count) {
    return '$count senden';
  }

  @override
  String get csSectionServer => 'Server';

  @override
  String get csChangeButton => 'Ändern';

  @override
  String get csServerUrlHint => 'https://contactsheet.example.com';

  @override
  String get csAccessTokenHint => 'Zugriffstoken (cs_pat_…)';

  @override
  String csNothingSelectedWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'werden alle $count sichtbaren Fotos',
      one: 'wird das eine sichtbare Foto',
    );
    return 'Es ist nichts ausgewählt, darum $_temp0 gesendet. Wähle zuerst Fotos aus, um nur diese zu senden.';
  }

  @override
  String get csSectionGallery => 'Galerie';

  @override
  String get csPickGallery => 'Galerie wählen';

  @override
  String get csNewShoot => 'Neues Shooting';

  @override
  String get csLoadingGalleries => 'Galerien werden geladen…';

  @override
  String get csLoadGalleriesForShootHint =>
      'Lade die Galerien, um den Platz für das Shooting zu wählen.';

  @override
  String get csLoadButton => 'Laden';

  @override
  String get csJobParentLabel => 'Übergeordnet';

  @override
  String get csTopLevel => '(Oberste Ebene)';

  @override
  String get csJobYearLabel => 'Jahr';

  @override
  String get csJobShootLabel => 'Shooting';

  @override
  String get csJobShootHint => 'z. B. Hochzeit Meier';

  @override
  String get csJobGroupByYear => 'Shootings nach Jahr ordnen';

  @override
  String get csJobUploadIntoLabel => 'Hochladen in';

  @override
  String get csJobUploadIntoHint => 'Leer = direkt ins Shooting';

  @override
  String get csJobAlsoCreateLabel => 'Auch anlegen';

  @override
  String get csJobAlsoCreateHint => 'Optional, mit Komma getrennt, z. B. Final';

  @override
  String get csJobCreateReviewMode => 'Upload-Galerie im Review-Modus anlegen';

  @override
  String csJobLayoutSummary(String summary) {
    return 'Aufbau: $summary';
  }

  @override
  String csJobLayoutSummaryReview(String summary) {
    return 'Aufbau: $summary (Review)';
  }

  @override
  String csJobLayoutWithSiblings(String base, String siblings) {
    return '$base + $siblings';
  }

  @override
  String get csJobFillYearAndShoot => 'Trage Jahr und Shooting ein.';

  @override
  String get csJobFillShoot => 'Trage das Shooting ein.';

  @override
  String csJobStatusExistsPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return 'vorhanden · $count $_temp0';
  }

  @override
  String get csJobStatusExists => 'vorhanden';

  @override
  String get csJobStatusNew => 'neu';

  @override
  String csJobStatusAmbiguous(int count) {
    return '$count mit diesem Namen, benenne eine auf ContactSheet um';
  }

  @override
  String get csJobNoteUploadHereReview => 'Upload hierhin · Review';

  @override
  String get csJobNoteUploadHere => 'Upload hierhin';

  @override
  String get csPullLoadGalleryHint =>
      'Lade die Galerie, die der Kunde gesichtet hat.';

  @override
  String get csSendLoadGalleryHint =>
      'Lege eine neue Galerie an oder lade vorhandene.';

  @override
  String csGalleryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Galerien',
      one: '1 Galerie',
    );
    return '$_temp0';
  }

  @override
  String get csLoading => 'Lädt…';

  @override
  String get csLoadExisting => 'Vorhandene laden';

  @override
  String get csReload => 'Neu laden';

  @override
  String csSelectedFrom(String path) {
    return 'Aus: $path';
  }

  @override
  String csSelectedInto(String path) {
    return 'Nach: $path';
  }

  @override
  String get csNewGalleryNameHint => 'Name der neuen Galerie';

  @override
  String get csSectionPull => 'Holen';

  @override
  String get csPullDescription =>
      'Holt Bewertungen und Farben des Kunden, überträgt sie anhand des Dateinamens auf die passenden Fotos und wählt die markierten Fotos aus.';

  @override
  String get csPullApplyLabel => 'Anwenden';

  @override
  String get csPullFilterAll => 'Alle markierten';

  @override
  String get csPullFilterLiked => 'Mit Like';

  @override
  String get csPullFilterRated => 'Bewertete';

  @override
  String get csPullImportCollections =>
      'Sammlungen als gespeicherte Auswahlen importieren';

  @override
  String get csSectionSizeQuality => 'Größe & Qualität';

  @override
  String get csLongEdgeLabel => 'Lange Kante';

  @override
  String csSizePixels(int pixels) {
    return '$pixels px';
  }

  @override
  String get csQualityLabel => 'Qualität';

  @override
  String get csSendDescription =>
      'Rendert JPEGs (Look der Kamera) und lädt sie in die Galerie hoch.';

  @override
  String get csSearchGalleriesHint => 'Galerien suchen…';

  @override
  String get csNoGalleriesMatch => 'Keine passenden Galerien.';

  @override
  String get csNewGalleryRow => 'Neue Galerie…';

  @override
  String get csNewSubGalleryTooltip => 'Neue Untergalerie';

  @override
  String get csNewGalleryInlineHint => 'Name der neuen Galerie…';

  @override
  String get csNestedSubGalleryTooltip => 'Untergalerie darin anlegen';

  @override
  String csErrorUnreachable(String error) {
    return 'ContactSheet ist nicht erreichbar ($error)';
  }

  @override
  String get csErrorNotAuthorised =>
      'Kein Zugriff. Prüfe das Token und seine Berechtigungen';

  @override
  String get csErrorNotFound =>
      'Nicht gefunden. Prüfe die URL oder die Galerie';

  @override
  String csErrorServerStatus(int statusCode) {
    return 'Server antwortete mit $statusCode';
  }

  @override
  String get csErrorParentGone =>
      'Die übergeordnete Galerie gibt es auf ContactSheet nicht mehr';

  @override
  String csErrorAmbiguousName(int count, String name) {
    return '$count Galerien heißen auf derselben Ebene „$name“. Benenne eine auf ContactSheet um oder wähle die Galerie von Hand';
  }

  @override
  String get csErrorNoGallery => 'Keine Galerie zum Hochladen gewählt';

  @override
  String get csErrorNothingRendered =>
      'Es wurde nichts zum Hochladen gerendert';

  @override
  String get csErrorNoFolderOpen => 'Kein Ordner offen';

  @override
  String noticeCsPullSkippedOtherFolder(int count) {
    return '$count übersprungen (aus einem anderen Ordner hochgeladen)';
  }

  @override
  String get deliveryAddServerTitle => 'Server hinzufügen';

  @override
  String get deliveryEditServerTitle => 'Server bearbeiten';

  @override
  String get deliveryNameHint => 'Name (z. B. dpa Bildfunk)';

  @override
  String get deliveryProtocolFtps => 'FTPS (explizites TLS)';

  @override
  String get deliveryPlainFtpWarning =>
      'Einfaches FTP sendet das Passwort unverschlüsselt. Im LAN oder VPN ist das in Ordnung, im offenen Internet nicht.';

  @override
  String get deliveryHostHint => 'Host';

  @override
  String get deliveryPortHint => 'Port';

  @override
  String get deliveryAcceptSelfSigned =>
      'Selbstsigniertes Zertifikat akzeptieren';

  @override
  String get deliveryUsernameHint => 'Benutzername (leer = anonym)';

  @override
  String get deliveryKeyFileHint => 'Privater Schlüssel (leer = mit Passwort)';

  @override
  String get deliveryChooseKeyFileTooltip => 'Schlüsseldatei wählen';

  @override
  String get deliveryKeyPassphraseHint =>
      'Passphrase des Schlüssels (leer = unverschlüsselt)';

  @override
  String get deliveryPasswordHint => 'Passwort';

  @override
  String get deliveryRemoteFolderHint =>
      'Ordner auf dem Server (z. B. incoming/photos)';

  @override
  String get deliveryTestConnectionButton => 'Verbindung testen';

  @override
  String get deliveryConnectionOk =>
      'Verbindung in Ordnung: angemeldet, Ordner erreichbar.';

  @override
  String get darktableStatusNoEdits => 'Keine Bearbeitung erkannt';

  @override
  String get darktableStatusEdited => 'In darktable bearbeitet';

  @override
  String get darktableStatusUnknown => 'Bearbeitungsstatus unbekannt';

  @override
  String darktableBadgeDuplicates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'darktable · $count Duplikate',
      one: 'darktable · 1 Duplikat',
    );
    return '$_temp0';
  }

  @override
  String darktableTooltip(String title) {
    return '$title\nDie Vorschau zeigt keine Bearbeitung aus darktable.';
  }

  @override
  String darktableTooltipWithDuplicates(String title) {
    return '$title\nDie Vorschau zeigt keine Bearbeitung aus darktable.\nKlicken, um Duplikate zu verwalten.';
  }

  @override
  String get darktableDialogTitle => 'darktable-Duplikate';

  @override
  String darktableSaveError(String filename) {
    return '$filename konnte nicht gespeichert werden. Aktualisiere den Ordner und prüfe die Zugriffsrechte.';
  }

  @override
  String darktableOriginalStatus(String status) {
    return 'Original · $status';
  }

  @override
  String get darktableOriginalNote =>
      'Alle Versionen teilen sich eine Vorschau. Das Original markierst du im Raster. Öffne darktable, um Bearbeitungen zu sehen oder ein Duplikat zu löschen.';

  @override
  String darktableDuplicateStatus(int number, String status) {
    return 'Duplikat $number · $status';
  }

  @override
  String get darktableReadOnly =>
      'Schreibgeschützt. Prüfe die XMP-Datei und ihr Original.';

  @override
  String get darktableFooterNote =>
      'Markierungen werden direkt in die jeweilige XMP-Datei gespeichert. Schalte in darktable die Suche nach aktualisierten XMP-Dateien beim Start ein und lade sie neu. Picks sind nur in Cullimingo sichtbar.';

  @override
  String get keywordsLastUsed =>
      'Zuletzt verwendet. Enter übernimmt sie, Tippen ersetzt sie.';

  @override
  String get keywordsReplaceTitle => 'Andere Stichwörter entfernen?';

  @override
  String keywordsReplaceBody(String keywords) {
    return 'Beim Speichern gehen Stichwörter verloren, die hier nicht zu sehen waren: $keywords';
  }

  @override
  String get keywordsReplaceConfirm => 'Entfernen';

  @override
  String get keywordsDialogTitle => 'Stichwörter';

  @override
  String get keywordsDialogHint => 'Sonnenuntergang, Strand, Porträt';

  @override
  String keywordsAppliesToPhotos(int count) {
    return 'Gilt für $count Fotos (ersetzt ihre Stichwörter)';
  }

  @override
  String get keywordsCommaSeparated =>
      'Mit Komma trennen, Ebenen mit | (z. B. Tiere | Hunde)';

  @override
  String get iptcTableRemoveRowTooltip => 'Zeile entfernen';

  @override
  String get iptcTableAddRow => 'Zeile hinzufügen';

  @override
  String get iptcTableLocationsShown => 'Gezeigte Orte';

  @override
  String get iptcTableArtworkOrObject => 'Kunstwerk oder Objekt';

  @override
  String get iptcTableImageCreators => 'Bildurheber';

  @override
  String get iptcTableCopyrightOwners => 'Copyright-Inhaber';

  @override
  String get iptcTableLicensors => 'Lizenzgeber';

  @override
  String get iptcTableRegistryEntries => 'Registereinträge';

  @override
  String get iptcColSublocation => 'Ortsdetail';

  @override
  String get iptcColCity => 'Stadt';

  @override
  String get iptcColState => 'Bundesland';

  @override
  String get iptcColCountry => 'Land';

  @override
  String get iptcColIso => 'ISO';

  @override
  String get iptcColWorldRegion => 'Weltregion';

  @override
  String get iptcColLocationId => 'Orts-ID';

  @override
  String get iptcColTitle => 'Titel';

  @override
  String get iptcColCreator => 'Ersteller';

  @override
  String get iptcColSource => 'Quelle';

  @override
  String get iptcColCopyright => 'Copyright';

  @override
  String get iptcColName => 'Name';

  @override
  String get iptcColIdentifier => 'Kennung';

  @override
  String get iptcColId => 'ID';

  @override
  String get iptcColPhone => 'Telefon';

  @override
  String get iptcColEmail => 'E-Mail';

  @override
  String get iptcColUrl => 'URL';

  @override
  String get iptcColItemId => 'Objekt-ID';

  @override
  String get iptcColOrgId => 'Org.-ID';

  @override
  String get iptcTabContent => 'Inhalt';

  @override
  String get iptcTabLocation => 'Ort';

  @override
  String get iptcTabRights => 'Rechte';

  @override
  String get iptcTabStatus => 'Status';

  @override
  String get iptcTabAi => 'KI';

  @override
  String get iptcTabTables => 'Tabellen';

  @override
  String get iptcTabKeywords => 'Stichwörter';

  @override
  String get xmpTemplatesFileTypeLabel => 'XMP-Vorlagen';

  @override
  String get iptcLoadTemplateErrorTitle =>
      'Vorlage konnte nicht geladen werden';

  @override
  String get iptcSaveTemplateErrorTitle =>
      'Vorlage konnte nicht gespeichert werden';

  @override
  String get templateFileErrorOpenFailed =>
      'Die Datei konnte nicht geöffnet werden. Prüfe, ob es sie noch gibt und ob sie lesbar ist.';

  @override
  String get templateFileErrorNotXmp =>
      'Das ist keine XMP-Vorlage. Wähle eine .xmp-Datei, die als Metadatenvorlage gespeichert wurde, etwa von Photo Mechanic, Adobe Bridge oder Cullimingo.';

  @override
  String get templateFileErrorEmpty =>
      'Diese XMP-Datei enthält keine Vorlagenfelder. Es gibt nichts zu laden.';

  @override
  String get templateFileErrorWriteFailed =>
      'Die Datei konnte nicht geschrieben werden. Prüfe, ob es den Ordner gibt und ob er beschreibbar ist.';

  @override
  String get iptcTextModeReplace => 'Ersetzen';

  @override
  String get iptcTextModePrefix => 'Voranstellen';

  @override
  String get iptcTextModeAppend => 'Anhängen';

  @override
  String get iptcKeywordModeAdd => 'Ergänzen';

  @override
  String get iptcTemplateDialogTitle => 'Metadatenvorlage';

  @override
  String iptcTemplateHint(String exampleVars) {
    return 'Hake die Felder an, die in Fotos eingetragen werden sollen. Andere Felder bleiben, wie sie sind. Möglich sind Variablen wie $exampleVars und =code=-Ersetzungen. Sie werden beim Anwenden für jedes Foto ausgefüllt.';
  }

  @override
  String get iptcTemplateClearTooltip =>
      'Alle Felder, Stichwörter und Tabellen leeren';

  @override
  String get iptcTemplateLoadXmp => 'XMP laden…';

  @override
  String get iptcTemplateLoadXmpTooltip =>
      'XMP-Vorlagendatei laden (Photo Mechanic / Bridge)';

  @override
  String get iptcTemplateSaveXmp => 'XMP speichern…';

  @override
  String get iptcTemplateSaveXmpTooltip =>
      'Diese Werte als XMP-Vorlagendatei speichern';

  @override
  String get iptcTemplateRecentValuesTooltip => 'Letzte Werte';

  @override
  String get iptcTemplateKeywordsHint => 'Sport, München, Finale';

  @override
  String get iptcEditorDialogTitle => 'Metadaten';

  @override
  String get iptcEditorSaveAsTemplateTitle => 'Als Vorlage speichern';

  @override
  String get iptcEditorClearTooltip => 'Alle Felder und Tabellen leeren';

  @override
  String get iptcEditorLoadButton => 'Laden';

  @override
  String get iptcEditorLoadTooltip =>
      'Metadatenvorlage in die Felder eintragen';

  @override
  String get iptcEditorLoadFromXmpFile => 'Aus XMP-Datei…';

  @override
  String get iptcEditorSaveAsButton => 'Speichern als…';

  @override
  String get iptcEditorSaveAsTooltip =>
      'Diese Felder als benannte Metadatenvorlage speichern';

  @override
  String get iptcEditorCopyButton => 'Kopieren';

  @override
  String iptcEditorCopyTooltip(String shortcut) {
    return 'Alle IPTC-Felder kopieren ($shortcut)';
  }

  @override
  String get iptcEditorPasteButton => 'Einfügen';

  @override
  String iptcEditorPasteTooltip(String shortcut) {
    return 'Kopierte IPTC-Felder einfügen ($shortcut)';
  }

  @override
  String get iptcEditorFromGps => 'Aus GPS';

  @override
  String get iptcEditorNoGpsTooltip => 'Dieses Foto hat keine GPS-Position';

  @override
  String get iptcEditorFromGpsTooltip =>
      'Stadt, Bundesland und Land aus der GPS-Position des Fotos eintragen';

  @override
  String iptcEditorSerialCounter(int current, int total) {
    return '$current von $total';
  }

  @override
  String iptcEditorPrevPhotoTooltip(String pgUp, String shiftEnter) {
    return 'Voriges Foto, speichert Änderungen ($pgUp oder $shiftEnter)';
  }

  @override
  String iptcEditorNextPhotoTooltip(String pgDn, String enter) {
    return 'Nächstes Foto, speichert Änderungen ($pgDn oder $enter)';
  }

  @override
  String iptcEditorBatchBanner(int count) {
    return 'Du bearbeitest $count Fotos. Nur geänderte Felder werden übernommen.';
  }

  @override
  String get iptcEditorMixedHint =>
      'Verschieden. Leer lassen, um die Werte zu behalten';

  @override
  String get iptcEditorSearchTopicsHint =>
      'Tippen, um im IPTC-Vokabular zu suchen…';

  @override
  String get iptcEditorDateNotSet => 'Nicht gesetzt';

  @override
  String get iptcEditorClearDateTooltip => 'Leeren (Aufnahmezeit verwenden)';

  @override
  String get iptcEditorFromCaptureTime => 'Aus der Aufnahmezeit';

  @override
  String get hotCodesDialogTitle => 'Hot Codes';

  @override
  String hotCodesHelp(String variablesToken) {
    return 'Ein Hot Code füllt mehrere Metadatenfelder auf einmal: Tippe seinen =code= in ein beliebiges Feld des Metadaten-Editors, und alle Felder unten werden ausgefüllt (im Feld, in dem du tippst, bleibt der übrige Text stehen). In den Werten sind =Textcodes= und $variablesToken erlaubt. Das Trennzeichen ist dasselbe wie bei den Code-Ersetzungen.';
  }

  @override
  String get hotCodesAddButton => 'Hot Code hinzufügen';

  @override
  String get hotCodesCodeLabel => 'Code';

  @override
  String get hotCodesCodeHint => 'z. B. arena';

  @override
  String get hotCodesRemoveCodeTooltip => 'Hot Code entfernen';

  @override
  String get hotCodesAddFieldButton => 'Feld hinzufügen';

  @override
  String get hotCodesValueHint => 'Wert';

  @override
  String get hotCodesRemoveFieldTooltip => 'Feld entfernen';

  @override
  String get codeTableDialogTitle => 'Code-Ersetzungen';

  @override
  String get codeTableHelp =>
      'Tippe einen Code zwischen den Trennzeichen (z. B. =ff=) in ein Vorlagenfeld, und er wird durch seinen Text ersetzt. Varianten trennst du mit „ | “: =ff#2= nimmt die zweite.';

  @override
  String get codeTableDelimiterLabel => 'Trennzeichen';

  @override
  String get codeTableCodesSection => 'Codes';

  @override
  String get codeTableAddCodeButton => 'Code hinzufügen';

  @override
  String get codeTablePreviewSection => 'Vorschau';

  @override
  String get codeTablePreviewHint =>
      'Text mit einem =code= tippen, um die Vorschau zu sehen…';

  @override
  String get codeTableCodeHint => 'Code';

  @override
  String get codeTableReplacementHint => 'Ersetzung  (Var. 1 | Var. 2)';

  @override
  String get copyIssueSourceMissing => 'Quelldatei nicht gefunden';

  @override
  String get copyIssueSourceBusy =>
      'Eben erst geändert (wird noch geschrieben?). Nicht kopiert, importiere gleich noch einmal';

  @override
  String copyIssueNotPlainFile(String path) {
    return 'Am Ziel liegt schon etwas anderes als eine Datei: $path';
  }

  @override
  String copyIssueDiffers(String path) {
    return 'Am Ziel liegt schon eine andere Datei: $path';
  }

  @override
  String copyIssueHashMismatch(String path) {
    return 'Prüfsumme stimmt nach dem Kopieren nicht: $path';
  }

  @override
  String get copyIssueSourceChanged =>
      'Quelldatei hat sich beim Kopieren geändert (wird noch geschrieben?)';

  @override
  String copyIssueAppeared(String path) {
    return 'Beim Kopieren ist am Ziel eine andere Datei aufgetaucht: $path';
  }

  @override
  String copyIssueDriveGone(String path) {
    return 'Das Ziellaufwerk ist nicht mehr verbunden ($path)';
  }

  @override
  String get copyIssueStalled =>
      'Keine Antwort mehr (Laufwerk getrennt oder Netzlaufwerk hängt?)';

  @override
  String get copyIssueAbandoned =>
      'Mitten im Kopieren abgebrochen. Prüfe diese Datei, bevor du dich auf sie verlässt';

  @override
  String get copyIssueStopped => 'Kopieren unerwartet beendet';

  @override
  String copyIssueDarktableClash(String path) {
    return 'Eine darktable-Version würde zu $path gehören.';
  }

  @override
  String get scanProblemStalled => 'keine Antwort vom Gerät';

  @override
  String get scanProblemEmpty =>
      'Keine Dateien zum Prüfen. Ist das Laufwerk verbunden?';

  @override
  String get trashErrorGioMissing =>
      '`gio` wurde nicht gefunden. Installiere glib2 (gvfs), um den Papierkorb zu nutzen.';

  @override
  String trashErrorToolFailed(String tool, String error) {
    return '$tool ließ sich nicht starten: $error';
  }

  @override
  String deliveryErrorConnect(String address, String error) {
    return 'Keine Verbindung zu $address: $error';
  }

  @override
  String deliveryErrorTls(String host, String error) {
    return 'Verschlüsselte Verbindung (TLS) zu $host fehlgeschlagen: $error';
  }

  @override
  String deliveryErrorLogin(String host) {
    return '$host hat die Anmeldung abgelehnt';
  }

  @override
  String deliveryErrorRefused(String host, String step) {
    return '$host hat $step abgelehnt';
  }

  @override
  String deliveryErrorCreateFolder(String folder, String host) {
    return '„$folder“ konnte auf $host nicht angelegt werden';
  }

  @override
  String deliveryErrorUpload(String file, String host, String error) {
    return '„$file“ konnte nicht zu $host hochgeladen werden: $error';
  }

  @override
  String deliveryErrorKeyFile(String path, String error) {
    return 'Schlüssel „$path“ nicht lesbar: $error';
  }

  @override
  String deliveryErrorConnectionLost(String host) {
    return 'Verbindung zu $host abgebrochen';
  }

  @override
  String deliveryErrorTimeout(String host) {
    return '$host hat nicht rechtzeitig geantwortet';
  }

  @override
  String get approvalExportTitle => 'Fotos exportieren?';

  @override
  String get approvalMoveTitle => 'Fotos verschieben?';

  @override
  String get approvalCopyTitle => 'Fotos kopieren?';

  @override
  String get approvalUploadTitle => 'Zu ContactSheet hochladen?';

  @override
  String approvalFrom(String folder, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return 'Von: $folder, $count $_temp0';
  }

  @override
  String approvalFromWithSidecars(String folder, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fotos',
      one: 'Foto',
    );
    return 'Von: $folder, $count $_temp0 mit Sidecars';
  }

  @override
  String approvalTo(String destination) {
    return 'Nach: $destination';
  }

  @override
  String approvalExportAsOriginalSize(String format, int quality) {
    return 'Als: $format, Originalgröße, Qualität $quality';
  }

  @override
  String approvalExportAsLongEdge(String format, int pixels, int quality) {
    return 'Als: $format, lange Kante $pixels px, Qualität $quality';
  }

  @override
  String approvalReplacesFiles(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dateien',
      one: 'Datei',
    );
    return 'Ersetzt dort $count $_temp0: $names';
  }

  @override
  String approvalOriginalsLeave(String folder) {
    return 'Die Originale werden aus $folder entfernt.';
  }

  @override
  String approvalUploadButton(int count) {
    return '$count hochladen';
  }

  @override
  String approvalNewGalleries(String path) {
    return 'Neu: $path';
  }

  @override
  String approvalNewGalleriesReview(String path) {
    return 'Neu: $path (Review)';
  }
}
