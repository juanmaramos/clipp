import SwiftUI
import Defaults

struct StorageSettingsPane: View {
  @Default(.size) private var size
  @Default(.sortBy) private var sortBy

  @Default(.enabledPasteboardTypes) private var enabledTypes
  @State private var exclusionsShown = false

  private let historyLimitHelp = String(localized: "HistoryLimitHelp", defaultValue: "Pins don’t count toward this limit.",
                                       table: "StorageSettings")

  private var historyLimitUnit: String {
    size == 1
      ? String(localized: "HistoryLimitSingleUnit", defaultValue: "item", table: "StorageSettings")
      : String(localized: "HistoryLimitUnit", defaultValue: "items", table: "StorageSettings")
  }

  private let sizeFormatter: NumberFormatter = {
    let formatter = NumberFormatter()
    formatter.minimum = 1
    formatter.maximum = 999
    return formatter
  }()

  var body: some View {
    Form {
      Section {
        Toggle(
          isOn: binding(for: StorageType.files),
          label: { Text("Files", tableName: "StorageSettings") }
        )
        Toggle(
          isOn: binding(for: StorageType.images),
          label: { Text("Images", tableName: "StorageSettings") }
        )
        Toggle(
          isOn: binding(for: StorageType.text),
          label: { Text("Text", tableName: "StorageSettings") }
        )
        Text("SaveDescription", tableName: "StorageSettings")
          .controlSize(.small)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
      }

      LabeledContent {
        HStack {
          HStack(alignment: .firstTextBaseline, spacing: 4) {
            TextField("", value: $size, formatter: sizeFormatter)
              .multilineTextAlignment(.trailing)
              .frame(width: 80)
              .accessibilityLabel(Text("Size", tableName: "StorageSettings"))
              .help(Text("SizeTooltip", tableName: "StorageSettings"))
            Text(historyLimitUnit)
              .foregroundStyle(.secondary)
          }
          Stepper("", value: $size, in: 1...999)
            .labelsHidden()
            .accessibilityLabel(Text("Size", tableName: "StorageSettings"))
        }
      } label: {
        VStack(alignment: .leading, spacing: 4) {
          Text("Size", tableName: "StorageSettings")
          Text(historyLimitHelp)
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
      }

      LabeledContent(String(localized: "SortBy", table: "StorageSettings")) {
        Picker("", selection: $sortBy) {
          ForEach(Sorter.By.allCases) { mode in
            Text(mode.description)
          }
        }
        .labelsHidden()
        .frame(width: 160, alignment: .leading)
        .help(Text("SortByTooltip", tableName: "StorageSettings"))
      }
      Section("Capture & privacy") {
        AdvancedSettingsPane()
        Button("Excluded apps and rules…") { exclusionsShown = true }
      }

    }
    .formStyle(.grouped)
    .sheet(isPresented: $exclusionsShown) {
      VStack {
        IgnoreSettingsPane()
        Button("Done") { exclusionsShown = false }.keyboardShortcut(.defaultAction)
      }.padding()
    }
  }

  private func binding(for storageType: StorageType) -> Binding<Bool> {
    Binding(get: { enabledTypes.isSuperset(of: storageType.types) }, set: { enabled in
      if enabled { enabledTypes.formUnion(storageType.types) }
      else { enabledTypes.subtract(storageType.types) }
    })
  }
}

#Preview {
  StorageSettingsPane()
    .environment(\.locale, .init(identifier: "en"))
}
