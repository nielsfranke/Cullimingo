import Cocoa
import FlutterMacOS
import ObjectiveC.runtime

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    // Deliver the first click to Flutter even when the window is inactive,
    // instead of AppKit swallowing that click just to activate the window. For
    // a click-driven culler a single click on a background Cullimingo window
    // should select a thumbnail straight away (Finder / Photo Mechanic behave
    // this way). AppKit asks the hit NSView — the FlutterView — for
    // acceptsFirstMouse(for:), which defaults to NO; override it to YES scoped
    // to that class only, never on NSView globally.
    Self.enableAcceptsFirstMouse(on: flutterViewController.view)

    let appearanceChannel = FlutterMethodChannel(
      name: "cullimingo/appearance",
      binaryMessenger: flutterViewController.engine.binaryMessenger)
    // window_manager owns the delegate. AppKit re-lays out its standard
    // buttons on resize, title changes and after leaving full screen.
    for name in [NSWindow.didResizeNotification, NSWindow.didBecomeKeyNotification,
                 NSWindow.didDeminiaturizeNotification,
                 NSWindow.didExitFullScreenNotification, NSWindow.didChangeScreenNotification] {
      NotificationCenter.default.addObserver(
        self, selector: #selector(alignWindowButtons), name: name, object: self)
    }
    NotificationCenter.default.addObserver(
      forName: NSWindow.willExitFullScreenNotification, object: self, queue: .main
    ) { _ in
      // Make room for the buttons before they slide back into view.
      appearanceChannel.invokeMethod("willExitFullScreen", arguments: nil)
    }
    appearanceChannel.setMethodCallHandler { [weak self] call, result in
      if call.method == "doubleClickTitleBar" {
        switch UserDefaults.standard.string(forKey: "AppleActionOnDoubleClick") {
        case "Minimize": self?.performMiniaturize(nil)
        case "None": break
        default: self?.performZoom(nil)
        }
        result(nil)
        return
      }
      if call.method == "setLanguage", let language = call.arguments as? String {
        MenuLanguage.apply(language)
        result(nil)
        return
      }
      guard call.method == "setTheme", let theme = call.arguments as? String else {
        result(FlutterMethodNotImplemented)
        return
      }
      switch theme {
      case "dark": self?.appearance = NSAppearance(named: .darkAqua)
      case "light": self?.appearance = NSAppearance(named: .aqua)
      default: self?.appearance = nil
      }
      self?.alignWindowButtons()
      result(nil)
    }

    // Native directory picker that allows creating folders (file_selector's
    // directory panel disables that) and opens at a given directory.
    let dialogs = FlutterMethodChannel(
      name: "cullimingo/dialogs",
      binaryMessenger: flutterViewController.engine.binaryMessenger)
    dialogs.setMethodCallHandler { (call, result) in
      if call.method == "appIcon" {
        // The Finder icon of an app bundle as PNG bytes, for the toolbar's
        // "Send to" button. Nil when the path is gone.
        let args = call.arguments as? [String: Any]
        guard let path = args?["path"] as? String,
          FileManager.default.fileExists(atPath: path)
        else {
          result(nil)
          return
        }
        let size = (args?["size"] as? Int) ?? 64
        result(Self.pngIcon(forFile: path, size: size))
        return
      }
      guard call.method == "pickDirectory" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let args = call.arguments as? [String: Any]
      let panel = NSOpenPanel()
      panel.canChooseFiles = false
      panel.canChooseDirectories = true
      panel.canCreateDirectories = true
      panel.allowsMultipleSelection = false
      if let initial = args?["initialDirectory"] as? String, !initial.isEmpty {
        panel.directoryURL = URL(fileURLWithPath: initial)
      }
      panel.begin { response in
        if response == .OK, let url = panel.url {
          result(url.path)
        } else {
          result(nil)
        }
      }
    }

    super.awakeFromNib()
  }

  override var title: String {
    didSet { alignWindowButtons() }
  }

  // Keep AppKit's buttons, spacing, accessibility and green-button menu.
  // Only move them while fullSizeContentView is active. In a full-screen
  // Space the system owns the sliding title bar and its layout.
  @objc private func alignWindowButtons() {
    guard styleMask.contains(.fullSizeContentView), !styleMask.contains(.fullScreen) else { return }
    // AppKit otherwise zooms even on a double click inside a Flutter tool.
    // The empty part of WindowBar handles double clicks and still moves
    // the window through NSWindow.performDrag(with:).
    if isMovable { isMovable = false }

    // Complete any pending AppKit layout first. Otherwise the initial
    // layout puts the buttons back at the default height before first draw.
    layoutIfNeeded()
    guard
      let close = standardWindowButton(.closeButton),
      let mini = standardWindowButton(.miniaturizeButton),
      let zoom = standardWindowButton(.zoomButton),
      let bar = close.superview, let container = bar.superview,
      container !== contentView, mini.superview === bar, zoom.superview === bar
    else { return }
    let height: CGFloat = 52  // windowBarHeight in window_frame.dart
    let spacing = mini.frame.minX - close.frame.minX
    guard spacing > 0 else { return }
    var rect = container.frame
    rect.origin.y = frame.height - height
    rect.size.height = height
    if container.frame != rect { container.frame = rect }
    for (index, button) in [close, mini, zoom].enumerated() {
      let origin = NSPoint(
        x: 14 + CGFloat(index) * spacing, y: bar.bounds.midY - button.frame.height / 2)
      if button.frame.origin != origin { button.setFrameOrigin(origin) }
    }
  }

  /// Renders the workspace icon of [path] into a [size]×[size]-pixel PNG.
  private static func pngIcon(forFile path: String, size: Int) -> FlutterStandardTypedData? {
    let icon = NSWorkspace.shared.icon(forFile: path)
    guard
      let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
    else { return nil }
    rep.size = NSSize(width: size, height: size)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    icon.draw(
      in: NSRect(x: 0, y: 0, width: size, height: size),
      from: .zero, operation: .copy, fraction: 1.0)
    NSGraphicsContext.restoreGraphicsState()
    guard let png = rep.representation(using: .png, properties: [:]) else {
      return nil
    }
    return FlutterStandardTypedData(bytes: png)
  }

  /// Overrides `acceptsFirstMouse(for:)` to return true on [view]'s concrete
  /// class (the private FlutterView subclass). Uses `class_replaceMethod` so
  /// the override is added to that class alone — every other NSView keeps the
  /// default behaviour.
  private static func enableAcceptsFirstMouse(on view: NSView) {
    let selector = #selector(NSView.acceptsFirstMouse(for:))
    guard let template = class_getInstanceMethod(NSView.self, selector) else {
      return
    }
    let block: @convention(block) (AnyObject, NSEvent?) -> Bool = { _, _ in true }
    class_replaceMethod(
      type(of: view),
      selector,
      imp_implementationWithBlock(block),
      method_getTypeEncoding(template))
  }
}
