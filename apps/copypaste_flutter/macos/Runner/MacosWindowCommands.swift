import Cocoa
import FlutterMacOS

enum MacosWindowCommands {
  private static let menuActions: Set<Selector> = [
    #selector(NSWindow.performClose(_:)), NSSelectorFromString("closeAllWindows:"),
    #selector(NSApplication.terminate(_:)), #selector(NSApplication.hide(_:)),
    #selector(NSApplication.hideOtherApplications(_:)), NSSelectorFromString("showPreferences:"),
    #selector(NSWindow.performMiniaturize(_:)), #selector(NSWindow.toggleFullScreen(_:)),
  ]

  /// App commands share menus with these actions, so AppKit matches the key
  /// against copies of the window and app items alone.
  static func performKeyEquivalent(with event: NSEvent, in mainMenu: NSMenu) -> Bool {
    guard event.modifierFlags.contains(.command) else { return false }
    let commands = NSMenu()
    for item in mainMenu.items {
      for entry in item.submenu?.items ?? [] {
        guard let action = entry.action, menuActions.contains(action),
              let copy = entry.copy() as? NSMenuItem else { continue }
        commands.addItem(copy)
      }
    }
    return commands.performKeyEquivalent(with: event)
  }

  static func closeAll(windows: [NSWindow], sender: Any?) {
    // Use the normal close action so pairing cancellation and hide-to-tray
    // delegates retain ownership. Never dismiss an attached save sheet.
    for window in windows where
      (window.isVisible || window.isMiniaturized) &&
      window.sheetParent == nil && window.attachedSheet == nil &&
      (window.styleMask.contains(.closable) || window is QuickPastePanel)
    {
      window.performClose(sender)
    }
  }
}

/// The menu bar's app commands. AppKit reports a chosen item by its tag, the
/// app carries the command out, and it sends back the state items show.
final class MacosMenuCommands {
  private static let commands: [Int: String] = [
    100: "history", 101: "devices", 102: "settings", 103: "newClip",
    104: "quickPaste", 105: "transform", 106: "toggleCapture",
    107: "keyboardShortcuts", 108: "documentation", 109: "whatsNew",
    110: "reportProblem",
  ]
  /// Commands that act in the main window bring it forward first.
  private static let windowCommands: Set<String> = [
    "history", "devices", "settings", "newClip", "transform", "keyboardShortcuts",
  ]
  private static let pauseTitle = Bundle.main.localizedString(
    forKey: "CP-toggle-capture.title", value: "Pause Capture", table: "MainMenu")
  private static let resumeTitle = Bundle.main.localizedString(
    forKey: "CP-resume-capture.title", value: "Resume Capture", table: "MainMenu")

  private let channel: FlutterMethodChannel
  private var capture = "unavailable"
  private var canTransform = false
  private var canCreateClip = false

  init(binaryMessenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(
      name: "com.copypaste.app/menu_commands", binaryMessenger: binaryMessenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "update", let self,
            let state = call.arguments as? [String: Any] else {
        result(FlutterMethodNotImplemented)
        return
      }
      self.capture = state["capture"] as? String ?? "unavailable"
      self.canTransform = state["transform"] as? Bool ?? false
      self.canCreateClip = state["newClip"] as? Bool ?? false
      result(nil)
    }
  }

  deinit {
    channel.setMethodCallHandler(nil)
  }

  func perform(_ item: NSMenuItem, mainWindow: NSWindow?) {
    guard let command = Self.commands[item.tag] else { return }
    if Self.windowCommands.contains(command) {
      mainWindow?.makeKeyAndOrderFront(nil)
      NSApplication.shared.activate(ignoringOtherApps: true)
    }
    channel.invokeMethod("perform", arguments: command)
  }

  func validate(_ item: NSMenuItem) -> Bool {
    guard let command = Self.commands[item.tag] else { return false }
    switch command {
    case "newClip": return canCreateClip
    case "transform": return canTransform
    case "toggleCapture":
      item.title = capture == "paused" ? Self.resumeTitle : Self.pauseTitle
      return capture != "unavailable"
    default: return true
    }
  }
}

final class QuickPastePanel: NSPanel {
  static let cornerRadius: CGFloat = 12

  static let presentationStyleMask: NSWindow.StyleMask = [
    .borderless,
    .resizable,
    .fullSizeContentView,
    .nonactivatingPanel,
  ]

  var onCloseRequested: (() -> Void)?

  override var canBecomeKey: Bool { true }
  override var canBecomeMain: Bool { false }

  override func performClose(_ sender: Any?) {
    guard attachedSheet == nil else { return }
    onCloseRequested?()
  }

  override func validateUserInterfaceItem(_ item: NSValidatedUserInterfaceItem) -> Bool {
    if item.action == #selector(performClose(_:)) {
      return onCloseRequested != nil && attachedSheet == nil
    }
    return super.validateUserInterfaceItem(item)
  }

  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    // A nonactivating panel receives keys while another app owns the menu bar.
    // AppKit owns key matching (including keyboard layouts and Caps Lock).
    // Leave the Edit menu and clip keys to Flutter's focused input/actions.
    if let menu = NSApplication.shared.mainMenu,
       MacosWindowCommands.performKeyEquivalent(with: event, in: menu) {
      return true
    }
    return super.performKeyEquivalent(with: event)
  }

  override var contentViewController: NSViewController? {
    get { super.contentViewController }
    set {
      // AppKit sizes the window from its controller; Flutter starts at zero.
      newValue?.view.setFrameSize(contentLayoutRect.size)
      super.contentViewController = newValue
    }
  }
}
