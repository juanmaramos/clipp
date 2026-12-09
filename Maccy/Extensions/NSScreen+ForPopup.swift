import AppKit.NSScreen
import Defaults

extension NSScreen {
  static var forPopup: NSScreen? {
    let screens = NSScreen.screens
    let index = resolvedPopupScreenIndex(Defaults[.popupScreen], screenCount: screens.count)
    return index == 0 ? NSScreen.main : screens[index - 1]
  }

  static func resolvedPopupScreenIndex(_ storedIndex: Int, screenCount: Int) -> Int {
    guard storedIndex > 0, storedIndex <= screenCount else { return 0 }
    return storedIndex
  }
}
