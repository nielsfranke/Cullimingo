// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Cullimingo';

  @override
  String get windowMinimize => 'Réduire';

  @override
  String get windowMaximize => 'Agrandir';

  @override
  String get windowRestore => 'Restaurer';

  @override
  String get windowClose => 'Fermer la fenêtre';

  @override
  String get settingsSystemTitleBar =>
      'Utiliser la barre de titre du système au prochain démarrage';

  @override
  String get commonCancel => 'Annuler';

  @override
  String get commonApply => 'Appliquer';

  @override
  String get commonOk => 'OK';

  @override
  String get commonClose => 'Fermer';

  @override
  String get commonChooseEllipsis => 'Choisir…';

  @override
  String get commonRemove => 'Retirer';

  @override
  String get commonAdd => 'Ajouter';

  @override
  String get filePickerApplications => 'Applications';

  @override
  String get filePickerPrograms => 'Programmes';

  @override
  String get promptNameDefaultHint => 'Nom du client ou de la commande';

  @override
  String get discardChangesTitle => 'Abandonner les modifications ?';

  @override
  String get discardChangesBody =>
      'Vos modifications n’ont pas été enregistrées.';

  @override
  String get discardChangesDiscard => 'Abandonner';

  @override
  String get discardChangesKeepEditing => 'Continuer';

  @override
  String get copyFilePathTooltip => 'Copier le chemin du fichier';

  @override
  String get colorLabelNone => 'Aucun';

  @override
  String get colorLabelRed => 'Rouge';

  @override
  String get colorLabelYellow => 'Jaune';

  @override
  String get colorLabelGreen => 'Vert';

  @override
  String get colorLabelBlue => 'Bleu';

  @override
  String get colorLabelPurple => 'Violet';

  @override
  String get filmstripPositionBottom => 'En bas';

  @override
  String get filmstripPositionLeft => 'À gauche';

  @override
  String get filmstripPositionRight => 'À droite';

  @override
  String get perfPresetLeanLabel => 'Léger';

  @override
  String get perfPresetLeanBlurb => 'Moins de mémoire, vignettes moins nettes';

  @override
  String get perfPresetBalancedLabel => 'Équilibré';

  @override
  String get perfPresetBalancedBlurb =>
      'Vignettes nettes, mémoire adaptée à la RAM';

  @override
  String get perfPresetMaxLabel => 'Maximal';

  @override
  String get perfPresetMaxBlurb =>
      'Garde le plus en mémoire, retour en arrière le plus rapide';

  @override
  String get perfPresetRecommended => 'Recommandé';

  @override
  String perfPresetDetails(String blurb, int thumbPx, int ramMb) {
    return '$blurb  ·  $thumbPx px · $ramMb Mo';
  }

  @override
  String get updateFailureNetwork =>
      'Impossible de télécharger la mise à jour. Vérifiez la connexion.';

  @override
  String get updateFailureManifest =>
      'Cette version ne contient aucune information de mise à jour.';

  @override
  String get updateFailureNoPackage =>
      'Cette version ne propose aucun paquet pour votre installation.';

  @override
  String get updateFailureSignature =>
      'La signature de la mise à jour n’est pas valide. Elle n’a pas été installée.';

  @override
  String get updateFailureDisk =>
      'Impossible d’enregistrer la mise à jour. Le disque est-il plein ?';

  @override
  String get updateFailurePermission =>
      'Cullimingo n’a pas le droit de se remplacer dans son dossier.';

  @override
  String get destCheckNotResponding =>
      'La destination ne répond pas (disque déconnecté ou partage réseau bloqué ?).';

  @override
  String destCheckDriveDisconnectedRechoose(
    String folderName,
    String mountPoint,
  ) {
    return '$folderName : le disque n’est pas connecté (attendu sous $mountPoint). Connectez-le, ou choisissez à nouveau le dossier s’il a été déplacé.';
  }

  @override
  String destCheckDriveDisconnectedRetry(String folderName, String mountPoint) {
    return '$folderName : le disque n’est pas connecté (attendu sous $mountPoint). Connectez-le et réessayez.';
  }

  @override
  String destCheckFolderNotFound(String folderName, String fullPath) {
    return '$folderName : dossier introuvable ($fullPath). Le disque est-il connecté ?';
  }

  @override
  String destCheckNotEnoughSpace(
    String mountPoint,
    String needed,
    String available,
  ) {
    return 'Espace insuffisant sur $mountPoint : $needed nécessaires, $available libres.';
  }

  @override
  String get logsScreenTitle => 'Journaux de Cullimingo';

  @override
  String get aboutLegalese => 'Open source · github.com/nielsfranke/Cullimingo';

  @override
  String get aboutDescription =>
      'Une application rapide et multiplateforme pour trier vos photos. Importer, trier, filtrer, exporter, transmettre : la vitesse avant tout.';

  @override
  String get settingsTitle => 'Réglages';

  @override
  String get settingsTabGeneral => 'Général';

  @override
  String get settingsTabMetadata => 'Métadonnées';

  @override
  String get settingsTabDelivery => 'Livraison';

  @override
  String get settingsTabAi => 'Accès IA';

  @override
  String get settingsTabAbout => 'À propos';

  @override
  String get settingsSectionPerformance => 'Performances';

  @override
  String get settingsPerformanceRestartNote =>
      'S’applique au prochain démarrage de Cullimingo.';

  @override
  String get settingsSectionInterface => 'Interface';

  @override
  String get settingsLanguageLabel => 'Langue';

  @override
  String get settingsLanguageSystem => 'Système';

  @override
  String get settingsTheme => 'Thème';

  @override
  String get themeDark => 'Sombre';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeSystem => 'Système';

  @override
  String get settingsPhotoBackground => 'Fond des photos';

  @override
  String get photoBackgroundStandard => 'Par défaut';

  @override
  String get photoBackgroundBlack => 'Noir';

  @override
  String get photoBackgroundDarkGrey => 'Gris foncé';

  @override
  String get photoBackgroundMiddleGrey => 'Gris moyen (50 %)';

  @override
  String get photoBackgroundLightGrey => 'Gris clair';

  @override
  String get photoBackgroundWhite => 'Blanc';

  @override
  String get settingsDefaultSort => 'Tri par défaut des nouveaux onglets';

  @override
  String get settingsShowTooltips => 'Afficher les info-bulles des boutons';

  @override
  String get settingsAutoAdvance =>
      'Passer à la photo suivante après une note ou un marqueur';

  @override
  String get settingsMarkConfirmation =>
      'Afficher une brève confirmation sur la loupe lors d’une annotation';

  @override
  String get settingsLoupeFilmstripPosition =>
      'Position du film fixe dans la loupe';

  @override
  String get settingsSectionRawJpegPairs => 'Paires RAW+JPEG';

  @override
  String get settingsPropagateMarksToPair =>
      'Appliquer notes, marqueurs et couleurs aux deux fichiers d’une paire';

  @override
  String get settingsSectionJpegMetadata => 'Métadonnées JPEG';

  @override
  String get settingsEmbedXmpInJpeg =>
      'Écrire aussi les notes, libellés et mots-clés dans les fichiers JPEG (pour Lightroom Classic)';

  @override
  String get settingsEmbedXmpInJpegNote =>
      'Lightroom Classic ignore les fichiers annexes .xmp des JPEG. Avec cette option, Cullimingo met aussi à jour le XMP de chaque JPEG que vous annotez. Les données d’image ne sont jamais recompressées et le fichier annexe est toujours écrit.';

  @override
  String get settingsSectionDarktable => 'darktable';

  @override
  String get settingsDarktableSidecars =>
      'Écrire les fichiers annexes au format lu par darktable';

  @override
  String get settingsDarktableSidecarsNote =>
      'Les annotations vont dans IMG_0001.CR2.xmp au lieu de IMG_0001.xmp, une photo rejetée reçoit la note -1 et les libellés de couleur deviennent ceux de darktable. darktable lit les fichiers annexes à l’importation d’un dossier : triez donc d’abord, puis importez (ou activez dans darktable la recherche des fichiers XMP mis à jour au démarrage). Lightroom et Capture One ne verront plus les nouvelles annotations des fichiers RAW.';

  @override
  String get settingsSectionExposureBrackets => 'Bracketing d’exposition';

  @override
  String get settingsPropagateMarksToStack =>
      'Appliquer notes, marqueurs et couleurs à tout le bracketing';

  @override
  String get settingsAutoExpandBrackets =>
      'Étendre automatiquement au bracketing entier les choix du client (Rechercher / ContactSheet)';

  @override
  String get settingsSectionIngest => 'Importation';

  @override
  String get settingsAutoOpenImportOnCard =>
      'Ouvrir l’importation dès qu’une carte mémoire est insérée';

  @override
  String get settingsSectionStartup => 'Démarrage';

  @override
  String get settingsReopenLastFolders =>
      'Rouvrir les derniers dossiers au démarrage';

  @override
  String get settingsCheckForUpdates =>
      'Rechercher les mises à jour au démarrage';

  @override
  String get settingsSectionCache => 'Cache';

  @override
  String get settingsClearCache => 'Vider le cache des vignettes';

  @override
  String get settingsCacheCleared => 'Cache des vignettes vidé';

  @override
  String get settingsSectionMetadataTemplates => 'Modèles de métadonnées';

  @override
  String settingsMetadataTemplatesNote(String exampleVars) {
    return 'Légende, crédit, lieu… à inscrire dans les photos, enregistrés sous forme de modèles nommés à choisir selon le client ou la commande. Utilisez des variables comme $exampleVars… et des codes de remplacement =code=. Le modèle actif s’applique avec le menu ⋮, la touche T ou automatiquement à l’importation.';
  }

  @override
  String get settingsNoSavedTemplates => 'Aucun modèle enregistré';

  @override
  String get settingsNewTemplate => 'Nouveau modèle';

  @override
  String get settingsRenameTemplate => 'Renommer le modèle';

  @override
  String get settingsDeleteTemplate => 'Supprimer le modèle';

  @override
  String get settingsSetUpTemplate => 'Créer un modèle…';

  @override
  String settingsEditTemplateWithCount(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'champs',
      one: 'champ',
    );
    return 'Modifier « $name » ($count $_temp0)…';
  }

  @override
  String get settingsCodeReplacements => 'Codes de remplacement…';

  @override
  String settingsCodeReplacementsCount(int count) {
    return 'Codes de remplacement ($count)…';
  }

  @override
  String get settingsHotCodes => 'Hot codes…';

  @override
  String settingsHotCodesCount(int count) {
    return 'Hot codes ($count)…';
  }

  @override
  String get settingsApplyTemplateOnIngest =>
      'Appliquer aux photos lors de l’importation';

  @override
  String get settingsSectionContactSheet => 'ContactSheet';

  @override
  String get settingsContactSheetUrlHint => 'https://contactsheet.example.com';

  @override
  String get settingsContactSheetTokenHint => 'Jeton d’accès (cs_pat_…)';

  @override
  String get settingsSectionSendToEditors => 'Envoyer vers un éditeur';

  @override
  String settingsSendToEditorsNote(String shortcut) {
    return 'Transmettez les photos sélectionnées à une autre application par un clic droit. Le premier éditeur s’ouvre avec $shortcut.';
  }

  @override
  String get settingsAddEditor => 'Ajouter un éditeur…';

  @override
  String get settingsEnterEditorCommand => 'Saisir une commande…';

  @override
  String get editorCommandTitle => 'Commande de l’éditeur';

  @override
  String get editorCommandNameHint => 'Nom dans le menu (facultatif)';

  @override
  String get editorCommandNote =>
      'Les chemins des photos sélectionnées sont ajoutés automatiquement à la fin, ou à la place de %f. Mettez les chemins contenant des espaces entre guillemets droits (\"). Les raccourcis comme ~ et les variables d’environnement ne fonctionnent pas ici.';

  @override
  String get editorCommandEmpty => 'Saisissez une commande.';

  @override
  String get editorCommandOpenQuote => 'Un guillemet n’est pas fermé.';

  @override
  String get editorCommandBatchFile =>
      'Les fichiers de commandes (.bat, .cmd) ne sont pas acceptés ici. Indiquez le programme lui-même.';

  @override
  String get editorCommandTwoPlaceholders =>
      'N’utilisez %f ou %F qu’une seule fois.';

  @override
  String get editorCommandDuplicate =>
      'Cette commande figure déjà dans la liste.';

  @override
  String get settingsAddStoreApp => 'Ajouter une app du Store…';

  @override
  String get settingsAddStoreAppTitle => 'Ajouter une app du Store';

  @override
  String get settingsNoStoreAppsFound =>
      'Aucune app du Store avec un alias de ligne de commande.';

  @override
  String get settingsSectionDeliveryServers => 'Serveurs de livraison';

  @override
  String get settingsDeliveryServersNote =>
      'Destinations FTP, FTPS et SFTP vers lesquelles l’exportation peut envoyer les photos (livraison aux agences). Les mots de passe sont conservés dans le trousseau du système, pas dans le fichier de réglages.';

  @override
  String get settingsEditServer => 'Modifier le serveur';

  @override
  String get settingsRemoveServer => 'Retirer le serveur';

  @override
  String get settingsAddServer => 'Ajouter un serveur…';

  @override
  String settingsVersionLine(String version) {
    return 'Cullimingo · Version $version';
  }

  @override
  String get settingsViewLogs => 'Voir les journaux';

  @override
  String get settingsShowLogFile => 'Afficher le fichier journal';

  @override
  String get settingsAboutAndLicenses => 'À propos et licences';

  @override
  String get mcpSectionTitle => 'Accès IA (MCP)';

  @override
  String get mcpSectionDescription =>
      'Permet à un assistant IA sur cet ordinateur (Claude Code, Codex, …) d’utiliser Cullimingo via MCP : ouvrir des dossiers, lister, sélectionner et annoter des photos, les envoyer vers ContactSheet ou récupérer les annotations. Accessible uniquement depuis cet ordinateur et avec la clé ci-dessous. Chaque envoi vous est d’abord soumis ici.';

  @override
  String get mcpEnableCheckbox =>
      'Autoriser les assistants IA à piloter Cullimingo';

  @override
  String get mcpPortLabel => 'Port';

  @override
  String mcpStatusListening(String url) {
    return 'À l’écoute sur $url';
  }

  @override
  String get mcpStatusStarting => 'Démarrage…';

  @override
  String mcpPortInUse(int port) {
    return 'Le port $port est occupé. Une autre fenêtre Cullimingo est-elle ouverte ? Choisissez un autre port.';
  }

  @override
  String get mcpCopyClaudeCodeCommand => 'Copier la commande Claude Code';

  @override
  String get mcpCopyJsonConfig => 'Copier la configuration JSON';

  @override
  String get mcpNewKey => 'Nouvelle clé';

  @override
  String get mcpCopiedClaudeCode =>
      'Commande Claude Code copiée. Elle contient la clé, ne la partagez pas.';

  @override
  String get mcpCopiedJsonConfig =>
      'Configuration JSON copiée. Elle contient la clé, ne la partagez pas.';

  @override
  String get mcpNewKeyNote =>
      'Nouvelle clé : les assistants connectés ne fonctionneront plus tant que vous n’aurez pas recopié la configuration.';

  @override
  String get approvalIntro =>
      'Un assistant IA connecté à Cullimingo demande ceci :';

  @override
  String approvalTimeoutNote(int seconds) {
    return 'Refus automatique après $seconds s.';
  }

  @override
  String get approvalDecline => 'Refuser';

  @override
  String get commonDelete => 'Supprimer';

  @override
  String get commonSave => 'Enregistrer';

  @override
  String get commonDone => 'Terminé';

  @override
  String get commonDismiss => 'Masquer';

  @override
  String get commonOpen => 'Ouvrir';

  @override
  String get commonImport => 'Importer';

  @override
  String get commonFind => 'Rechercher';

  @override
  String get commonGotIt => 'Compris';

  @override
  String get revealInFinder => 'Afficher dans le Finder';

  @override
  String get showInExplorer => 'Afficher dans l’Explorateur';

  @override
  String get showInFileManager => 'Afficher dans le gestionnaire de fichiers';

  @override
  String get sortCaptureTime => 'Date de prise de vue';

  @override
  String get sortModificationTime => 'Date de modification';

  @override
  String get sortFilename => 'Nom de fichier';

  @override
  String get sortRating => 'Note';

  @override
  String get sortColorClass => 'Libellé de couleur';

  @override
  String get sortCamera => 'Appareil photo';

  @override
  String get sortLens => 'Objectif';

  @override
  String get sortWidth => 'Largeur';

  @override
  String get sortHeight => 'Hauteur';

  @override
  String get sortByTooltip => 'Trier par';

  @override
  String get sortAscendingTooltip => 'Croissant';

  @override
  String get sortDescendingTooltip => 'Décroissant';

  @override
  String get topBarLibrary => 'Bibliothèque';

  @override
  String topBarPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return '$count $_temp0';
  }

  @override
  String topBarFindByFilenameTooltip(String shortcut) {
    return 'Rechercher par nom de fichier ($shortcut)';
  }

  @override
  String get topBarHideInfoTooltip => 'Masquer les infos (I)';

  @override
  String get topBarShowInfoTooltip => 'Afficher les infos (I)';

  @override
  String get topBarSubfoldersIncludedTooltip =>
      'Ouvrir un dossier : avec les sous-dossiers';

  @override
  String get topBarSubfoldersTopOnlyTooltip =>
      'Ouvrir un dossier : premier niveau seulement';

  @override
  String get topBarOpenFolder => 'Ouvrir un dossier';

  @override
  String topBarOpenFolderTooltip(String shortcut) {
    return 'Ouvrir un dossier ($shortcut)';
  }

  @override
  String get topBarShortcutsTooltip => 'Raccourcis clavier (?)';

  @override
  String get topBarMoreTooltip => 'Plus';

  @override
  String get moreCompareSelected => 'Comparer la sélection (C)';

  @override
  String get moreExpandBrackets => 'Étendre la sélection au bracketing (G)';

  @override
  String get moreApplyMarksToBracket =>
      'Appliquer les annotations à tout le bracketing';

  @override
  String get moreApplyMarksToPair =>
      'Appliquer les annotations à la paire RAW+JPEG';

  @override
  String get moreFindSimilar => 'Rechercher les photos similaires';

  @override
  String get moreClearSimilar => 'Supprimer les groupes similaires';

  @override
  String get moreEditKeywords => 'Modifier les mots-clés (K)';

  @override
  String get moreEditMetadata => 'Modifier les métadonnées (M)';

  @override
  String get moreApplyTemplate => 'Appliquer le modèle de métadonnées (T)';

  @override
  String get moreFillLocationFromGps => 'Renseigner le lieu par GPS';

  @override
  String get moreImportSelectionList => 'Importer une liste de sélection…';

  @override
  String get moreContactSheet => 'ContactSheet…';

  @override
  String moreRefreshFolder(String shortcut) {
    return 'Actualiser le dossier ($shortcut)';
  }

  @override
  String get moreResyncSidecars => 'Relire les fichiers annexes';

  @override
  String get moreFindOrphanedXmps => 'Rechercher les fichiers XMP orphelins…';

  @override
  String get moreWriteMarksIntoJpegs => 'Écrire les annotations dans les JPEG…';

  @override
  String moreDeleteRejected(String shortcut) {
    return 'Supprimer les photos rejetées… ($shortcut)';
  }

  @override
  String get syncIndicatorTooltip =>
      'Écriture des annotations dans les fichiers annexes XMP';

  @override
  String syncIndicatorText(int count) {
    return 'Écriture : $count…';
  }

  @override
  String get savedSelectionsTooltip => 'Sélections enregistrées';

  @override
  String get savedSelectionsSaveCurrent => 'Enregistrer la sélection actuelle…';

  @override
  String get tabBarOpenAnotherTooltip => 'Ouvrir un autre dossier';

  @override
  String get tabBarOpenOrRecentTooltip => 'Ouvrir un dossier / récents';

  @override
  String get tabBarOpenFolderEllipsis => 'Ouvrir un dossier…';

  @override
  String get emptyTagline =>
      'Ouvrez un dossier de RAW ou de JPEG pour commencer le tri';

  @override
  String emptyVersion(String version) {
    return 'Version $version';
  }

  @override
  String get noMatchesMessage => 'Aucune photo ne correspond au filtre actuel';

  @override
  String get noMatchesClearFilters => 'Effacer les filtres';

  @override
  String statusBarTotalPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return '$count $_temp0';
  }

  @override
  String statusBarFilteredOfTotal(int filtered, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return '$filtered sur $total $_temp0';
  }

  @override
  String statusBarSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'sélectionnées',
      one: 'sélectionnée',
    );
    return '$count $_temp0';
  }

  @override
  String statusBarSelectedHidden(int count, int hidden) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'sélectionnées',
      one: 'sélectionnée',
    );
    String _temp1 = intl.Intl.pluralLogic(
      hidden,
      locale: localeName,
      other: 'masquées',
      one: 'masquée',
    );
    return '$count $_temp0 ($hidden $_temp1 par le filtre)';
  }

  @override
  String statusBarSelectedBatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'sélectionnées',
      one: 'sélectionnée',
    );
    return '$count $_temp0 · Échap désélectionne';
  }

  @override
  String statusBarSelectedBatchHidden(int count, int hidden) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'sélectionnées',
      one: 'sélectionnée',
    );
    String _temp1 = intl.Intl.pluralLogic(
      hidden,
      locale: localeName,
      other: 'masquées',
      one: 'masquée',
    );
    return '$count $_temp0 ($hidden $_temp1 par le filtre) · Échap désélectionne';
  }

  @override
  String statusBarExportSelected(int count) {
    return 'Exporter la sélection ($count)';
  }

  @override
  String statusBarExportPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return 'Exporter $count $_temp0';
  }

  @override
  String statusBarExportTooltip(String shortcut) {
    return 'Exporter ($shortcut)';
  }

  @override
  String get jobVerbExporting => 'Exportation';

  @override
  String get jobVerbUploading => 'Envoi';

  @override
  String get jobVerbPreparing => 'Préparation';

  @override
  String get jobVerbRendering => 'Rendu';

  @override
  String get jobVerbPulling => 'Récupération';

  @override
  String get jobVerbApplying => 'Application';

  @override
  String get jobVerbFindingSimilar => 'Recherche des similaires';

  @override
  String get jobVerbCopying => 'Copie';

  @override
  String get jobVerbMoving => 'Déplacement';

  @override
  String jobProgressLabel(String verb, int done, int total) {
    return '$verb : $done sur $total…';
  }

  @override
  String get cullToolbarKeywordsTooltip => 'Mots-clés (K)';

  @override
  String cullToolbarKeywordsListTooltip(String keywords) {
    return 'Mots-clés : $keywords';
  }

  @override
  String get cullToolbarRotateLeft => 'Pivoter à gauche';

  @override
  String get cullToolbarRotateRight => 'Pivoter à droite';

  @override
  String cullToolbarRateN(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: 'étoiles',
      one: 'étoile',
    );
    return '$stars $_temp0';
  }

  @override
  String get cullToolbarPick => 'Marquée';

  @override
  String get cullToolbarPickShortcut => 'Marquée (P)';

  @override
  String get cullToolbarReject => 'Rejetée';

  @override
  String get cullToolbarRejectShortcut => 'Rejetée (X)';

  @override
  String cullToolbarColorWithKey(String color, String key) {
    return '$color ($key)';
  }

  @override
  String get photoCellXmpConflictTooltip =>
      'Fichier annexe modifié hors de Cullimingo (la version la plus récente est gardée)';

  @override
  String get photoCellCroppedTooltip => 'Recadrée dans Lightroom / Camera Raw';

  @override
  String get photoCellEditMetadataTooltip => 'Modifier les métadonnées';

  @override
  String contextMenuPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return '$count $_temp0';
  }

  @override
  String get contextMenuEditMetadata => 'Modifier les métadonnées…';

  @override
  String get contextMenuEditKeywords => 'Modifier les mots-clés…';

  @override
  String get contextMenuApplyTemplate => 'Appliquer le modèle de métadonnées';

  @override
  String get contextMenuExpandBrackets => 'Étendre la sélection au bracketing';

  @override
  String get contextMenuApplyMarksToBracket =>
      'Appliquer les annotations au bracketing';

  @override
  String get contextMenuStackAsBracket => 'Empiler comme bracketing';

  @override
  String get contextMenuRemoveFromBracket => 'Retirer du bracketing';

  @override
  String get contextMenuRename => 'Renommer…';

  @override
  String get contextMenuCopyToFolder => 'Copier vers un dossier…';

  @override
  String get contextMenuMoveToFolder => 'Déplacer vers un dossier…';

  @override
  String get contextMenuExport => 'Exporter…';

  @override
  String get contextMenuSendToContactSheet => 'Envoyer vers ContactSheet…';

  @override
  String get contextMenuPullFromContactSheet =>
      'Récupérer les annotations de ContactSheet…';

  @override
  String get contextMenuOpenInDefaultApp =>
      'Ouvrir dans l’application par défaut';

  @override
  String contextMenuOpenInEditor(String editor) {
    return 'Ouvrir dans $editor';
  }

  @override
  String get contextMenuDelete => 'Supprimer…';

  @override
  String get loupeCantDisplayFile => 'Impossible d’afficher ce fichier';

  @override
  String get loupeOpenInSystemPlayer => 'Ouvrir dans le lecteur du système';

  @override
  String get loupeHideCropOutline => 'Masquer le cadre de recadrage';

  @override
  String get loupeShowCropOutline => 'Afficher le cadre de recadrage';

  @override
  String get loupeCloseTooltip => 'Fermer la loupe (Échap)';

  @override
  String get loupeHideFilmstrip => 'Masquer le film fixe';

  @override
  String get loupeShowFilmstrip => 'Afficher le film fixe';

  @override
  String get loupeAnalysisOverlaysTooltip => 'Affichages d’analyse';

  @override
  String get loupeOverlayHistogram => 'Histogramme';

  @override
  String get loupeOverlayClipping => 'Alerte d’écrêtage';

  @override
  String get loupeOverlayFocusPeaking => 'Focus peaking';

  @override
  String get loupeZoomFit => 'Adapter';

  @override
  String get loupeFlashNoRating => 'Sans note';

  @override
  String get loupeFlashRejected => 'Rejetée';

  @override
  String get loupeFlashFlagCleared => 'Marqueur retiré';

  @override
  String get loupeFlashColorCleared => 'Couleur retirée';

  @override
  String compareTitle(int count) {
    return 'Comparer $count photos';
  }

  @override
  String get compareZoomLinkedTooltip =>
      'Zoom commun à toutes les photos. Cliquez pour zoomer séparément';

  @override
  String get compareZoomSeparateTooltip =>
      'Zoom propre à chaque photo. Cliquez pour les lier';

  @override
  String get compareHints =>
      'Molette : zoom · Z : adapter/100 % · glisser : déplacer · flèches : photo active · Échap : fermer';

  @override
  String get compareCloseTooltip => 'Fermer la comparaison (Échap)';

  @override
  String get compareRemoveTileTooltip => 'Retirer de la comparaison';

  @override
  String get similarityStrictLabel => 'Stricte';

  @override
  String get similarityStrictBlurb => 'Quasi-doublons seulement';

  @override
  String get similarityBalancedLabel => 'Équilibrée';

  @override
  String get similarityBalancedBlurb => 'Même sujet / rafale';

  @override
  String get similarityLooseLabel => 'Large';

  @override
  String get similarityLooseBlurb => 'Scènes similaires';

  @override
  String get findSimilarSensitivityLabel => 'Sensibilité';

  @override
  String get findSimilarConfirmButton => 'Rechercher';

  @override
  String get deleteRejectsTitle => 'Supprimer les photos rejetées';

  @override
  String deleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer $count photos',
      one: 'Supprimer la photo',
    );
    return '$_temp0';
  }

  @override
  String deleteRejectsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Placer $count photos rejetées dans la corbeille ?\n\nVous pourrez restaurer les originaux et leurs fichiers XMP principaux depuis la corbeille.',
      one:
          'Placer $count photo rejetée dans la corbeille ?\n\nVous pourrez restaurer l’original et son fichier XMP principal depuis la corbeille.',
    );
    return '$_temp0';
  }

  @override
  String deleteSelectedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Placer $count photos dans la corbeille ?\n\nVous pourrez restaurer les originaux et leurs fichiers XMP principaux depuis la corbeille.',
      one:
          'Placer $count photo dans la corbeille ?\n\nVous pourrez restaurer l’original et son fichier XMP principal depuis la corbeille.',
    );
    return '$_temp0';
  }

  @override
  String deleteDarktableDuplicatesWarning(int duplicates) {
    String _temp0 = intl.Intl.pluralLogic(
      duplicates,
      locale: localeName,
      other: 'duplicatas',
      one: 'duplicata',
    );
    return 'Retirer l’original affecte toutes ses versions darktable ($duplicates $_temp0). Les fichiers XMP numérotés restent dans le dossier. Pour retirer un seul duplicata, utilisez darktable.';
  }

  @override
  String get deleteMoveToTrashButton => 'Placer dans la corbeille';

  @override
  String get trashUnavailableTitle => 'Corbeille non disponible';

  @override
  String trashUnavailableDefaultReason(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count photos n’ont pas pu être placées dans la corbeille. Les fichiers sont peut-être ouverts dans une autre application, ou leur disque ou partage réseau n’a pas de corbeille.',
      one:
          '$count photo n’a pas pu être placée dans la corbeille. Le fichier est peut-être ouvert dans une autre application, ou son disque ou partage réseau n’a pas de corbeille.',
    );
    return '$_temp0';
  }

  @override
  String trashUnavailableFallbackOffer(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Les déplacer plutôt dans un dossier « $folder » à côté des photos ? Rien n’est supprimé : Cullimingo ignore ce dossier, et vous pouvez le vider ou en ressortir des photos quand vous voulez.',
      one:
          'La déplacer plutôt dans un dossier « $folder » à côté de la photo ? Rien n’est supprimé : Cullimingo ignore ce dossier, et vous pouvez le vider ou en ressortir des photos quand vous voulez.',
    );
    return '$_temp0';
  }

  @override
  String get trashUnavailableDeletePermanentlyEllipsis =>
      'Supprimer définitivement…';

  @override
  String trashUnavailableMoveToFolder(String folder) {
    return 'Déplacer vers $folder';
  }

  @override
  String deletePermanentlyTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return 'Supprimer définitivement $count $_temp0 ?';
  }

  @override
  String deletePermanentlyBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Les photos et leurs fichiers annexes .xmp sont supprimés immédiatement. Cette action est irréversible.',
      one:
          'La photo et son fichier annexe .xmp sont supprimés immédiatement. Cette action est irréversible.',
    );
    return '$_temp0';
  }

  @override
  String get deletePermanentlyButton => 'Supprimer définitivement';

  @override
  String get orphanXmpTitle => 'Fichiers XMP orphelins';

  @override
  String get orphanXmpScopeRecursive => 'Dossier et sous-dossiers';

  @override
  String get orphanXmpScopeTopOnly => 'Ce dossier uniquement';

  @override
  String get orphanXmpScanIncomplete =>
      'Analyse incomplète. Aucun résultat affiché.';

  @override
  String orphanXmpResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count fichiers n’ont pas de photo correspondante dans leur dossier.',
      one: '1 fichier n’a pas de photo correspondante dans son dossier.',
      zero: 'Aucun fichier XMP orphelin.',
    );
    return '$_temp0';
  }

  @override
  String get orphanXmpHintMoved =>
      'La photo a peut-être été déplacée, renommée ou placée dans la corbeille. Regardez aussi dans le dossier _Rejected.';

  @override
  String get orphanXmpMethodNote =>
      'Vérifie les fichiers annexes comme IMG.CR2.xmp et IMG_01.CR2.xmp. Les simples fichiers IMG.xmp sont ignorés. Aucun fichier n’est modifié.';

  @override
  String get orphanXmpCouldNotCheck =>
      'Impossible de vérifier le dossier. Réessayez.';

  @override
  String get orphanXmpChecking => 'Vérification des fichiers XMP…';

  @override
  String orphanXmpNoMatchOne(String filename) {
    return '$filename introuvable';
  }

  @override
  String orphanXmpNoMatchTwo(String filename, String originalFilename) {
    return '$filename et $originalFilename introuvables';
  }

  @override
  String get shortcutGroupRateFlagLabel => 'Notes, marqueurs et libellés';

  @override
  String get shortcutGroupViewSelect => 'Affichage et sélection';

  @override
  String get shortcutGroupLoupeOverlays => 'Affichages dans la loupe';

  @override
  String get shortcutGroupNavigationApp => 'Navigation et application';

  @override
  String get shortcutActionClearRating => 'Effacer la note';

  @override
  String get shortcutActionColorRed => 'Couleur : rouge';

  @override
  String get shortcutActionColorYellow => 'Couleur : jaune';

  @override
  String get shortcutActionColorGreen => 'Couleur : vert';

  @override
  String get shortcutActionColorBlue => 'Couleur : bleu';

  @override
  String get shortcutActionColorPurple => 'Couleur : violet';

  @override
  String get shortcutActionSelect => 'Sélectionner';

  @override
  String get shortcutActionLoupe => 'Loupe';

  @override
  String get shortcutActionCompare => 'Comparer la sélection';

  @override
  String get shortcutActionCompareBurst =>
      'Comparer le groupe de la photo active';

  @override
  String get shortcutActionInspector => 'Panneau d’infos';

  @override
  String get shortcutActionKeywords => 'Modifier les mots-clés';

  @override
  String get shortcutActionZoomToggle => 'Zoom loupe : adapter / 100 %';

  @override
  String get shortcutActionToggleHistogram => 'Loupe : histogramme';

  @override
  String get shortcutActionToggleClipping => 'Loupe : alerte d’écrêtage';

  @override
  String get shortcutActionToggleFocusPeaking => 'Loupe : focus peaking';

  @override
  String get shortcutActionZoomFit => 'Zoom loupe : adapter';

  @override
  String get shortcutActionZoom50 => 'Zoom loupe : 50 %';

  @override
  String get shortcutActionZoom100 => 'Zoom loupe : 100 %';

  @override
  String get shortcutActionZoom200 => 'Zoom loupe : 200 %';

  @override
  String get shortcutActionCycleFileType => 'Afficher : tout / RAW / JPEG';

  @override
  String get shortcutActionShowRawOnly => 'Afficher : RAW seulement';

  @override
  String get shortcutActionShowJpegOnly => 'Afficher : JPEG seulement';

  @override
  String get shortcutActionCyclePhotoBackground => 'Changer le fond des photos';

  @override
  String get shortcutActionStackBrackets =>
      'Empiler les bracketings (une photo par série)';

  @override
  String get shortcutKeyCtrl => 'Ctrl';

  @override
  String get shortcutKeyShift => 'Maj';

  @override
  String get shortcutKeyEsc => 'Échap';

  @override
  String get byteUnit => 'o';

  @override
  String get shortcutKeySpace => 'Espace';

  @override
  String get shortcutKeyBackspace => 'Retour arrière';

  @override
  String get shortcutKeyDelete => 'Suppr';

  @override
  String get shortcutKeyEnter => 'Entrée';

  @override
  String get shortcutKeyTab => 'Tab';

  @override
  String get shortcutKeyHome => 'Début';

  @override
  String get shortcutKeyEnd => 'Fin';

  @override
  String get shortcutKeyPageUp => 'Page préc.';

  @override
  String get shortcutKeyPageDown => 'Page suiv.';

  @override
  String get shortcutKeyDoubleClick => 'Double-clic';

  @override
  String get shortcutKeyHomeEnd => 'Début / Fin';

  @override
  String get shortcutKeyPageUpDown => 'Page préc. / suiv.';

  @override
  String get shortcutFixedMoveFocus => 'Déplacer le focus';

  @override
  String get shortcutFixedFirstLastPhoto => 'Première / dernière photo';

  @override
  String get shortcutFixedPageUpDown => 'Un écran vers le haut / bas';

  @override
  String get shortcutFixedDoubleClick => 'Ouvrir la loupe / lire la vidéo';

  @override
  String get shortcutFixedEnterLoupe => 'Loupe (l’ouvre aussi)';

  @override
  String get shortcutFixedPrevNextLoupe =>
      'Photo précédente / suivante dans la loupe';

  @override
  String get shortcutFixedEsc =>
      'Fermer loupe / comparaison, annuler recherche ou dialogue';

  @override
  String get shortcutFixedNewTab => 'Nouvel onglet';

  @override
  String get shortcutFixedCloseTab => 'Fermer l’onglet';

  @override
  String get shortcutFixedSelectAll => 'Tout sélectionner (filtré)';

  @override
  String get shortcutFixedRefreshFolder => 'Actualiser le dossier';

  @override
  String get shortcutFixedFindByFilename => 'Rechercher par nom de fichier';

  @override
  String get shortcutFixedExport => 'Exporter';

  @override
  String get shortcutFixedUndoMark => 'Annuler l’annotation';

  @override
  String get shortcutFixedRedoMark => 'Rétablir l’annotation';

  @override
  String get shortcutFixedDeleteRejected => 'Supprimer les photos rejetées…';

  @override
  String get shortcutFixedMetadataSaveNext =>
      'Métadonnées : enregistrer et photo suivante';

  @override
  String get shortcutFixedMetadataPrev => 'Métadonnées : photo précédente';

  @override
  String get shortcutFixedShowThisList => 'Afficher cette liste';

  @override
  String get shortcutsWelcomeTitle => 'Bienvenue dans Cullimingo';

  @override
  String get shortcutsDialogTitle => 'Raccourcis clavier';

  @override
  String get shortcutsCustomizeButton => 'Personnaliser…';

  @override
  String get shortcutsWelcomeIntro =>
      'Ici, le tri se fait surtout au clavier. L’essentiel pour commencer :';

  @override
  String get shortcutsWelcomeMove => 'Passer d’une photo à l’autre';

  @override
  String get shortcutsWelcomeRate => 'Donner de 1 à 5 étoiles';

  @override
  String get shortcutsWelcomePickReject => 'Marquée / rejetée';

  @override
  String get shortcutsWelcomeColors => 'Libellés de couleur';

  @override
  String get shortcutsWelcomeSelect => 'Ajouter à la sélection';

  @override
  String get shortcutsWelcomeLoupe => 'Ouvrir la loupe';

  @override
  String get shortcutsWelcomeFooter =>
      'Appuyez sur « ? » à tout moment pour la liste complète. « Personnaliser… » permet d’y changer les touches.';

  @override
  String get shortcutEditorTitle => 'Personnaliser les raccourcis';

  @override
  String shortcutEditorArmedPrompt(String action) {
    return 'Appuyez sur une touche pour « $action » (Échap pour annuler)';
  }

  @override
  String shortcutEditorIntro(String modifier) {
    return 'Cliquez sur une touche pour la changer. Les flèches, Début, Fin, Page préc., Page suiv., Échap, Entrée et les combinaisons avec $modifier sont fixes.';
  }

  @override
  String shortcutEditorReservedError(String key) {
    return '« $key » est réservée à la navigation et ne peut pas être attribuée.';
  }

  @override
  String shortcutEditorConflictError(String key, String action) {
    return '« $key » est déjà utilisée par « $action ».';
  }

  @override
  String get shortcutEditorResetDefaults => 'Réinitialiser';

  @override
  String get shortcutEditorPressKey => 'Touche…';

  @override
  String cullErrorPrefix(String error) {
    return 'Erreur : $error';
  }

  @override
  String noticeSidecarWriteError(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'annotations enregistrées',
      one: 'annotation enregistrée',
    );
    return '$count $_temp0, mais le fichier annexe .xmp n’a pas pu être écrit. Vérifiez que le dossier est accessible en écriture.';
  }

  @override
  String noticeUpdateAvailable(String version) {
    return 'Cullimingo $version est disponible.';
  }

  @override
  String get noticeInstallUpdate => 'Installer la mise à jour';

  @override
  String get noticeDownloadUpdate => 'Télécharger';

  @override
  String get noticeWhatsNew => 'Nouveautés';

  @override
  String get noticeDownloadPage => 'Page de téléchargement';

  @override
  String noticeDownloadingUpdate(String version, int percent) {
    return 'Téléchargement de Cullimingo $version… $percent %';
  }

  @override
  String noticeUpdateReady(String version) {
    return 'Cullimingo $version est prêt à être installé.';
  }

  @override
  String get noticeRestartNow => 'Redémarrer';

  @override
  String get noticeFolderUnavailable =>
      'Le dossier n’est plus disponible (éjecté ou supprimé)';

  @override
  String noticeCardDetected(String name) {
    return 'Carte « $name » détectée';
  }

  @override
  String noticeIngestTemplateStamped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos importées',
      one: 'photo importée',
    );
    return 'Modèle de métadonnées appliqué à $count $_temp0';
  }

  @override
  String get noticeSidecarsUpToDate => 'Les fichiers annexes sont déjà à jour';

  @override
  String noticeSidecarsUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos mises',
      one: 'photo mise',
    );
    return '$count $_temp0 à jour depuis le disque';
  }

  @override
  String noticeSidecarsUpdatedWithConflicts(int count, int conflicts) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos mises',
      one: 'photo mise',
    );
    String _temp1 = intl.Intl.pluralLogic(
      conflicts,
      locale: localeName,
      other: 'conflits',
      one: 'conflit',
    );
    return '$count $_temp0 à jour depuis le disque · $conflicts $_temp1';
  }

  @override
  String get noticeNoMarkedJpegs => 'Aucun JPEG annoté dans ce dossier';

  @override
  String get embedJpegsDialogTitle => 'Écrire les annotations dans les JPEG';

  @override
  String embedJpegsDialogBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Écrire la note, le libellé de couleur, le marqueur et les mots-clés dans $count fichiers JPEG, pour que Lightroom Classic puisse les lire ?\n\nLes fichiers originaux sont modifiés. Seuls ces champs sont mis à jour : les données d’image ne sont pas recompressées et les autres métadonnées restent telles quelles. Les fichiers annexes .xmp sont conservés.',
      one:
          'Écrire la note, le libellé de couleur, le marqueur et les mots-clés dans $count fichier JPEG, pour que Lightroom Classic puisse les lire ?\n\nLe fichier original est modifié. Seuls ces champs sont mis à jour : les données d’image ne sont pas recompressées et les autres métadonnées restent telles quelles. Le fichier annexe .xmp est conservé.',
    );
    return '$_temp0';
  }

  @override
  String get embedJpegsConfirmButton => 'Écrire les annotations';

  @override
  String noticeEmbeddedJpegs(int written) {
    return 'Annotations écrites dans $written JPEG';
  }

  @override
  String noticeUnchangedCount(int count) {
    return '$count sans changement';
  }

  @override
  String noticeFailedCount(int count) {
    return '$count en échec';
  }

  @override
  String get noticeNoMetadataTemplate =>
      'Aucun modèle de métadonnées. Ajoutez-en un dans les réglages';

  @override
  String get noticeSelectPhotosForTemplate =>
      'Sélectionnez les photos auxquelles appliquer le modèle';

  @override
  String noticeAppliedTemplate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return 'Modèle de métadonnées appliqué à $count $_temp0';
  }

  @override
  String get noticeGeocodeNoTargets =>
      'Sélectionnez des photos pour renseigner leur lieu par GPS';

  @override
  String noticeGeocodeWithoutGps(int count) {
    return '$count sans GPS';
  }

  @override
  String noticeGeocodeNoPlaceNearby(int count) {
    return '$count sans lieu à proximité';
  }

  @override
  String noticeGeocodeNoneFilled(String details) {
    return 'Aucun lieu renseigné : $details';
  }

  @override
  String noticeGeocodeFilled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return 'Lieu renseigné pour $count $_temp0';
  }

  @override
  String noticeSavedFoldersMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'dossiers enregistrés ne sont plus disponibles',
      one: 'dossier enregistré n’est plus disponible',
    );
    return '$count $_temp0';
  }

  @override
  String get noticeRefreshUnavailable =>
      'Actualisation impossible : le dossier est absent ou vide. La carte ou le disque est-il connecté ? Rien n’a été retiré.';

  @override
  String noticeRefreshUnreadable(int added, int unreadable) {
    String _temp0 = intl.Intl.pluralLogic(
      added,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    String _temp1 = intl.Intl.pluralLogic(
      unreadable,
      locale: localeName,
      other: 'éléments',
      one: 'élément',
    );
    String _temp2 = intl.Intl.pluralLogic(
      unreadable,
      locale: localeName,
      other: 'sont illisibles',
      one: 'est illisible',
    );
    return 'Actualisé : +$added $_temp0, mais $unreadable $_temp1 du dossier $_temp2. Rien n’a été retiré. Vérifiez la carte ou le disque et ses autorisations.';
  }

  @override
  String get noticeFolderUpToDate => 'Dossier à jour';

  @override
  String noticeRefreshedSummary(String details) {
    return 'Actualisé : $details';
  }

  @override
  String noticeRefreshAddedRemovedPhotos(int added, int removed) {
    return '+$added / −$removed photos';
  }

  @override
  String noticeRefreshChangedFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'modifiées',
      one: 'modifiée',
    );
    return '$count $_temp0';
  }

  @override
  String noticeRefreshMarksFromDisk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'annotations lues',
      one: 'annotation lue',
    );
    return '$count $_temp0 sur le disque';
  }

  @override
  String noticeRefreshConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'conflits',
      one: 'conflit',
    );
    return '$count $_temp0';
  }

  @override
  String noticeSyncedSummary(String details) {
    return 'Synchronisé : $details';
  }

  @override
  String noticeSyncAddedRemovedFiles(int added, int removed) {
    return '+$added / −$removed fichiers';
  }

  @override
  String noticeSyncUnreadableItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'éléments illisibles',
      one: 'élément illisible',
    );
    return '$count $_temp0';
  }

  @override
  String get filePickerLists => 'Listes';

  @override
  String noticeSelectedFromFile(int matched, int total, String fileName) {
    String _temp0 = intl.Intl.pluralLogic(
      matched,
      locale: localeName,
      other: 'sélectionnées',
      one: 'sélectionnée',
    );
    return '$matched sur $total $_temp0 d’après $fileName';
  }

  @override
  String noticeSelectedFromFileWithBrackets(
    int matched,
    int total,
    String fileName,
    int extra,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      matched,
      locale: localeName,
      other: 'sélectionnées',
      one: 'sélectionnée',
    );
    return '$matched sur $total $_temp0 d’après $fileName (+$extra du bracketing)';
  }

  @override
  String noticeSelectedByNames(int matched, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      matched,
      locale: localeName,
      other: 'photos sélectionnées',
      one: 'photo sélectionnée',
    );
    String _temp1 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'noms',
      one: 'nom',
    );
    return '$matched $_temp0 pour $total $_temp1';
  }

  @override
  String noticeSelectedByNamesWithBrackets(int matched, int total, int extra) {
    String _temp0 = intl.Intl.pluralLogic(
      matched,
      locale: localeName,
      other: 'photos sélectionnées',
      one: 'photo sélectionnée',
    );
    String _temp1 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'noms',
      one: 'nom',
    );
    return '$matched $_temp0 pour $total $_temp1 (+$extra du bracketing)';
  }

  @override
  String get noticeSelectPhotosFirst => 'Sélectionnez d’abord des photos';

  @override
  String get noticeNoBracketMembersToAdd =>
      'Aucune photo de bracketing à ajouter';

  @override
  String noticeExpandedBrackets(int before, int after) {
    return 'Sélection étendue : $before → $after photos';
  }

  @override
  String get noticeNoBracketSiblings => 'Aucune autre photo dans ce bracketing';

  @override
  String noticeAppliedMarksToBracket(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return 'Annotations appliquées à $count $_temp0 du bracketing';
  }

  @override
  String get noticeSelectTwoToStack =>
      'Sélectionnez au moins 2 photos à empiler';

  @override
  String noticeStackedPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos empilées',
      one: 'photo empilée',
    );
    return '$count $_temp0';
  }

  @override
  String get noticeSelectPhotosToUnstack =>
      'Sélectionnez les photos à retirer de la pile';

  @override
  String noticeUnstackedPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos retirées',
      one: 'photo retirée',
    );
    return '$count $_temp0 de la pile';
  }

  @override
  String get findOnlyRawsTitle => 'RAW seulement (ignorer les JPEG jumeaux)';

  @override
  String get findOnlyRawsSubtitle =>
      'Si un nom existe en RAW et en JPEG, seul le RAW est sélectionné. Un JPEG sans RAW est tout de même sélectionné.';

  @override
  String get findByListTitle => 'Rechercher par nom de fichier';

  @override
  String get findByListDescription =>
      'Collez une liste de noms de fichiers (de Capture One, Lightroom ou ContactSheet). Tous les séparateurs conviennent et l’extension est facultative : une liste de JPEG sélectionne aussi vos RAW.';

  @override
  String get findByListHint => '_AIV9551 _AIV9555 _AIV9562 …';

  @override
  String get importListTitle => 'Importer une liste de sélection';

  @override
  String importListSummary(int count, String fileName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'noms',
      one: 'nom',
    );
    return '$count $_temp0 dans $fileName.';
  }

  @override
  String get noticeSelectPhotosToSave =>
      'Sélectionnez d’abord des photos pour enregistrer une sélection';

  @override
  String get saveSelectionTitle => 'Enregistrer la sélection';

  @override
  String get saveSelectionHint => 'Nom de la sélection';

  @override
  String noticeSavedSelection(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return '« $name » enregistrée ($count $_temp0)';
  }

  @override
  String noticeLoadedSelection(String name, int count) {
    return '« $name » chargée ($count)';
  }

  @override
  String noticeDeletedSelection(String name) {
    return '« $name » supprimée';
  }

  @override
  String get noticeNoRejectedPhotos => 'Aucune photo rejetée dans ce dossier';

  @override
  String noticeMovedToTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos placées',
      one: 'photo placée',
    );
    return '$count $_temp0 dans la corbeille';
  }

  @override
  String noticeMovedToRejectedFolder(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos déplacées',
      one: 'photo déplacée',
    );
    return '$count $_temp0 vers $folder';
  }

  @override
  String noticeDeletedPermanently(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos supprimées',
      one: 'photo supprimée',
    );
    return '$count $_temp0 définitivement';
  }

  @override
  String get noticeRenameCannotCheckSidecars =>
      'Impossible de vérifier tous les fichiers annexes. Vérifiez l’accès au dossier avant de renommer.';

  @override
  String noticeRenamedPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos renommées',
      one: 'photo renommée',
    );
    return '$count $_temp0';
  }

  @override
  String noticeOpeningInEditor(int count, String editor) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return 'Ouverture de $count $_temp0 dans $editor';
  }

  @override
  String noticeCouldNotOpenEditor(String editor, String error) {
    return 'Impossible d’ouvrir $editor : $error';
  }

  @override
  String get noticeNoEditorsConfigured =>
      'Aucun éditeur configuré. Ajoutez-en un dans les réglages';

  @override
  String noticePerformanceChanged(String preset) {
    return 'Performances réglées sur « $preset ». Redémarrez Cullimingo pour appliquer';
  }

  @override
  String get noticeOpenFolderWithPhotosFirst =>
      'Ouvrez d’abord un dossier contenant des photos';

  @override
  String get noticeClearedSimilar => 'Groupes similaires supprimés';

  @override
  String get noticeNothingToUndo => 'Rien à annuler';

  @override
  String get noticeNothingToRedo => 'Rien à rétablir';

  @override
  String noticeUndidRating(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Note annulée ($count photos)',
      one: 'Note annulée',
    );
    return '$_temp0';
  }

  @override
  String noticeRedidRating(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Note rétablie ($count photos)',
      one: 'Note rétablie',
    );
    return '$_temp0';
  }

  @override
  String noticeUndidFlag(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Marqueur annulé ($count photos)',
      one: 'Marqueur annulé',
    );
    return '$_temp0';
  }

  @override
  String noticeRedidFlag(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Marqueur rétabli ($count photos)',
      one: 'Marqueur rétabli',
    );
    return '$_temp0';
  }

  @override
  String noticeUndidColorLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Libellé de couleur annulé ($count photos)',
      one: 'Libellé de couleur annulé',
    );
    return '$_temp0';
  }

  @override
  String noticeRedidColorLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Libellé de couleur rétabli ($count photos)',
      one: 'Libellé de couleur rétabli',
    );
    return '$_temp0';
  }

  @override
  String noticeUndidRotation(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rotation annulée ($count photos)',
      one: 'Rotation annulée',
    );
    return '$_temp0';
  }

  @override
  String noticeRedidRotation(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rotation rétablie ($count photos)',
      one: 'Rotation rétablie',
    );
    return '$_temp0';
  }

  @override
  String noticeUndidStack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Empilement annulé ($count photos)',
      one: 'Empilement annulé',
    );
    return '$_temp0';
  }

  @override
  String noticeRedidStack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Empilement rétabli ($count photos)',
      one: 'Empilement rétabli',
    );
    return '$_temp0';
  }

  @override
  String noticeUndidUnstack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Retrait de la pile annulé ($count photos)',
      one: 'Retrait de la pile annulé',
    );
    return '$_temp0';
  }

  @override
  String noticeRedidUnstack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Retrait de la pile rétabli ($count photos)',
      one: 'Retrait de la pile rétabli',
    );
    return '$_temp0';
  }

  @override
  String get noticeShowingAllFiles => 'Tous les fichiers affichés';

  @override
  String get noticeShowingRawOnly => 'RAW seulement';

  @override
  String get noticeShowingJpegOnly => 'JPEG seulement';

  @override
  String get noticeNoExposureBrackets =>
      'Aucun bracketing d’exposition dans ce dossier';

  @override
  String get noticeBracketsStacked =>
      'Bracketings empilés : une photo par série';

  @override
  String get noticeShowingEveryBracketFrame =>
      'Toutes les photos des bracketings affichées';

  @override
  String get noticeSelectTwoToCompare =>
      'Sélectionnez au moins 2 photos à comparer';

  @override
  String get noticePhotoNotInGroup => 'Cette photo n’appartient à aucun groupe';

  @override
  String noticeExportedPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos exportées',
      one: 'photo exportée',
    );
    return '$count $_temp0';
  }

  @override
  String noticeExportedPhotosWithFailed(int count, int failed) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos exportées',
      one: 'photo exportée',
    );
    return '$count $_temp0 · $failed en échec';
  }

  @override
  String get noticeExportCancelled => 'Exportation annulée';

  @override
  String get noticeNothingRenderedToUpload => 'Aucun rendu à envoyer';

  @override
  String noticeDeliveryFailed(String error) {
    return 'Échec de la livraison : $error';
  }

  @override
  String noticeDeliveredPhotos(int count, String server) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos livrées',
      one: 'photo livrée',
    );
    return '$count $_temp0 à $server';
  }

  @override
  String noticeFailedToRender(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'rendues',
      one: 'rendue',
    );
    return '$count non $_temp0';
  }

  @override
  String noticeFailedToUpload(int count, String error) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'envoyées',
      one: 'envoyée',
    );
    return '$count non $_temp0 ($error)';
  }

  @override
  String get noticeRetryFailed => 'Réessayer les échecs';

  @override
  String get noticeTransferAlreadyStarting =>
      'Une copie ou un déplacement est déjà en cours de démarrage';

  @override
  String noticeMoveNotStarted(String problems) {
    return 'Déplacement non lancé : $problems';
  }

  @override
  String noticeCopyNotStarted(String problems) {
    return 'Copie non lancée : $problems';
  }

  @override
  String noticeMovedPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos déplacées',
      one: 'photo déplacée',
    );
    return '$count $_temp0';
  }

  @override
  String noticeCopiedPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos copiées',
      one: 'photo copiée',
    );
    return '$count $_temp0';
  }

  @override
  String noticeTransferSkippedNameInUse(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ignorées',
      one: 'ignorée',
    );
    return '$count $_temp0 (nom déjà utilisé)';
  }

  @override
  String noticeTransferStillBeingWritten(int count) {
    return '$count en cours d’écriture (réessayez)';
  }

  @override
  String get noticeTransferCancelled => 'Transfert annulé';

  @override
  String noticeCsSentPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos envoyées',
      one: 'photo envoyée',
    );
    return '$count $_temp0 vers ContactSheet';
  }

  @override
  String noticeCsSentPhotosNamed(int count, String gallery) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos envoyées',
      one: 'photo envoyée',
    );
    return '$count $_temp0 vers ContactSheet · « $gallery »';
  }

  @override
  String get noticeCsCopyLink => 'Copier le lien';

  @override
  String get noticeCsGalleryLinkCopied => 'Lien de la galerie copié';

  @override
  String noticeCsSendFailed(String error) {
    return 'Échec de l’envoi : $error';
  }

  @override
  String get noticeCsBusy => 'Un échange avec ContactSheet est déjà en cours';

  @override
  String get noticeCsSendCancelled => 'Transfert annulé';

  @override
  String noticeCsPullNoMatchingMarks(String filter, String gallery) {
    String _temp0 = intl.Intl.selectLogic(
      filter,
      {
        'liked':
            'Aucune photo aimée par le client ne correspond dans « $gallery »',
        'rated': 'Aucune note du client ne correspond dans « $gallery »',
        'red': 'Aucun libellé rouge du client ne correspond dans « $gallery »',
        'yellow':
            'Aucun libellé jaune du client ne correspond dans « $gallery »',
        'green': 'Aucun libellé vert du client ne correspond dans « $gallery »',
        'blue': 'Aucun libellé bleu du client ne correspond dans « $gallery »',
        'other': 'Aucune annotation du client ne correspond dans « $gallery »',
      },
    );
    return '$_temp0';
  }

  @override
  String noticeCsPulledPhotosPart(String filter, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos aimées',
      one: 'photo aimée',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos notées',
      one: 'photo notée',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos rouges',
      one: 'photo rouge',
    );
    String _temp3 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos jaunes',
      one: 'photo jaune',
    );
    String _temp4 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos vertes',
      one: 'photo verte',
    );
    String _temp5 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos bleues',
      one: 'photo bleue',
    );
    String _temp6 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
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
      other: 'photos aimées',
      one: 'photo aimée',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos notées',
      one: 'photo notée',
    );
    String _temp2 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos rouges',
      one: 'photo rouge',
    );
    String _temp3 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos jaunes',
      one: 'photo jaune',
    );
    String _temp4 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos vertes',
      one: 'photo verte',
    );
    String _temp5 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos bleues',
      one: 'photo bleue',
    );
    String _temp6 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    String _temp7 = intl.Intl.selectLogic(
      filter,
      {
        'liked': '$count $_temp0 (+$extra du bracketing)',
        'rated': '$count $_temp1 (+$extra du bracketing)',
        'red': '$count $_temp2 (+$extra du bracketing)',
        'yellow': '$count $_temp3 (+$extra du bracketing)',
        'green': '$count $_temp4 (+$extra du bracketing)',
        'blue': '$count $_temp5 (+$extra du bracketing)',
        'other': '$count $_temp6 (+$extra du bracketing)',
      },
    );
    return '$_temp7';
  }

  @override
  String noticeCsPulledCollectionsPart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'collections',
      one: 'collection',
    );
    return '$count $_temp0';
  }

  @override
  String noticeCsPulledSummary(String details, String gallery) {
    return 'Récupéré depuis « $gallery » : $details';
  }

  @override
  String noticeCsPullFailed(String error) {
    return 'Échec de la récupération : $error';
  }

  @override
  String noticeFindSimilarNone(String sensitivity) {
    return 'Aucune photo similaire (sensibilité : $sensitivity)';
  }

  @override
  String noticeFindSimilarFound(int groups, int photos, String sensitivity) {
    String _temp0 = intl.Intl.pluralLogic(
      groups,
      locale: localeName,
      other: 'groupes similaires',
      one: 'groupe similaire',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return '$groups $_temp0, $photos $_temp1 · $sensitivity (filtre « Similaires »)';
  }

  @override
  String noticeFindSimilarFailed(String error) {
    return 'Échec de la recherche des photos similaires : $error';
  }

  @override
  String get commonClear => 'Effacer';

  @override
  String get commonEdit => 'Modifier';

  @override
  String get commonBrowseEllipsis => 'Parcourir…';

  @override
  String get filterSimilar => 'Similaires';

  @override
  String get filterBursts => 'Rafales';

  @override
  String filterAllCount(int count) {
    return 'Toutes ($count)';
  }

  @override
  String filterSelectedCount(int count) {
    return 'Sélectionnées ($count)';
  }

  @override
  String filterPicksCount(int count) {
    return 'Marquées ($count)';
  }

  @override
  String filterRejectedCount(int count) {
    return 'Rejetées ($count)';
  }

  @override
  String filterUnflaggedCount(int count) {
    return 'Neutres ($count)';
  }

  @override
  String filterUnratedCount(int count) {
    return 'Sans note ($count)';
  }

  @override
  String get filterMetadataMenu => 'Métadonnées';

  @override
  String filterKeywordedCount(int count) {
    return 'Avec mots-clés ($count)';
  }

  @override
  String filterNeedsCaptionCount(int count) {
    return 'Sans légende ($count)';
  }

  @override
  String get filterGroupingMenu => 'Groupes';

  @override
  String filterGroupWithCount(String label, int count) {
    return '$label ($count)';
  }

  @override
  String filterStackBracketsCount(int count) {
    return 'Empiler les bracketings ($count)';
  }

  @override
  String filterHideJpegCount(int count) {
    return 'Masquer les JPEG ($count)';
  }

  @override
  String get filterAllFileTypes => 'Tous les types de fichiers';

  @override
  String filterRawOnlyCount(int count) {
    return 'RAW seulement ($count)';
  }

  @override
  String filterJpegOnlyCount(int count) {
    return 'JPEG seulement ($count)';
  }

  @override
  String get filterSearchHint => 'Nom de fichier…';

  @override
  String get filterRatingAtLeast => '≥ Au moins';

  @override
  String get filterRatingExactly => '= Exactement';

  @override
  String get filterRatingGreaterThan => '> Plus de';

  @override
  String filterRatingTooltip(String comparison, int star) {
    return 'Note $comparison $star';
  }

  @override
  String filterColorActiveTooltip(String color) {
    return 'Libellé $color : seules ces photos sont affichées';
  }

  @override
  String filterColorInactiveTooltip(String color) {
    return 'Filtrer par libellé : $color';
  }

  @override
  String get filterPresetsTooltip => 'Filtres enregistrés';

  @override
  String get filterSaveCurrent => 'Enregistrer le filtre actuel…';

  @override
  String get filterSavePresetTitle => 'Enregistrer le filtre';

  @override
  String get filterPresetNameHint => 'Nom du filtre';

  @override
  String get inspectorTitle => 'Infos';

  @override
  String get inspectorHideTooltip => 'Masquer le panneau d’infos (I)';

  @override
  String get inspectorSectionMarks => 'Annotations';

  @override
  String get inspectorNoMarks => 'Aucune annotation';

  @override
  String get inspectorSectionIptc => 'IPTC';

  @override
  String get inspectorNoCaptionOrCredit => 'Ni légende ni crédit';

  @override
  String get inspectorAddFieldTooltip => 'Ajouter un champ de métadonnées';

  @override
  String get inspectorAddFieldButton => '+ Ajouter un champ';

  @override
  String get inspectorTableLocationsShown => 'Lieux représentés';

  @override
  String get inspectorTableArtwork => 'Œuvre ou objet';

  @override
  String get inspectorTableImageCreators => 'Créateurs de l’image';

  @override
  String get inspectorTableCopyrightOwners => 'Titulaires du copyright';

  @override
  String get inspectorTableLicensors => 'Concédants de licence';

  @override
  String get inspectorTableRegistryEntries => 'Entrées de registre';

  @override
  String get inspectorSectionCamera => 'Appareil photo';

  @override
  String get inspectorFieldCamera => 'Appareil';

  @override
  String get inspectorFieldLens => 'Objectif';

  @override
  String get inspectorFieldExposure => 'Exposition';

  @override
  String get inspectorFieldAperture => 'Ouverture';

  @override
  String get inspectorFieldIso => 'ISO';

  @override
  String get inspectorFieldFocalLength => 'Focale';

  @override
  String get inspectorFieldExpComp => 'Corr. expo.';

  @override
  String get inspectorSectionImage => 'Image';

  @override
  String get inspectorFieldDimensions => 'Dimensions';

  @override
  String get inspectorFieldResolution => 'Résolution';

  @override
  String get inspectorFieldOrientation => 'Orientation';

  @override
  String get inspectorFieldCrop => 'Recadrage';

  @override
  String inspectorCroppedLr(String details) {
    return 'Recadrée (LR) · $details';
  }

  @override
  String get inspectorFieldCaptured => 'Prise de vue';

  @override
  String get inspectorNoPhotoSelected => 'Aucune photo sélectionnée';

  @override
  String get orientationNormal => 'Normale';

  @override
  String get orientationMirrored => 'En miroir';

  @override
  String get orientationRotated180 => 'Pivotée de 180°';

  @override
  String get orientationMirrored180 => 'En miroir, 180°';

  @override
  String get orientationMirrored90Ccw => 'En miroir, 90° à gauche';

  @override
  String get orientationRotated90Cw => 'Pivotée de 90° à droite';

  @override
  String get orientationMirrored90Cw => 'En miroir, 90° à droite';

  @override
  String get orientationRotated90Ccw => 'Pivotée de 90° à gauche';

  @override
  String get iptcGroupDescription => 'Description';

  @override
  String get iptcGroupLocation => 'Lieu';

  @override
  String get iptcGroupCredit => 'Crédit et droits';

  @override
  String get iptcGroupStatus => 'État';

  @override
  String get iptcGroupReleases => 'Modèles et autorisations';

  @override
  String get iptcGroupAi => 'IA et provenance';

  @override
  String get iptcFieldCaption => 'Légende';

  @override
  String get iptcFieldHeadline => 'Titre principal';

  @override
  String get iptcFieldDateCreated => 'Date de création';

  @override
  String get iptcFieldTitle => 'Titre / Slug';

  @override
  String get iptcFieldAltText => 'Texte alternatif';

  @override
  String get iptcFieldSubjectCodes => 'Thèmes médias';

  @override
  String get iptcFieldDescriptionWriters => 'Auteur de la description';

  @override
  String get iptcFieldPersonsShown => 'Personnes représentées';

  @override
  String get iptcFieldFeaturedOrgName => 'Organisation représentée';

  @override
  String get iptcFieldFeaturedOrgCode => 'Code de l’organisation';

  @override
  String get iptcFieldIntellectualGenre => 'Genre';

  @override
  String get iptcFieldIptcScene => 'Scène IPTC';

  @override
  String get iptcFieldEvent => 'Événement';

  @override
  String get iptcFieldLocation => 'Lieu précis';

  @override
  String get iptcFieldCity => 'Ville';

  @override
  String get iptcFieldState => 'État / Province';

  @override
  String get iptcFieldCountry => 'Pays';

  @override
  String get iptcFieldCountryCode => 'Code ISO';

  @override
  String get iptcFieldWorldRegion => 'Région du monde';

  @override
  String get iptcFieldLocationId => 'ID du lieu';

  @override
  String get iptcFieldCreator => 'Créateur';

  @override
  String get iptcFieldAuthorTitle => 'Fonction du créateur';

  @override
  String get iptcFieldCreatorEmail => 'E-mail du créateur';

  @override
  String get iptcFieldCreatorWebsite => 'Site web du créateur';

  @override
  String get iptcFieldCreatorAddress => 'Adresse du créateur';

  @override
  String get iptcFieldCreatorCity => 'Ville du créateur';

  @override
  String get iptcFieldCreatorRegion => 'Région du créateur';

  @override
  String get iptcFieldCreatorPostalCode => 'Code postal du créateur';

  @override
  String get iptcFieldCreatorCountry => 'Pays du créateur';

  @override
  String get iptcFieldCreatorPhone => 'Téléphone du créateur';

  @override
  String get iptcFieldCredit => 'Crédit';

  @override
  String get iptcFieldSource => 'Source';

  @override
  String get iptcFieldCopyright => 'Copyright';

  @override
  String get iptcFieldCopyrightStatus => 'État du copyright';

  @override
  String get iptcFieldUsageTerms => 'Conditions d’utilisation';

  @override
  String get iptcFieldWebStatement => 'URL des droits';

  @override
  String get iptcFieldInstructions => 'Instructions';

  @override
  String get iptcFieldJobId => 'ID de la commande / Transmission';

  @override
  String get iptcFieldImageSupplierName => 'Fournisseur de l’image';

  @override
  String get iptcFieldImageSupplierId => 'ID du fournisseur';

  @override
  String get iptcFieldImageSupplierImageId => 'ID d’image du fournisseur';

  @override
  String get iptcFieldCategory => 'Catégorie';

  @override
  String get iptcFieldSupplementalCategories => 'Autres catégories';

  @override
  String get iptcFieldUrgency => 'Urgence';

  @override
  String get iptcFieldEditStatus => 'État de modification';

  @override
  String get iptcFieldDigImageGuid => 'GUID de l’image';

  @override
  String get iptcFieldModelReleaseStatus => 'Autorisation du modèle';

  @override
  String get iptcFieldModelReleaseIds => 'ID d’autorisation du modèle';

  @override
  String get iptcFieldPropertyReleaseStatus => 'Autorisation de propriété';

  @override
  String get iptcFieldPropertyReleaseIds => 'ID d’autorisation de propriété';

  @override
  String get iptcFieldAdditionalModelInfo => 'Infos sur le modèle';

  @override
  String get iptcFieldModelAge => 'Âge du modèle';

  @override
  String get iptcFieldMinorModelAgeDisclosure =>
      'Mention d’âge (modèle mineur)';

  @override
  String get iptcFieldDigitalSourceType => 'Type de source';

  @override
  String get iptcFieldAiSystemUsed => 'Système d’IA';

  @override
  String get iptcFieldAiSystemVersion => 'Version du système d’IA';

  @override
  String get iptcFieldAiPromptInfo => 'Prompt d’IA';

  @override
  String get iptcFieldAiPromptWriter => 'Auteur du prompt d’IA';

  @override
  String freeSpaceOnMount(String size, String mountPoint) {
    return '$size libres sur $mountPoint';
  }

  @override
  String get ingestTitle => 'Importer des photos';

  @override
  String get ingestStillSavingMarks =>
      'Des annotations sont encore en cours d’enregistrement. Réessayez ensuite.';

  @override
  String get ingestSectionSource => 'Source';

  @override
  String get ingestSectionDestination => 'Destination';

  @override
  String get ingestSectionNaming => 'Noms';

  @override
  String get ingestOnlyImportPicks => 'Importer seulement les photos marquées';

  @override
  String ingestPicksFromFilteredGrid(int count) {
    return '$count de la grille filtrée';
  }

  @override
  String ingestPicksFromOpenFolder(int count) {
    return '$count du dossier ouvert';
  }

  @override
  String get ingestIncludeJpegs => 'Inclure les JPEG';

  @override
  String get ingestIncludeJpegsTooltip =>
      'Décochez pour n’importer que les fichiers RAW';

  @override
  String get ingestIncludeVideos => 'Inclure les vidéos';

  @override
  String get ingestIncludeVideosTooltip =>
      'Les vidéos sont copiées avec les photos';

  @override
  String get ingestDestHint => 'Où copier les photos ?';

  @override
  String get ingestVerifyChecksum =>
      'Vérifier chaque copie par somme de contrôle (recommandé)';

  @override
  String get ingestBackupCheckbox =>
      'Copier aussi vers une sauvegarde (toujours vérifiée)';

  @override
  String get ingestBackupHint => 'Choisir la sauvegarde…';

  @override
  String ingestCardEntry(String name) {
    return '$name  •  carte';
  }

  @override
  String get ingestSelectCardOrFolderHint => 'Choisir une carte ou un dossier';

  @override
  String ingestDaysHeader(int included, int total) {
    return 'Jours sur cette carte : $included sur $total inclus';
  }

  @override
  String get ingestNewestDay => 'Dernier jour';

  @override
  String get ingestDaysAll => 'Tous';

  @override
  String get ingestDaysNone => 'Aucun';

  @override
  String ingestMonthDay(String month, int day) {
    String _temp0 = intl.Intl.selectLogic(
      month,
      {
        '1': '$day janv.',
        '2': '$day févr.',
        '3': '$day mars',
        '4': '$day avr.',
        '5': '$day mai',
        '6': '$day juin',
        '7': '$day juil.',
        '8': '$day août',
        '9': '$day sept.',
        '10': '$day oct.',
        '11': '$day nov.',
        'other': '$day déc.',
      },
    );
    return '$_temp0';
  }

  @override
  String ingestDayToday(String date) {
    return 'Aujourd’hui · $date';
  }

  @override
  String ingestDayYesterday(String date) {
    return 'Hier · $date';
  }

  @override
  String get ingestWholeDriveNotice =>
      'Cela ressemble à un disque entier. Choisissez-y un dossier avec « Parcourir… » (ou insérez une carte d’appareil photo).';

  @override
  String get ingestScanning => 'Analyse…';

  @override
  String ingestScanError(String error) {
    return 'Impossible d’analyser cette source : $error';
  }

  @override
  String get ingestSelectSourceToScan =>
      'Choisir une carte ou un dossier à analyser.';

  @override
  String get ingestNoMatchingPicks =>
      'Aucune photo marquée sur cette source. Désactivez « Importer seulement les photos marquées » pour inclure d’autres fichiers.';

  @override
  String get ingestAllFilteredOut =>
      'Tout est exclu par les filtres. Incluez à nouveau un jour ou un type de fichier.';

  @override
  String get ingestNoPhotosFound => 'Aucune photo trouvée dans la source.';

  @override
  String ingestUnreadableWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count éléments de la source sont illisibles et ne seront pas importés. Ne formatez pas la carte avant de l’avoir vérifiée.',
      one:
          '$count élément de la source est illisible et ne sera pas importé. Ne formatez pas la carte avant de l’avoir vérifiée.',
    );
    return '$_temp0';
  }

  @override
  String ingestAndMoreBullet(int count) {
    return '• …et $count de plus';
  }

  @override
  String get ingestCheckingDestinations => 'Vérification des destinations…';

  @override
  String ingestCopyingProgress(
    int done,
    int total,
    String speed,
    String fileName,
  ) {
    return 'Copie : $done / $total  ·  $speed  ·  $fileName';
  }

  @override
  String get ingestSummaryCancelled => 'Importation annulée';

  @override
  String get ingestSummaryComplete => 'Importation terminée';

  @override
  String get ingestSummaryWithIssues =>
      'Importation terminée avec des problèmes';

  @override
  String get ingestStatCopiedVerified => 'Copiées et vérifiées';

  @override
  String get ingestStatCopiedBackupOnly =>
      'Copiées (sauvegarde seule vérifiée)';

  @override
  String get ingestStatCopiedNotVerified => 'Copiées (non vérifiées)';

  @override
  String get ingestStatSkipped => 'Déjà présentes (ignorées)';

  @override
  String get ingestStatExcludedByFilters => 'Exclues par les filtres';

  @override
  String get ingestStatNotCopiedCancelled => 'Non copiées (annulé)';

  @override
  String get ingestStatConflicts => 'Conflits (fichier existant conservé)';

  @override
  String get ingestStatStillBeingWritten => 'En cours d’écriture (réimportez)';

  @override
  String get ingestStatFailed => 'Échecs';

  @override
  String get ingestStatUnreadable => 'Illisibles sur la source';

  @override
  String get ingestSummaryUnreadableWarning =>
      'Une partie de la source est illisible, ses fichiers n’ont pas été importés. Ne formatez pas la carte avant de l’avoir vérifiée.';

  @override
  String get ingestOpenInLibrary => 'Ouvrir dans la bibliothèque';

  @override
  String get ingestCancelling => 'Annulation…';

  @override
  String get ingestImporting => 'Importation…';

  @override
  String ingestImportPhotosButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return 'Importer $count $_temp0';
  }

  @override
  String get ingestFooterSelectSource => 'Choisir une source ci-dessus';

  @override
  String get ingestFooterChooseDest => 'Choisir une destination';

  @override
  String get ingestFooterChooseBackup => 'Choisir la destination de sauvegarde';

  @override
  String ingestFooterPlanSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return '$count $_temp0 · $size';
  }

  @override
  String get exportSizeOriginal => 'Originale';

  @override
  String get exportSizeCustom => 'Autre…';

  @override
  String exportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return 'Exporter $count $_temp0';
  }

  @override
  String get exportLocalFolder => 'Dossier local';

  @override
  String exportUploadToServer(String server, String protocol) {
    return 'Envoyer vers $server ($protocol)';
  }

  @override
  String get exportKeepLocalCopy => 'Garder aussi une copie locale';

  @override
  String get exportIntoOneFolder => 'Dans un seul dossier';

  @override
  String get exportSameFolderAsOriginals => 'À côté des originaux';

  @override
  String get exportSubfolderLabel => 'Sous-dossier';

  @override
  String get exportSubfolderHint => 'Exports (vide = juste à côté)';

  @override
  String get exportChooseFolderHint => 'Choisir un dossier…';

  @override
  String get exportOpenFolderWhenDone => 'Ouvrir le dossier à la fin';

  @override
  String get exportSectionSizeQuality => 'Taille et qualité';

  @override
  String get exportLongEdgeLabel => 'Grand côté';

  @override
  String get exportQualityLabel => 'Qualité';

  @override
  String get exportFormatLabel => 'Format';

  @override
  String get exportSharpenAfterResize => 'Accentuer après redimensionnement';

  @override
  String get exportLimitFileSize => 'Limiter la taille à';

  @override
  String get exportSectionOutput => 'Sortie';

  @override
  String exportOutputExample(String preview) {
    return 'ex. :  $preview';
  }

  @override
  String get exportEmbeddedPreviewNote =>
      'Exporte l’aperçu intégré, c’est-à-dire le rendu de l’appareil (idéal pour les épreuves et le web), pas un développement Capture One ou Lightroom.';

  @override
  String exportSubmitButton(int count) {
    return 'Exporter $count';
  }

  @override
  String exportSubmitUploadButton(int count) {
    return 'Exporter et envoyer $count';
  }

  @override
  String renameTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return 'Renommer $count $_temp0';
  }

  @override
  String get renameJobNameHint =>
      'Nom de la commande (pour l’élément du même nom)';

  @override
  String get renameSectionPreview => 'Aperçu';

  @override
  String renameAndMore(int count) {
    return '…et $count de plus';
  }

  @override
  String get renameInPlaceNote =>
      'Renomme les fichiers sur place (avec leurs fichiers annexes .xmp). En cas de doublon, un suffixe _2, _3… est ajouté.';

  @override
  String renameSubmitButton(int count) {
    return 'Renommer $count';
  }

  @override
  String get nameBuilderCustomiseFilenameFolders =>
      'Personnaliser les noms des fichiers et dossiers';

  @override
  String get nameBuilderCustomiseFilename => 'Personnaliser le nom';

  @override
  String get nameBuilderFilenameLabel => 'Fichier';

  @override
  String get nameBuilderFilenameHint => 'Saisir ou insérer des éléments…';

  @override
  String get nameBuilderFolderLabel => 'Dossier';

  @override
  String nameBuilderFolderHint(String example) {
    return 'Sous-dossiers, ex. : $example';
  }

  @override
  String get nameBuilderSectionElements => 'Éléments';

  @override
  String get nameBuilderJobNameLabel => 'Commande';

  @override
  String get nameBuilderJobNameHint =>
      'ex. : Mariage-Anna (élément « Nom de la commande »)';

  @override
  String get nameBuilderCustomPreset => 'Personnalisé';

  @override
  String get nameBuilderPresetActionsTooltip => 'Actions sur les préréglages';

  @override
  String get nameBuilderSaveAsNewPreset => 'Enregistrer comme préréglage…';

  @override
  String nameBuilderDeletePreset(String name) {
    return 'Supprimer « $name »';
  }

  @override
  String get nameBuilderExampleLabel => 'Exemple';

  @override
  String get nameBuilderGroupJob => 'Commande';

  @override
  String get nameBuilderGroupDateTime => 'Date et heure';

  @override
  String get nameBuilderGroupFile => 'Fichier';

  @override
  String nameBuilderDigitsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'chiffres',
      one: 'chiffre',
    );
    return '$count $_temp0';
  }

  @override
  String get nameBuilderSavePresetTitle => 'Enregistrer le préréglage de nom';

  @override
  String get nameElementJobName => 'Nom de la commande';

  @override
  String get nameElementCounter => 'Compteur';

  @override
  String get nameElementDateTime => 'Date / heure';

  @override
  String get nameElementOriginalFilename => 'Nom original';

  @override
  String get nameElementOriginalCounter => 'Compteur original';

  @override
  String get nameElementCamera => 'Appareil';

  @override
  String get nameElementCameraSerial => 'Numéro de série';

  @override
  String get nameElementShutterCount => 'Déclenchements';

  @override
  String get nameElementDate => 'Date';

  @override
  String get nameElementYearMonth => 'Année-mois';

  @override
  String get nameElementYear => 'Année';

  @override
  String get nameElementMonthNumber => 'Numéro du mois';

  @override
  String get nameElementMonth => 'Mois';

  @override
  String get nameElementWeekday => 'Jour';

  @override
  String get nameElementTime => 'Heure';

  @override
  String get namePresetKeepFilenames => 'Garder les noms';

  @override
  String get namePresetYearDateShoot => 'Année / date_commande / nom';

  @override
  String get namePresetYearMonth => 'Année / mois / nom';

  @override
  String get namePresetTimestamped => 'Horodaté';

  @override
  String sendToTooltip(String editor, String shortcut) {
    return 'Envoyer la sélection vers $editor ($shortcut)';
  }

  @override
  String sendToEditorLabel(String editor) {
    return 'Envoyer vers $editor';
  }

  @override
  String get sendToAnotherEditorTooltip => 'Envoyer vers un autre éditeur';

  @override
  String transferMoveTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return 'Déplacer $count $_temp0';
  }

  @override
  String transferCopyTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return 'Copier $count $_temp0';
  }

  @override
  String get transferDestinationSection => 'Destination';

  @override
  String get transferChooseFolderHint => 'Choisir un dossier…';

  @override
  String get transferSubfolderHint => 'Sous-dossier (facultatif, ex. : choix)';

  @override
  String get transferIncludeSidecars => 'Inclure les fichiers annexes XMP';

  @override
  String get transferOpenFolderWhenDone => 'Ouvrir le dossier à la fin';

  @override
  String get transferMoveHelp =>
      'Les originaux sont copiés vers la destination, puis retirés de leur dossier actuel seulement une fois chaque copie vérifiée.';

  @override
  String get transferCopyHelp =>
      'Les originaux sont dupliqués et restent à leur place.';

  @override
  String transferMoveButton(int count) {
    return 'Déplacer $count';
  }

  @override
  String transferCopyButton(int count) {
    return 'Copier $count';
  }

  @override
  String get csDialogTitle => 'ContactSheet';

  @override
  String get csModeSend => 'Envoyer';

  @override
  String get csPullMarksButton => 'Récupérer';

  @override
  String csSendAllButton(int count) {
    return 'Tout envoyer ($count)';
  }

  @override
  String csSendCountButton(int count) {
    return 'Envoyer $count';
  }

  @override
  String get csSectionServer => 'Serveur';

  @override
  String get csChangeButton => 'Modifier';

  @override
  String get csServerUrlHint => 'https://contactsheet.example.com';

  @override
  String get csAccessTokenHint => 'Jeton d’accès (cs_pat_…)';

  @override
  String csNothingSelectedWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'les $count photos visibles seront envoyées',
      one: 'la seule photo visible sera envoyée',
      zero: 'aucune photo visible à envoyer',
    );
    return 'Rien n’est sélectionné : $_temp0. Sélectionnez d’abord des photos pour n’envoyer que celles-ci.';
  }

  @override
  String get csSectionGallery => 'Galerie';

  @override
  String get csPickGallery => 'Choisir une galerie';

  @override
  String get csNewShoot => 'Nouveau shooting';

  @override
  String get csLoadingGalleries => 'Chargement des galeries…';

  @override
  String get csLoadGalleriesForShootHint =>
      'Chargez les galeries pour choisir l’emplacement du shooting.';

  @override
  String get csLoadButton => 'Charger';

  @override
  String get csJobParentLabel => 'Parent';

  @override
  String get csTopLevel => '(Premier niveau)';

  @override
  String get csJobYearLabel => 'Année';

  @override
  String get csJobShootLabel => 'Shooting';

  @override
  String get csJobShootHint => 'ex. : Mariage Martin';

  @override
  String get csJobGroupByYear => 'Regrouper les shootings par année';

  @override
  String get csJobUploadIntoLabel => 'Envoyer dans';

  @override
  String get csJobUploadIntoHint => 'Vide = directement dans le shooting';

  @override
  String get csJobAlsoCreateLabel => 'Créer aussi';

  @override
  String get csJobAlsoCreateHint =>
      'Facultatif, séparé par des virgules, ex. : Final';

  @override
  String get csJobCreateReviewMode => 'Créer la galerie d’envoi en mode Review';

  @override
  String csJobLayoutSummary(String summary) {
    return 'Structure : $summary';
  }

  @override
  String csJobLayoutSummaryReview(String summary) {
    return 'Structure : $summary (Review)';
  }

  @override
  String csJobLayoutWithSiblings(String base, String siblings) {
    return '$base + $siblings';
  }

  @override
  String get csJobFillYearAndShoot => 'Indiquez l’année et le shooting.';

  @override
  String get csJobFillShoot => 'Indiquez le shooting.';

  @override
  String csJobStatusExistsPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return 'existe · $count $_temp0';
  }

  @override
  String get csJobStatusExists => 'existe';

  @override
  String get csJobStatusNew => 'à créer';

  @override
  String csJobStatusAmbiguous(int count) {
    return '$count portent ce nom, renommez-en une sur ContactSheet';
  }

  @override
  String get csJobNoteUploadHereReview => 'envoi ici · Review';

  @override
  String get csJobNoteUploadHere => 'envoi ici';

  @override
  String get csPullLoadGalleryHint =>
      'Chargez la galerie que le client a examinée.';

  @override
  String get csSendLoadGalleryHint =>
      'Créez une galerie ou chargez les galeries existantes.';

  @override
  String csGalleryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'galeries',
      one: 'galerie',
    );
    return '$count $_temp0';
  }

  @override
  String get csLoading => 'Chargement…';

  @override
  String get csLoadExisting => 'Charger les galeries';

  @override
  String get csReload => 'Recharger';

  @override
  String csSelectedFrom(String path) {
    return 'Depuis : $path';
  }

  @override
  String csSelectedInto(String path) {
    return 'Vers : $path';
  }

  @override
  String get csNewGalleryNameHint => 'Nom de la nouvelle galerie';

  @override
  String get csSectionPull => 'Récupérer';

  @override
  String get csPullDescription =>
      'Récupère les notes et couleurs du client, les applique aux photos correspondantes d’après le nom de fichier et sélectionne les photos annotées.';

  @override
  String get csPullApplyLabel => 'Appliquer';

  @override
  String get csPullFilterAll => 'Toutes les annotées';

  @override
  String get csPullFilterLiked => 'Aimées';

  @override
  String get csPullFilterRated => 'Notées';

  @override
  String get csPullImportCollections =>
      'Importer les collections comme sélections enregistrées';

  @override
  String get csSectionSizeQuality => 'Taille et qualité';

  @override
  String get csLongEdgeLabel => 'Grand côté';

  @override
  String csSizePixels(int pixels) {
    return '$pixels px';
  }

  @override
  String get csQualityLabel => 'Qualité';

  @override
  String get csSendDescription =>
      'Crée des JPEG (rendu de l’appareil) et les envoie dans la galerie.';

  @override
  String get csSearchGalleriesHint => 'Rechercher une galerie…';

  @override
  String get csNoGalleriesMatch => 'Aucune galerie correspondante.';

  @override
  String get csNewGalleryRow => 'Nouvelle galerie…';

  @override
  String get csNewSubGalleryTooltip => 'Nouvelle sous-galerie';

  @override
  String get csNewGalleryInlineHint => 'Nom de la nouvelle galerie…';

  @override
  String get csNestedSubGalleryTooltip => 'Sous-galerie imbriquée';

  @override
  String csErrorUnreachable(String error) {
    return 'ContactSheet est injoignable ($error)';
  }

  @override
  String get csErrorNotAuthorised =>
      'Accès refusé. Vérifiez le jeton et ses autorisations';

  @override
  String get csErrorNotFound => 'Introuvable. Vérifiez l’URL ou la galerie';

  @override
  String csErrorServerStatus(int statusCode) {
    return 'Le serveur a répondu $statusCode';
  }

  @override
  String get csErrorParentGone =>
      'La galerie parente n’existe plus sur ContactSheet';

  @override
  String csErrorAmbiguousName(int count, String name) {
    return '$count galeries portent le nom « $name » au même niveau. Renommez-en une sur ContactSheet ou choisissez la galerie à la main';
  }

  @override
  String get csErrorNoGallery => 'Aucune galerie de destination';

  @override
  String get csErrorNothingRendered => 'Aucun rendu à envoyer';

  @override
  String get csErrorNoFolderOpen => 'Aucun dossier ouvert';

  @override
  String noticeCsPullSkippedOtherFolder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ignorées',
      one: 'ignorée',
    );
    return '$count $_temp0 (envoi depuis un autre dossier)';
  }

  @override
  String get deliveryAddServerTitle => 'Ajouter un serveur';

  @override
  String get deliveryEditServerTitle => 'Modifier le serveur';

  @override
  String get deliveryNameHint => 'Nom (ex. : AFP)';

  @override
  String get deliveryProtocolFtps => 'FTPS (TLS explicite)';

  @override
  String get deliveryPlainFtpWarning =>
      'Le FTP simple envoie le mot de passe en clair. C’est acceptable sur un réseau local ou un VPN, à éviter sur Internet.';

  @override
  String get deliveryHostHint => 'Hôte';

  @override
  String get deliveryPortHint => 'Port';

  @override
  String get deliveryAcceptSelfSigned => 'Accepter un certificat auto-signé';

  @override
  String get deliveryUsernameHint => 'Nom d’utilisateur (vide = anonyme)';

  @override
  String get deliveryKeyFileHint =>
      'Fichier de clé privée (vide = mot de passe)';

  @override
  String get deliveryChooseKeyFileTooltip => 'Choisir le fichier de clé';

  @override
  String get deliveryKeyPassphraseHint =>
      'Phrase secrète de la clé (vide = clé non chiffrée)';

  @override
  String get deliveryPasswordHint => 'Mot de passe';

  @override
  String get deliveryRemoteFolderHint =>
      'Dossier distant (ex. : incoming/photos)';

  @override
  String get deliveryTestConnectionButton => 'Tester la connexion';

  @override
  String get deliveryConnectionOk =>
      'Connexion réussie : session ouverte, dossier accessible.';

  @override
  String get darktableStatusNoEdits => 'Aucune retouche détectée';

  @override
  String get darktableStatusEdited => 'Avec retouches darktable';

  @override
  String get darktableStatusUnknown => 'État des retouches inconnu';

  @override
  String darktableBadgeDuplicates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'duplicatas',
      one: 'duplicata',
    );
    return 'darktable · $count $_temp0';
  }

  @override
  String darktableTooltip(String title) {
    return '$title\nL’aperçu ne montre pas les retouches darktable.';
  }

  @override
  String darktableTooltipWithDuplicates(String title) {
    return '$title\nL’aperçu ne montre pas les retouches darktable.\nCliquez pour gérer les duplicatas.';
  }

  @override
  String get darktableDialogTitle => 'Duplicatas darktable';

  @override
  String darktableSaveError(String filename) {
    return 'Impossible d’enregistrer $filename. Actualisez le dossier et vérifiez les autorisations du fichier.';
  }

  @override
  String darktableOriginalStatus(String status) {
    return 'Original · $status';
  }

  @override
  String get darktableOriginalNote =>
      'Toutes les versions partagent un même aperçu. Annotez l’original dans la grille. Ouvrez darktable pour voir les retouches ou supprimer un duplicata.';

  @override
  String darktableDuplicateStatus(int number, String status) {
    return 'Duplicata $number · $status';
  }

  @override
  String get darktableReadOnly =>
      'Lecture seule. Vérifiez le fichier XMP et son original.';

  @override
  String get darktableFooterNote =>
      'Les annotations sont enregistrées directement dans chaque fichier XMP. Dans darktable, activez la recherche des fichiers XMP mis à jour au démarrage et rechargez-les. Le marqueur « Marquée » n’est visible que dans Cullimingo.';

  @override
  String get keywordsLastUsed =>
      'Derniers utilisés. Entrée les applique, la saisie les remplace.';

  @override
  String get keywordsReplaceTitle => 'Supprimer d’autres mots-clés ?';

  @override
  String keywordsReplaceBody(String keywords) {
    return 'L’enregistrement supprime des mots-clés qui n’étaient pas affichés ici : $keywords';
  }

  @override
  String get keywordsReplaceConfirm => 'Supprimer';

  @override
  String get keywordsDialogTitle => 'Mots-clés';

  @override
  String get keywordsDialogHint => 'coucher de soleil, plage, portrait';

  @override
  String keywordsAppliesToPhotos(int count) {
    return 'S’applique à $count photos (remplace leurs mots-clés)';
  }

  @override
  String get keywordsCommaSeparated =>
      'Séparer par des virgules, niveaux avec | (ex. animaux | chiens)';

  @override
  String get iptcTableRemoveRowTooltip => 'Retirer la ligne';

  @override
  String get iptcTableAddRow => 'Ajouter une ligne';

  @override
  String get iptcTableLocationsShown => 'Lieux représentés';

  @override
  String get iptcTableArtworkOrObject => 'Œuvre ou objet';

  @override
  String get iptcTableImageCreators => 'Créateurs de l’image';

  @override
  String get iptcTableCopyrightOwners => 'Titulaires du copyright';

  @override
  String get iptcTableLicensors => 'Concédants de licence';

  @override
  String get iptcTableRegistryEntries => 'Entrées de registre';

  @override
  String get iptcColSublocation => 'Lieu précis';

  @override
  String get iptcColCity => 'Ville';

  @override
  String get iptcColState => 'État';

  @override
  String get iptcColCountry => 'Pays';

  @override
  String get iptcColIso => 'ISO';

  @override
  String get iptcColWorldRegion => 'Région du monde';

  @override
  String get iptcColLocationId => 'ID du lieu';

  @override
  String get iptcColTitle => 'Titre';

  @override
  String get iptcColCreator => 'Créateur';

  @override
  String get iptcColSource => 'Source';

  @override
  String get iptcColCopyright => 'Copyright';

  @override
  String get iptcColName => 'Nom';

  @override
  String get iptcColIdentifier => 'Identifiant';

  @override
  String get iptcColId => 'ID';

  @override
  String get iptcColPhone => 'Téléphone';

  @override
  String get iptcColEmail => 'E-mail';

  @override
  String get iptcColUrl => 'URL';

  @override
  String get iptcColItemId => 'ID d’élément';

  @override
  String get iptcColOrgId => 'ID d’org.';

  @override
  String get iptcTabContent => 'Contenu';

  @override
  String get iptcTabLocation => 'Lieu';

  @override
  String get iptcTabRights => 'Droits';

  @override
  String get iptcTabStatus => 'État';

  @override
  String get iptcTabAi => 'IA';

  @override
  String get iptcTabTables => 'Tableaux';

  @override
  String get iptcTabKeywords => 'Mots-clés';

  @override
  String get xmpTemplatesFileTypeLabel => 'Modèles XMP';

  @override
  String get iptcLoadTemplateErrorTitle => 'Impossible de charger le modèle';

  @override
  String get iptcSaveTemplateErrorTitle => 'Impossible d’enregistrer le modèle';

  @override
  String get templateFileErrorOpenFailed =>
      'Impossible d’ouvrir le fichier. Vérifiez qu’il existe toujours et qu’il est lisible.';

  @override
  String get templateFileErrorNotXmp =>
      'Ce n’est pas un modèle XMP. Choisissez un fichier .xmp enregistré depuis un modèle de métadonnées par Photo Mechanic, Adobe Bridge ou Cullimingo.';

  @override
  String get templateFileErrorEmpty =>
      'Ce fichier XMP ne contient aucun champ de modèle. Il n’y a rien à charger.';

  @override
  String get templateFileErrorWriteFailed =>
      'Impossible d’écrire le fichier. Vérifiez que le dossier existe et qu’il est accessible en écriture.';

  @override
  String get iptcTextModeReplace => 'Remplacer';

  @override
  String get iptcTextModePrefix => 'Avant';

  @override
  String get iptcTextModeAppend => 'Après';

  @override
  String get iptcKeywordModeAdd => 'Ajouter';

  @override
  String get iptcTemplateDialogTitle => 'Modèle de métadonnées';

  @override
  String iptcTemplateHint(String exampleVars) {
    return 'Cochez les champs à inscrire dans les photos. Les champs non cochés restent inchangés. Utilisez des variables comme $exampleVars et des codes de remplacement =code=, remplacés pour chaque photo lors de l’application.';
  }

  @override
  String get iptcTemplateClearTooltip =>
      'Vider tous les champs, mots-clés et tableaux';

  @override
  String get iptcTemplateLoadXmp => 'Charger XMP…';

  @override
  String get iptcTemplateLoadXmpTooltip =>
      'Charger un fichier de modèle XMP (Photo Mechanic / Bridge)';

  @override
  String get iptcTemplateSaveXmp => 'Enregistrer XMP…';

  @override
  String get iptcTemplateSaveXmpTooltip =>
      'Enregistrer ces valeurs dans un fichier de modèle XMP';

  @override
  String get iptcTemplateRecentValuesTooltip => 'Valeurs récentes';

  @override
  String get iptcTemplateKeywordsHint => 'sport, Paris, finale';

  @override
  String get iptcEditorDialogTitle => 'Métadonnées';

  @override
  String get iptcEditorSaveAsTemplateTitle => 'Enregistrer comme modèle';

  @override
  String get iptcEditorClearTooltip => 'Vider tous les champs et tableaux';

  @override
  String get iptcEditorLoadButton => 'Charger';

  @override
  String get iptcEditorLoadTooltip =>
      'Appliquer un modèle de métadonnées aux champs';

  @override
  String get iptcEditorLoadFromXmpFile => 'Depuis un fichier XMP…';

  @override
  String get iptcEditorSaveAsButton => 'Enregistrer sous…';

  @override
  String get iptcEditorSaveAsTooltip =>
      'Enregistrer ces champs comme modèle de métadonnées nommé';

  @override
  String get iptcEditorCopyButton => 'Copier';

  @override
  String iptcEditorCopyTooltip(String shortcut) {
    return 'Copier tous les champs IPTC ($shortcut)';
  }

  @override
  String get iptcEditorPasteButton => 'Coller';

  @override
  String iptcEditorPasteTooltip(String shortcut) {
    return 'Coller les champs IPTC copiés ($shortcut)';
  }

  @override
  String get iptcEditorFromGps => 'Par GPS';

  @override
  String get iptcEditorNoGpsTooltip => 'Cette photo n’a pas de position GPS';

  @override
  String get iptcEditorFromGpsTooltip =>
      'Renseigner ville, état/province et pays d’après la position GPS de la photo';

  @override
  String iptcEditorSerialCounter(int current, int total) {
    return '$current sur $total';
  }

  @override
  String iptcEditorPrevPhotoTooltip(String pgUp, String shiftEnter) {
    return 'Photo précédente, enregistre les modifications ($pgUp ou $shiftEnter)';
  }

  @override
  String iptcEditorNextPhotoTooltip(String pgDn, String enter) {
    return 'Photo suivante, enregistre les modifications ($pgDn ou $enter)';
  }

  @override
  String iptcEditorBatchBanner(int count) {
    return 'Modification de $count photos : seuls les champs que vous changez sont appliqués.';
  }

  @override
  String get iptcEditorMixedHint =>
      'Valeurs diverses. Laissez vide pour les garder';

  @override
  String get iptcEditorSearchTopicsHint =>
      'Saisissez pour chercher dans le vocabulaire IPTC…';

  @override
  String get iptcEditorDateNotSet => 'Non définie';

  @override
  String get iptcEditorClearDateTooltip =>
      'Effacer (utiliser la date de prise de vue)';

  @override
  String get iptcEditorFromCaptureTime => 'D’après la prise de vue';

  @override
  String get hotCodesDialogTitle => 'Hot codes';

  @override
  String hotCodesHelp(String variablesToken) {
    return 'Un hot code remplit plusieurs champs de métadonnées à la fois : saisissez son =code= dans n’importe quel champ de l’éditeur de métadonnées et tous les champs ci-dessous sont remplis (le champ de saisie garde le reste de son texte). Les valeurs acceptent les =codes de texte= et $variablesToken. Le délimiteur est le même que pour les codes de remplacement.';
  }

  @override
  String get hotCodesAddButton => 'Ajouter un hot code';

  @override
  String get hotCodesCodeLabel => 'Code';

  @override
  String get hotCodesCodeHint => 'ex. : arena';

  @override
  String get hotCodesRemoveCodeTooltip => 'Retirer le hot code';

  @override
  String get hotCodesAddFieldButton => 'Ajouter un champ';

  @override
  String get hotCodesValueHint => 'valeur';

  @override
  String get hotCodesRemoveFieldTooltip => 'Retirer le champ';

  @override
  String get codeTableDialogTitle => 'Codes de remplacement';

  @override
  String get codeTableHelp =>
      'Saisissez un code entre les délimiteurs (ex. : =ff=) dans un champ de modèle : il est remplacé par son texte. Séparez les variantes par « | » : =ff#2= choisit la deuxième.';

  @override
  String get codeTableDelimiterLabel => 'Délimiteur';

  @override
  String get codeTableCodesSection => 'Codes';

  @override
  String get codeTableAddCodeButton => 'Ajouter un code';

  @override
  String get codeTablePreviewSection => 'Aperçu';

  @override
  String get codeTablePreviewHint =>
      'Saisissez un texte avec un =code= pour voir l’aperçu…';

  @override
  String get codeTableCodeHint => 'code';

  @override
  String get codeTableReplacementHint => 'remplacement  (var. 1 | var. 2)';

  @override
  String get copyIssueSourceMissing => 'Fichier source introuvable';

  @override
  String get copyIssueSourceBusy =>
      'Modifié il y a quelques secondes (en cours d’écriture ?). Non copié, réimportez dans un instant';

  @override
  String copyIssueNotPlainFile(String path) {
    return 'La destination existe et n’est pas un simple fichier : $path';
  }

  @override
  String copyIssueDiffers(String path) {
    return 'Un autre fichier existe déjà à la destination : $path';
  }

  @override
  String copyIssueHashMismatch(String path) {
    return 'Somme de contrôle incorrecte après la copie : $path';
  }

  @override
  String get copyIssueSourceChanged =>
      'Le fichier source a changé pendant la copie (en cours d’écriture ?)';

  @override
  String copyIssueAppeared(String path) {
    return 'Un autre fichier est apparu à la destination pendant la copie : $path';
  }

  @override
  String copyIssueDriveGone(String path) {
    return 'Le disque de destination n’est plus connecté ($path)';
  }

  @override
  String get copyIssueStalled =>
      'Plus de réponse (disque déconnecté ou partage réseau bloqué ?)';

  @override
  String get copyIssueAbandoned =>
      'Annulé en pleine copie. Vérifiez ce fichier avant de vous y fier';

  @override
  String get copyIssueStopped => 'Copie interrompue de façon inattendue';

  @override
  String copyIssueDarktableClash(String path) {
    return 'Une version darktable serait rattachée à $path.';
  }

  @override
  String get scanProblemStalled => 'le périphérique ne répond pas';

  @override
  String get scanProblemEmpty =>
      'Aucun fichier à vérifier. Le disque est-il connecté ?';

  @override
  String get trashErrorGioMissing =>
      '`gio` est introuvable. Installez glib2 (gvfs) pour utiliser la corbeille.';

  @override
  String trashErrorToolFailed(String tool, String error) {
    return 'Impossible de lancer $tool : $error';
  }

  @override
  String deliveryErrorConnect(String address, String error) {
    return 'Connexion impossible à $address : $error';
  }

  @override
  String deliveryErrorTls(String host, String error) {
    return 'Échec de la connexion chiffrée (TLS) avec $host : $error';
  }

  @override
  String deliveryErrorLogin(String host) {
    return '$host a refusé l’identification';
  }

  @override
  String deliveryErrorRefused(String host, String step) {
    return '$host a refusé $step';
  }

  @override
  String deliveryErrorCreateFolder(String folder, String host) {
    return 'Impossible de créer « $folder » sur $host';
  }

  @override
  String deliveryErrorUpload(String file, String host, String error) {
    return 'Échec de l’envoi de « $file » vers $host : $error';
  }

  @override
  String deliveryErrorKeyFile(String path, String error) {
    return 'Impossible de lire la clé « $path » : $error';
  }

  @override
  String deliveryErrorConnectionLost(String host) {
    return 'Connexion à $host perdue';
  }

  @override
  String deliveryErrorTimeout(String host) {
    return '$host n’a pas répondu à temps';
  }

  @override
  String get approvalExportTitle => 'Exporter les photos ?';

  @override
  String get approvalMoveTitle => 'Déplacer les photos ?';

  @override
  String get approvalCopyTitle => 'Copier les photos ?';

  @override
  String get approvalUploadTitle => 'Envoyer vers ContactSheet ?';

  @override
  String approvalFrom(String folder, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return 'De : $folder, $count $_temp0';
  }

  @override
  String approvalFromWithSidecars(String folder, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'photos',
      one: 'photo',
    );
    return 'De : $folder, $count $_temp0 avec fichiers annexes';
  }

  @override
  String approvalTo(String destination) {
    return 'Vers : $destination';
  }

  @override
  String approvalExportAsOriginalSize(String format, int quality) {
    return 'Format : $format, taille originale, qualité $quality';
  }

  @override
  String approvalExportAsLongEdge(String format, int pixels, int quality) {
    return 'Format : $format, grand côté $pixels px, qualité $quality';
  }

  @override
  String approvalReplacesFiles(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'fichiers',
      one: 'fichier',
    );
    return 'Remplace $count $_temp0 sur place : $names';
  }

  @override
  String approvalOriginalsLeave(String folder) {
    return 'Les originaux seront retirés de $folder.';
  }

  @override
  String approvalUploadButton(int count) {
    return 'Envoyer $count';
  }

  @override
  String approvalNewGalleries(String path) {
    return 'Nouveau : $path';
  }

  @override
  String approvalNewGalleriesReview(String path) {
    return 'Nouveau : $path (Review)';
  }
}
