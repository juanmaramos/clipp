import Defaults
import SwiftUI

struct FooterView: View {
  @Bindable var footer: Footer

  @Environment(AppState.self) private var appState
  @Environment(ModifierFlags.self) private var modifierFlags
  @Default(.showFooter) private var showFooter

  var body: some View {
    VStack(spacing: 0) {
      sectionDivider

      if appState.showingSnippets {
        HStack {
          Button("Manage snippets…") { appState.popup.close(); appState.openPreferences(pane: .snippets) }
            .buttonStyle(.plain)
          Spacer()
          Text(Defaults[.pasteByDefault] ? "↩ Paste · ⌘1–9" : "↩ Copy · ⌘1–9")
            .font(.caption).foregroundStyle(.secondary)
        }.padding(.horizontal, 10).padding(.vertical, 5)
      } else {
        FooterItemView(item: footer.settings)
        FooterItemView(item: footer.about)
        sectionDivider
        ZStack {
          FooterItemView(item: footer.clearHistory)
          FooterItemView(item: footer.clearHistoryAndPins)
        }
        sectionDivider
        FooterItemView(item: footer.quit)
      }
    }
    .background {
      GeometryReader { geo in
        Color.clear
          .task(id: geo.size.height) {
            appState.popup.footerHeight = geo.size.height
          }
      }
    }
    .onChange(of: modifierFlags.flags, initial: true) {
      if let selection = footer.updateClearAction(for: modifierFlags.flags) {
        appState.selection = selection
      }
    }
    .opacity(showFooter ? 1 : 0)
    .allowsHitTesting(showFooter)
    .accessibilityHidden(!showFooter)
    .frame(maxHeight: showFooter ? nil : 0)
  }

  private var sectionDivider: some View {
    Divider()
      .padding(.horizontal, 10)
      .padding(.vertical, 6)
  }
}
