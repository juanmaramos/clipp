import SwiftUI

struct ConfirmationView<Content: View>: View {
  @Bindable var item: FooterItem
  @ViewBuilder let content: () -> Content

  var body: some View {
    if let confirmation = item.confirmation {
      let button = actionAnchor
        .confirmationDialog(confirmation.message, isPresented: $item.showConfirmation, titleVisibility: .visible) {
          Button(confirmation.confirm, role: .destructive) {
            item.confirmAction()
          }
          Button(confirmation.cancel, role: .cancel) {}
        } message: {
          Text(confirmation.comment)
        }
      if let suppressConfirmation = item.suppressConfirmation {
        button.dialogSuppressionToggle(isSuppressed: suppressConfirmation)
      } else {
        button
      }
    } else {
      actionButton
    }
  }

  private var actionAnchor: some View {
    // Keep the dialog presenter mounted when its modifier-only row disappears.
    ZStack {
      if item.isVisible { actionButton }
    }
    .frame(maxWidth: .infinity, minHeight: Popup.itemHeight)
  }

  private var actionButton: some View {
    Button {
      if item.isVisible { item.requestAction() }
    } label: {
      content().contentShape(Rectangle())
    }
    .buttonStyle(.plain)
  }
}
