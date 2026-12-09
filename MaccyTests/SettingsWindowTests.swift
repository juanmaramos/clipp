import AppKit
import Defaults
import enum Settings.Settings
import SwiftUI
import XCTest
@testable import Clipp

@MainActor
final class SettingsWindowTests: XCTestCase {
  private var domain: String!
  private var preferences: UserDefaults!

  override func setUpWithError() throws {
    domain = "ClippSettingsTests.\(UUID().uuidString)"
    preferences = UserDefaults(suiteName: domain)!
  }

  override func tearDownWithError() throws {
    preferences.removePersistentDomain(forName: domain)
  }

  private func controller() -> ClippSettingsWindowController {
    ClippSettingsWindowController(panes: [
      ClippSettingsPane(identifier: .general, title: "General", toolbarIcon: NSImage()) {
        Text("A short setting").frame(maxWidth: .infinity, maxHeight: .infinity)
      },
      ClippSettingsPane(identifier: .snippets, title: "Snippets", toolbarIcon: NSImage()) {
        ScrollView { Text(String(repeating: "A long translated description with multiple lines. ", count: 100)) }
      }
    ], preferences: preferences)
  }

  private func storedPreference<Value>(_ original: Defaults.Key<Value>) -> Binding<Value> {
    let key = Defaults.Key(original.name, default: original.defaultValue, suite: preferences)
    return Binding(get: { Defaults[key] }, set: { Defaults[key] = $0 })
  }

  func testSearchFieldPickerPreservesTheExistingSearchPreferences() {
    let isShown = storedPreference(.showSearch)
    let remembered = storedPreference(.searchVisibility)
    isShown.wrappedValue = false
    remembered.wrappedValue = .duringSearch
    let picker = AppearanceSettingsPane.visibleSelection(isShown: isShown, remembered: remembered)
    XCTAssertNil(picker.wrappedValue)

    picker.wrappedValue = .always
    XCTAssertTrue(isShown.wrappedValue)
    XCTAssertEqual(remembered.wrappedValue, .always)
    XCTAssertEqual(picker.wrappedValue, .always)

    picker.wrappedValue = .duringSearch
    XCTAssertTrue(isShown.wrappedValue)
    XCTAssertEqual(remembered.wrappedValue, .duringSearch)

    picker.wrappedValue = nil
    XCTAssertFalse(isShown.wrappedValue)
    XCTAssertEqual(remembered.wrappedValue, .duringSearch)
    XCTAssertNil(picker.wrappedValue)
  }

  func testMenuIconPickerRemembersTheIconWhenItIsHidden() {
    let isShown = storedPreference(.showInStatusBar)
    let remembered = storedPreference(.menuIcon)
    let picker = AppearanceSettingsPane.visibleSelection(isShown: isShown, remembered: remembered)

    isShown.wrappedValue = false
    remembered.wrappedValue = .scissors
    XCTAssertNil(picker.wrappedValue)
    isShown.wrappedValue = true
    XCTAssertEqual(picker.wrappedValue, .scissors)

    for icon in MenuIcon.allCases {
      picker.wrappedValue = icon
      XCTAssertTrue(isShown.wrappedValue)
      XCTAssertEqual(remembered.wrappedValue, icon)
      XCTAssertEqual(picker.wrappedValue, icon)

      picker.wrappedValue = nil
      XCTAssertFalse(isShown.wrappedValue)
      XCTAssertEqual(remembered.wrappedValue, icon)
      XCTAssertNil(picker.wrappedValue)
    }
  }

  func testSearchFieldVisibilityFollowsThePickerWhileTyping() {
    let appState = AppState.shared
    let previousHistory = appState.history
    let previousSelection = appState.selection
    let previousVisibility = Defaults[.showSearch]
    let previousMode = Defaults[.searchVisibility]
    let history = History()
    appState.history = history
    defer {
      appState.history = previousHistory
      appState.selection = previousSelection
      Defaults[.showSearch] = previousVisibility
      Defaults[.searchVisibility] = previousMode
    }

    let picker = AppearanceSettingsPane.visibleSelection(
      isShown: Binding(get: { Defaults[.showSearch] }, set: { Defaults[.showSearch] = $0 }),
      remembered: Binding(get: { Defaults[.searchVisibility] }, set: { Defaults[.searchVisibility] = $0 })
    )
    let modes: [(selection: SearchVisibility?, empty: Bool, typing: Bool)] = [
      (.always, true, true),
      (.duringSearch, false, true),
      (nil, false, false)
    ]
    for mode in modes {
      picker.wrappedValue = mode.selection
      history.searchQuery = ""
      history.flushPendingSearch()
      XCTAssertEqual(appState.searchVisible, mode.empty)
      history.searchQuery = "clipboard"
      history.flushPendingSearch()
      XCTAssertEqual(appState.searchVisible, mode.typing)
      XCTAssertEqual(history.searchQuery, "clipboard")
    }
  }

  func testSwitchingBetweenDifferentContentsKeepsUserFrameAndSingleVisiblePane() throws {
    let controller = controller()
    let window = try XCTUnwrap(controller.window)
    defer { controller.close() }
    XCTAssertTrue(window.styleMask.contains(.resizable))
    window.setFrame(NSRect(x: window.frame.minX, y: window.frame.minY, width: 820, height: 600), display: false)
    let resized = window.frame
    for identifier in [Settings.PaneIdentifier.snippets, .general, .snippets] {
      controller.selectPane(identifier)
      window.contentView?.layoutSubtreeIfNeeded()
      XCTAssertEqual(window.frame, resized)
      XCTAssertEqual(window.contentViewController?.children.count, 1)
      XCTAssertEqual(window.toolbar?.selectedItemIdentifier?.rawValue, identifier.rawValue)
    }
  }

