import AppKit
import SwiftUI

final class About {
  @MainActor
  private lazy var window: NSWindow = {
    let window = ClippAboutWindow(contentViewController: NSHostingController(rootView: AboutContent()))
    window.title = "About Clipp"
    window.styleMask = [.titled, .closable]
    window.isReleasedWhenClosed = false
    window.center()
    return window
  }()

  @MainActor
  func openAbout(_ sender: NSMenuItem?) {
    NSApp.activate()
    window.makeKeyAndOrderFront(sender)
  }
}

private final class ClippAboutWindow: NSWindow {
  override func cancelOperation(_ sender: Any?) {
    performClose(sender)
  }

  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    let modifiers = event.modifierFlags.intersection([.command, .shift, .control, .option])
    if modifiers == .command, event.charactersIgnoringModifiers?.lowercased() == "w" {
      performClose(nil)
      return true
    }
    return super.performKeyEquivalent(with: event)
  }
}

private struct AboutContent: View {
  private var version: String? {
    guard let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String else { return nil }
    if let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String {
      return "Version \(version) · Build \(build)"
    }
    return "Version \(version)"
  }

  var body: some View {
    VStack(spacing: 0) {
      Image(nsImage: NSApp.applicationIconImage)
        .resizable()
        .scaledToFit()
        .frame(width: 70, height: 70)
        .accessibilityHidden(true)
        .padding(.bottom, 10)

      Text("Clipp")
        .font(.system(size: 24, weight: .semibold))
        .accessibilityAddTraits(.isHeader)

      if let version {
        Text(version)
          .font(.system(size: 12))
          .foregroundStyle(.secondary)
          .padding(.top, 4)
      }

      VStack(spacing: 4) {
        Text("Made by")
          .font(.system(size: 12))
          .foregroundStyle(.secondary)
        Text("Juan M. Ramos")
          .font(.system(size: 14, weight: .medium))
      }
      .padding(.top, 24)

      Link("View project on GitHub", destination: URL(string: "https://github.com/juanmaramos/clipp")!)
        .font(.system(size: 12))
        .padding(.top, 16)
    }
    .padding(.vertical, 24)
    .frame(width: 320)
  }
}
