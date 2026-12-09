import AppIntents

struct Select: AppIntent, CustomIntentMigratedAppIntent {
  static let intentClassName = "SelectIntent"

  static var title: LocalizedStringResource = "Select Item in Clipboard History"
  static var description = IntentDescription("""
  Selects an item in Clipp clipboard history.
  Depending on Clipp settings, it might trigger pasting of the selected item.
  """)

  static var parameterSummary: some ParameterSummary {
    Summary("Select \(\.$number) Item in Clipboard History")
  }

  @Parameter(title: "Number", default: 1, requestValueDialog: "What is the number of the item?")
  var number: Int

  @MainActor
  func perform() async throws -> some IntentResult & ReturnsValue<String> {
    let history = AppState.shared.history
    guard let item = history.item(atPosition: number) else {
      throw AppIntentError.notFound
    }

    let value = item.title
    history.select(item)

    return .result(value: value)
  }
}
