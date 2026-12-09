import AppKit
import SwiftUI
import Defaults

struct AppearanceSettingsPane: View {
  private static let availableHighlightMatches: [HighlightMatch] = [.color, .bold]

  @Default(.popupPosition) private var popupAt
  @Default(.popupScreen) private var popupScreen
  @Default(.pinTo) private var pinTo
  @Default(.imageMaxHeight) private var imageHeight
  @Default(.previewDelay) private var previewDelay
  @Default(.highlightMatch) private var highlightMatch
  @Default(.menuIcon) private var menuIcon
  @Default(.showInStatusBar) private var showInStatusBar
  @Default(.showSearch) private var showSearch
  @Default(.searchVisibility) private var searchVisibility
  @Default(.showFooter) private var showFooter
  @Default(.windowPosition) private var windowPosition
  @Default(.showApplicationIcons) private var showApplicationIcons

  @State private var screens = NSScreen.screens

  private let searchFieldHelp = String(localized: "SearchFieldHelp",
                                       defaultValue: "Type in Clipp to filter the list, even when the field is hidden.",
                                       table: "AppearanceSettings")

  private let imageHeightFormatter: NumberFormatter = {
    let formatter = NumberFormatter()
    formatter.minimum = 1
    formatter.maximum = 200
    return formatter
  }()

  private let previewDelayFormatter: NumberFormatter = {
    let formatter = NumberFormatter()
    formatter.minimum = 200
    formatter.maximum = 3000
    return formatter
  }()

  var body: some View {
    Form {
      LabeledContent(String(localized: "PopupAt", table: "AppearanceSettings")) {
        HStack {
          if popupAt == .lastPosition {
            Button {
              _windowPosition.reset()
            } label: {
              Image(systemName: "arrow.uturn.backward.circle.fill")
                .imageScale(.large)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(Text("PopupAtLastLocationReset", tableName: "AppearanceSettings"))
            .help(Text("PopupAtLastLocationReset", tableName: "AppearanceSettings"))
            .disabled(windowPosition == _windowPosition.defaultValue)
          }

          Picker("", selection: $popupAt) {
            ForEach(PopupPosition.allCases) { position in
              if position == .center || position == .lastPosition, screens.count > 1 {
                screenPicker(for: position)
              } else {
                Text(position.description)
              }
            }
          }
          .labelsHidden()
          .help(Text("PopupAtTooltip", tableName: "AppearanceSettings"))
        }
      }

      LabeledContent(String(localized: "PinTo", table: "AppearanceSettings")) {
        Picker("", selection: $pinTo) {
          ForEach(PinsPosition.allCases) { position in
            Text(position.description)
          }
        }
        .labelsHidden()
        .help(Text("PinToTooltip", tableName: "AppearanceSettings"))
      }

      LabeledContent(String(localized: "ImageHeight", table: "AppearanceSettings")) {
        HStack {
          HStack(alignment: .firstTextBaseline, spacing: 4) {
            TextField("", value: $imageHeight, formatter: imageHeightFormatter)
              .multilineTextAlignment(.trailing)
              .frame(width: 120)
              .accessibilityLabel(Text("ImageHeight", tableName: "AppearanceSettings"))
              .help(Text("ImageHeightTooltip", tableName: "AppearanceSettings"))
            Text(String(localized: "ImageHeightUnit", defaultValue: "pt", table: "AppearanceSettings"))
              .foregroundStyle(.secondary)
              .frame(minWidth: 20, alignment: .leading)
          }
          Stepper("", value: $imageHeight, in: 1...200)
            .labelsHidden()
            .accessibilityLabel(Text("ImageHeight", tableName: "AppearanceSettings"))
        }
      }

      LabeledContent(String(localized: "PreviewDelay", table: "AppearanceSettings")) {
        HStack {
          HStack(alignment: .firstTextBaseline, spacing: 4) {
            TextField("", value: $previewDelay, formatter: previewDelayFormatter)
              .multilineTextAlignment(.trailing)
              .frame(width: 120)
              .accessibilityLabel(Text("PreviewDelay", tableName: "AppearanceSettings"))
              .help(Text("PreviewDelayTooltip", tableName: "AppearanceSettings"))
            Text(String(localized: "PreviewDelayUnit", defaultValue: "ms", table: "AppearanceSettings"))
              .foregroundStyle(.secondary)
              .frame(minWidth: 20, alignment: .leading)
          }
          Stepper("", value: $previewDelay, in: 200...3000)
            .labelsHidden()
            .accessibilityLabel(Text("PreviewDelay", tableName: "AppearanceSettings"))
        }
      }

      LabeledContent(String(localized: "HighlightMatches", table: "AppearanceSettings")) {
        Picker("", selection: highlightMatchBinding) {
          ForEach(Self.availableHighlightMatches) { match in
            Text(match.description)
          }
        }
        .labelsHidden()
        .help(Text("HighlightMatchesTooltip", tableName: "AppearanceSettings"))
      }

      Section {
        Defaults.Toggle(key: .showSpecialSymbols) {
          Text("ShowSpecialSymbols", tableName: "AppearanceSettings")
        }
        .help(Text("ShowSpecialSymbolsTooltip", tableName: "AppearanceSettings"))

        Picker(selection: Self.visibleSelection(isShown: $showInStatusBar, remembered: $menuIcon)) {
          Text(String(localized: "MenuIconHidden", defaultValue: "Don’t show", table: "AppearanceSettings"))
            .tag(nil as MenuIcon?)
          ForEach(MenuIcon.allCases) { icon in
            Label {
              Text(icon.title)
            } icon: {
              Image(nsImage: icon.image)
            }
            .tag(icon as MenuIcon?)
          }
        } label: {
          Text("ShowMenuIcon", tableName: "AppearanceSettings")
        }

        Defaults.Toggle(key: .notifyOnCopy) {
          Text("NotifyOnCopy", tableName: "AppearanceSettings")
        }

        Picker(selection: Self.visibleSelection(isShown: $showSearch, remembered: $searchVisibility)) {
          ForEach(SearchVisibility.allCases) { visibility in
            Text(visibility.description).tag(visibility as SearchVisibility?)
          }
          Text(String(localized: "SearchVisibilityNever", defaultValue: "Never", table: "AppearanceSettings"))
            .tag(nil as SearchVisibility?)
        } label: {
          VStack(alignment: .leading, spacing: 4) {
            Text("ShowSearchField", tableName: "AppearanceSettings")
            Text(searchFieldHelp)
              .font(.caption)
              .foregroundStyle(.secondary)
              .fixedSize(horizontal: false, vertical: true)
          }
        }
        .accessibilityLabel(Text("ShowSearchField", tableName: "AppearanceSettings"))
        .accessibilityHint(Text(searchFieldHelp))
        Defaults.Toggle(key: .showTitle) {
          Text("ShowTitleBeforeSearchField", tableName: "AppearanceSettings")
        }
        Defaults.Toggle(key: .showApplicationIcons) {
          Text("ShowApplicationIcons", tableName: "AppearanceSettings")
        }

        Defaults.Toggle(key: .showFooter) {
          Text("ShowFooter", tableName: "AppearanceSettings")
        }
      } footer: {
        if !showFooter {
          Text("OpenPreferencesWarning", tableName: "AppearanceSettings")
            .fixedSize(horizontal: false, vertical: true)
            .font(.caption)
            .foregroundStyle(.secondary)
        }
      }
    }
    .formStyle(.grouped)
    .onReceive(NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)) { _ in
      screens = NSScreen.screens
    }
  }

