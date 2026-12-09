import AppIntents

struct Delete: AppIntent, CustomIntentMigratedAppIntent {
  static let intentClassName = "DeleteIntent"

  static var title: LocalizedStringResource = "Delete Item from Clipboard History"
  static var description = IntentDescription("Deletes an item from Clipp clipboard history.")

  @Parameter(title: "Number", default: 1)
  var number: Int

  static var parameterSummary: some ParameterSummary {
    Summary("Delete \(\.$number) Item from Clipboard History")
  }

  @MainActor
  func perform() async throws -> some IntentResult {
    let history = AppState.shared.history
    guard let item = history.item(atPosition: number) else {
      throw AppIntentError.notFound
    }

    history.delete(item)

    return .result()
  }
}