  func testReopeningRestoresCategoryAndUserSize() throws {
    let first = controller()
    let window = try XCTUnwrap(first.window)
    window.setFrame(NSRect(origin: window.frame.origin, size: NSSize(width: 760, height: 560)), display: false)
    first.selectPane(.snippets)
    first.close()
    let reopened = controller()
    defer { reopened.close() }
    XCTAssertEqual(reopened.window?.frame.size, window.frame.size)
    XCTAssertEqual(reopened.window?.title, "Snippets")
  }

  func testRealPanesKeepWindowHeightAfterTheyAreDisplayed() throws {
    let panes: [ClippSettingsPane] = [
      ClippSettingsPane(identifier: .general, title: "General", toolbarIcon: NSImage()) { GeneralSettingsPane() },
      ClippSettingsPane(identifier: .appearance, title: "Appearance", toolbarIcon: NSImage()) { AppearanceSettingsPane() },
      ClippSettingsPane(identifier: .pins, title: "Pins", toolbarIcon: NSImage()) {
        PinsSettingsPane().environment(AppState.shared).modelContainer(Storage.shared.container)
      },
      ClippSettingsPane(identifier: .snippets, title: "Snippets", toolbarIcon: NSImage()) { SnippetsSettingsPane() },
      ClippSettingsPane(identifier: .storage, title: "History", toolbarIcon: NSImage()) { StorageSettingsPane() },
      ClippSettingsPane(identifier: .statistics, title: "Time saved", toolbarIcon: NSImage()) { StatisticsSettingsPane() }
    ]
    let controller = ClippSettingsWindowController(panes: panes, preferences: preferences)
    let window = try XCTUnwrap(controller.window)
    defer { controller.close() }
    controller.show()
    let visible = try XCTUnwrap(window.screen).visibleFrame
    XCTAssertEqual(window.maxSize, visible.size)
    XCTAssertEqual(window.minSize, NSSize(width: min(700, visible.width), height: min(520, visible.height)))
    for size in [NSSize(width: 780, height: 680), NSSize(width: 700, height: 520)] {
      let expected = NSSize(width: min(size.width, visible.width), height: min(size.height, visible.height))
      window.setFrame(NSRect(origin: window.frame.origin, size: expected), display: true)
      for pane in panes {
        controller.selectPane(pane.identifier)
        window.contentView?.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.1))
        XCTAssertEqual(window.frame.size, expected, pane.title)
      }
    }
    window.setContentSize(NSSize(width: visible.width * 2, height: visible.height * 2))
    XCTAssertLessThanOrEqual(window.frame.width, visible.width)
    XCTAssertLessThanOrEqual(window.frame.height, visible.height)
  }

  func testWindowFromDisconnectedDisplayFitsCurrentVisibleArea() {
    let visible = NSRect(x: 0, y: 80, width: 1280, height: 720)
    let offscreen = NSRect(x: 2100, y: -500, width: 1500, height: 1100)
    let restored = ClippSettingsWindowController.constrainedFrame(offscreen, to: visible)
    XCTAssertTrue(visible.contains(restored))
    XCTAssertEqual(restored.size, visible.size)
  }

  func testUnavailablePopupScreenFallsBackWithoutForgettingTheSavedDisplay() {
    let screen = storedPreference(.popupScreen)
    screen.wrappedValue = 3
    XCTAssertEqual(NSScreen.resolvedPopupScreenIndex(screen.wrappedValue, screenCount: 2), 0)
    XCTAssertEqual(NSScreen.resolvedPopupScreenIndex(screen.wrappedValue, screenCount: 3), 3)
    XCTAssertEqual(screen.wrappedValue, 3)
  }

  func testPopupScreenResolutionHandlesOutOfRangeValues() {
    for stored in [Int.min, -1, 0, 3, Int.max] {
      XCTAssertEqual(NSScreen.resolvedPopupScreenIndex(stored, screenCount: 2), 0)
    }
    XCTAssertEqual(NSScreen.resolvedPopupScreenIndex(1, screenCount: 0), 0)
    XCTAssertEqual(NSScreen.resolvedPopupScreenIndex(1, screenCount: 2), 1)
    XCTAssertEqual(NSScreen.resolvedPopupScreenIndex(2, screenCount: 2), 2)
  }

  func testClampingPreservesValidUserFrameOnAnotherDisplay() {
    let visible = NSRect(x: -1440, y: -100, width: 1440, height: 900)
    let userFrame = NSRect(x: -1200, y: 0, width: 900, height: 650)
    XCTAssertEqual(ClippSettingsWindowController.constrainedFrame(userFrame, to: visible), userFrame)
  }

  func testSmallDisplayCapsThePreferredMinimumFrame() {
    let visible = NSRect(x: 0, y: 0, width: 640, height: 480)
    let restored = ClippSettingsWindowController.constrainedFrame(.zero, to: visible)
    XCTAssertTrue(visible.contains(restored))
    XCTAssertEqual(restored.size, visible.size)
  }
}
