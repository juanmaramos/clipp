import Defaults
import SwiftUI

@Observable
class Footer {
  let settings = FooterItem(
    title: "preferences",
    shortcuts: [KeyShortcut(key: .comma, modifierFlags: [.command])]
  ) { AppState.shared.openPreferences() }

  let about = FooterItem(title: "about", help: "about_tooltip") { AppState.shared.openAbout() }

  let clearHistory: FooterItem
  let clearHistoryAndPins: FooterItem

  let quit = FooterItem(
    title: "quit",
    shortcuts: [KeyShortcut(key: .q, modifierFlags: [.command])],
    help: "quit_tooltip"
  ) { AppState.shared.quit() }

  var items: [FooterItem] { [settings, about, clearHistory, clearHistoryAndPins, quit] }

  var visibleItems: [FooterItem] {
    Defaults[.showFooter] ? items.filter(\.isVisible) : []
  }

  var selectedItem: FooterItem? {
    willSet {
      selectedItem?.isSelected = false
      newValue?.isSelected = true
    }
  }

  init(
    clear: @escaping @MainActor () -> Void = { AppState.shared.history.clear() },
    clearAll: @escaping @MainActor () -> Void = { AppState.shared.history.clearAll() }
  ) {
    clearHistory = FooterItem(
      title: "clear",
      shortcuts: [KeyShortcut(key: .delete, modifierFlags: [.command, .option])],
      help: "clear_tooltip",
      confirmation: .init(
        message: "clear_alert_message",
        comment: "clear_alert_comment",
        confirm: "clear_alert_confirm",
        cancel: "clear_alert_cancel"
      ),
      suppressConfirmation: Binding(
        get: { Defaults[.suppressClearAlert] },
        set: { Defaults[.suppressClearAlert] = $0 }
      ),
      action: clear
    )
    clearHistoryAndPins = FooterItem(
      title: "clear_all",
      shortcuts: [KeyShortcut(key: .delete, modifierFlags: [.command, .option, .shift])],
      help: "clear_all_tooltip",
      confirmation: .init(
        message: "clear_all_alert_message",
        comment: "clear_all_alert_comment",
        confirm: "clear_alert_confirm",
        cancel: "clear_alert_cancel"
      ),
      action: clearAll
    )
    clearHistoryAndPins.isVisible = false
  }

  func updateClearAction(for flags: NSEvent.ModifierFlags) -> UUID? {
    let clearModifiers = clearHistory.shortcuts.first?.modifierFlags ?? []
    let allModifiers = clearHistoryAndPins.shortcuts.first?.modifierFlags ?? []
    let showAll = !flags.isSubset(of: clearModifiers) && flags.isSubset(of: allModifiers)
    let hidden = showAll ? clearHistory : clearHistoryAndPins
    let shown = showAll ? clearHistoryAndPins : clearHistory
    hidden.isVisible = false
    shown.isVisible = true
    return selectedItem == hidden ? shown.id : nil
  }

  @MainActor
  func handleClearShortcut(_ chord: KeyChord) -> Bool {
    switch chord {
    case .clearHistory: clearHistory.requestAction()
    case .clearHistoryAll: clearHistoryAndPins.requestAction()
    default: return false
    }
    return true
  }
}
