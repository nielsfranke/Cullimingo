import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}

/// Translates the menu bar from MainMenu.xib. The language can be chosen in
/// the app and changed while it runs, which localized xib files can't follow.
enum MenuLanguage {
  /// The English titles, as they were before the first translation.
  private static var originals: [ObjectIdentifier: String] = [:]

  static func apply(_ language: String) {
    guard let menu = NSApp.mainMenu else { return }
    translate(menu, language)
  }

  private static func translate(_ menu: NSMenu, _ language: String) {
    for item in menu.items where !item.isSeparatorItem {
      let key = ObjectIdentifier(item)
      let english = originals[key] ?? item.title
      // Entries added by macOS are not in the table and stay as they are.
      if let title = title(for: english, language) {
        originals[key] = english
        if item.title != title { item.title = title }
        // The menu bar shows the submenu's title.
        item.submenu?.title = title
      }
      if let submenu = item.submenu, submenu !== NSApp.servicesMenu {
        translate(submenu, language)
      }
    }
  }

  private static func title(for english: String, _ language: String) -> String? {
    // FlutterAppDelegate has already put the name in place of APP_NAME.
    let name = NSRunningApplication.current.localizedName ?? "Cullimingo"
    let key = english.replacingOccurrences(of: name, with: "APP_NAME")
    guard let (de, fr) = titles[key] else { return nil }
    switch language {
    case "de": return de.replacingOccurrences(of: "APP_NAME", with: name)
    case "fr": return fr.replacingOccurrences(of: "APP_NAME", with: name)
    default: return english
    }
  }

  /// Every title in MainMenu.xib: English to German and French, in Apple's
  /// wording. Checked by test/l10n/mac_menu_test.dart.
  private static let titles: [String: (String, String)] = [
    "About APP_NAME": ("Über APP_NAME", "À propos de APP_NAME"),
    "Preferences…": ("Einstellungen …", "Réglages…"),
    "Services": ("Dienste", "Services"),
    "Hide APP_NAME": ("APP_NAME ausblenden", "Masquer APP_NAME"),
    "Hide Others": ("Andere ausblenden", "Masquer les autres"),
    "Show All": ("Alle einblenden", "Tout afficher"),
    "Quit APP_NAME": ("APP_NAME beenden", "Quitter APP_NAME"),
    "Edit": ("Bearbeiten", "Édition"),
    "Undo": ("Widerrufen", "Annuler"),
    "Redo": ("Wiederholen", "Rétablir"),
    "Cut": ("Ausschneiden", "Couper"),
    "Copy": ("Kopieren", "Copier"),
    "Paste": ("Einsetzen", "Coller"),
    "Paste and Match Style": ("Einsetzen und Stil anpassen", "Coller et adapter le style"),
    "Delete": ("Löschen", "Supprimer"),
    "Select All": ("Alles auswählen", "Tout sélectionner"),
    "Find": ("Suchen", "Rechercher"),
    "Find…": ("Suchen …", "Rechercher…"),
    "Find and Replace…": ("Suchen und Ersetzen …", "Rechercher et remplacer…"),
    "Find Next": ("Weitersuchen", "Rechercher le suivant"),
    "Find Previous": ("Rückwärts suchen", "Rechercher le précédent"),
    "Use Selection for Find": (
      "Auswahl für Suche verwenden", "Utiliser la sélection pour la recherche"
    ),
    "Jump to Selection": ("Zur Auswahl springen", "Aller à la sélection"),
    "Spelling and Grammar": ("Rechtschreibung und Grammatik", "Orthographe et grammaire"),
    "Show Spelling and Grammar": (
      "Rechtschreibung und Grammatik einblenden", "Afficher l’orthographe et la grammaire"
    ),
    "Check Document Now": ("Dokument jetzt prüfen", "Vérifier le document maintenant"),
    "Check Spelling While Typing": (
      "Während der Texteingabe prüfen", "Vérifier l’orthographe lors de la saisie"
    ),
    "Check Grammar With Spelling": (
      "Grammatik mit Rechtschreibung prüfen", "Vérifier la grammaire et l’orthographe"
    ),
    "Correct Spelling Automatically": (
      "Rechtschreibung automatisch korrigieren", "Corriger l’orthographe automatiquement"
    ),
    "Substitutions": ("Ersetzungen", "Substitutions"),
    "Show Substitutions": ("Ersetzungen einblenden", "Afficher les substitutions"),
    "Smart Copy/Paste": ("Intelligentes Kopieren/Einsetzen", "Copier/coller intelligent"),
    "Smart Quotes": ("Intelligente Anführungszeichen", "Guillemets intelligents"),
    "Smart Dashes": ("Intelligente Bindestriche", "Tirets intelligents"),
    "Smart Links": ("Intelligente Links", "Liens intelligents"),
    "Data Detectors": ("Datenerkennung", "Détecteurs de données"),
    "Text Replacement": ("Textersetzung", "Remplacement de texte"),
    "Transformations": ("Transformationen", "Transformations"),
    "Make Upper Case": ("In Großbuchstaben", "Mettre en majuscules"),
    "Make Lower Case": ("In Kleinbuchstaben", "Mettre en minuscules"),
    "Capitalize": ("Großschreiben", "Mettre une majuscule initiale"),
    "Speech": ("Sprachausgabe", "Parole"),
    "Start Speaking": ("Sprachausgabe starten", "Commencer la lecture"),
    "Stop Speaking": ("Sprachausgabe stoppen", "Arrêter la lecture"),
    "View": ("Darstellung", "Présentation"),
    "Enter Full Screen": ("Vollbild ein", "Activer le mode plein écran"),
    "Window": ("Fenster", "Fenêtre"),
    "Minimize": ("Im Dock ablegen", "Placer dans le Dock"),
    "Zoom": ("Zoomen", "Réduire/agrandir"),
    "Bring All to Front": ("Alle nach vorne bringen", "Tout ramener au premier plan"),
    "Help": ("Hilfe", "Aide"),
  ]
}
