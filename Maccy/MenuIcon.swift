import AppKit
import Defaults

enum MenuIcon: String, CaseIterable, Identifiable, Defaults.Serializable {
  case clipboard
  case scissors
  case paperclip

  var id: Self { self }

  var title: String {
    switch self {
    case .clipboard:
      return String(localized: "MenuIconClipboard", defaultValue: "Clipboard", table: "AppearanceSettings")
    case .scissors:
      return String(localized: "MenuIconScissors", defaultValue: "Scissors", table: "AppearanceSettings")
    case .paperclip:
      return String(localized: "MenuIconPaperclip", defaultValue: "Paperclip", table: "AppearanceSettings")
    }
  }

  var image: NSImage {
    switch self {
    case .clipboard:
      return NSImage(named: .clipboard)!
    case .scissors:
      return NSImage(named: .scissors)!
    case .paperclip:
      return NSImage(named: .paperclip)!
    }
  }
}