  static func visibleSelection<Value>(isShown: Binding<Bool>, remembered: Binding<Value>) -> Binding<Value?> {
    Binding {
      isShown.wrappedValue ? remembered.wrappedValue : nil
    } set: { selection in
      if let selection { remembered.wrappedValue = selection }
      isShown.wrappedValue = selection != nil
    }
  }

  @ViewBuilder
  private func screenPicker(for position: PopupPosition) -> some View {
    let screenBinding: Binding<Int> = Binding {
      selectedScreenIndex
    } set: {
      popupScreen = $0
      popupAt = position
    }

    Picker(selection: screenBinding) {
      Text(labelForScreen(index: 0))
        .tag(0)

      ForEach(screens.indices, id: \.self) { index in
        Text(labelForScreen(index: index + 1))
          .tag(index + 1)
      }
    } label: {
      if popupAt == position {
        Text("\(position.description) (\(labelForScreen(index: selectedScreenIndex)))")
      } else {
        Text(position.description)
      }
    }
  }

  private var selectedScreenIndex: Int {
    NSScreen.resolvedPopupScreenIndex(popupScreen, screenCount: screens.count)
  }

  private func labelForScreen(index screenIndex: Int) -> String {
    switch screenIndex {
    case 0:
      return String(localized: "ActiveScreen", table: "AppearanceSettings")
    case _:
      return screens[screenIndex - 1].localizedName
    }
  }

  private var highlightMatchBinding: Binding<HighlightMatch> {
    Binding {
      Self.availableHighlightMatches.contains(highlightMatch) ? highlightMatch : .color
    } set: {
      highlightMatch = $0
    }
  }
}

#Preview {
  AppearanceSettingsPane()
    .environment(\.locale, .init(identifier: "en"))
}
