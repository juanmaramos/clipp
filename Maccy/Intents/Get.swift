import Foundation
import AppIntents

struct Get: AppIntent, CustomIntentMigratedAppIntent {
  static let intentClassName = "GetIntent"

  static var title: LocalizedStringResource = "Get Item from Clipboard History"
  static var description = IntentDescription("""
  Gets an item from Clipp clipboard history.
  The returned item can be used to access its plain/rich/HTML text, image contents or file location.
  """)

  @Parameter(title: "Selected", default: true)
  var selected: Bool

  @Parameter(title: "Number", default: 1)
  var number: Int

  static var parameterSummary: some ParameterSummary {
    When(\.$selected, .equalTo, false) {
      Summary {
        \.$number
        \.$selected
      }
    } otherwise: {
      Summary {
        \.$selected
      }
    }
  }

  @MainActor
  func perform() async throws -> some IntentResult & ReturnsValue<HistoryItemAppEntity> {
    let history = AppState.shared.history
    let entry = selected ? history.selectedItem : history.item(atPosition: number)
    guard let item = entry?.item else {
      throw AppIntentError.notFound
    }

    let intentItem = HistoryItemAppEntity()
    intentItem.text = item.text

    if let html = item.htmlData {
      intentItem.html = String(data: html, encoding: .utf8)
    }

    if let fileURL = item.fileURLs.first {
      intentItem.file = fileURL
    }

    if let imageData = item.imageData {
      intentItem.image = try Self.exportImage(imageData)
    }

    if let rtf = item.rtfData {
      intentItem.richText = String(data: rtf, encoding: .utf8)
    }

    return .result(value: intentItem)
  }

  static func exportImage(_ data: Data, to directory: URL = .temporaryDirectory) throws -> URL {
    let file = directory.appending(path: "Clipp-\(UUID().uuidString).png")
    try data.write(to: file, options: [.atomic, .completeFileProtection])
    return file
  }
}
