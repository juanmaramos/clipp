import XCTest
import Defaults
@testable import Clipp

private final class TestClipboard: Clipboard {
  var reportedSourceApp: NSRunningApplication? = .current
  private(set) var sourceAppReads = 0

  override var sourceApp: NSRunningApplication? {
    sourceAppReads += 1
    return reportedSourceApp
  }
}

// swiftlint:disable type_body_length
class ClipboardTests: XCTestCase {
  private let clipboard = TestClipboard(pasteboard: .withUniqueName())
  private var pasteboard: NSPasteboard { clipboard.pasteboard }
  private var captured: [HistoryItem] = []
  let image = NSImage(named: "NSInfo")!
  let coloredString = NSAttributedString(string: "foo",
                                         attributes: [.foregroundColor: NSColor.red])

  let dynamicType = NSPasteboard.PasteboardType(rawValue: "dyn.ah62d4qmxhk4d425try1g44pdsm11g55gsu1e82xnqzv")
  let customType = NSPasteboard.PasteboardType(rawValue: "org.maccy.ConfidentialType")
  let fileURLType = NSPasteboard.PasteboardType.fileURL
  let rtfType = NSPasteboard.PasteboardType.rtf
  let stringType = NSPasteboard.PasteboardType.string
  let tiffType = NSPasteboard.PasteboardType.tiff
  let transientType = NSPasteboard.PasteboardType.transient
  let unknownType = NSPasteboard.PasteboardType(rawValue: "com.apple.AnnotationKit.AnnotationItem")

  let savedEnabledTypes = Defaults[.enabledPasteboardTypes]
  let savedIgnoreEvents = Defaults[.ignoreEvents]
  let savedIgnoreOnlyNextEvent = Defaults[.ignoreOnlyNextEvent]
  let savedIgnoreAllAppsExceptListed = Defaults[.ignoreAllAppsExceptListed]
  let savedIgnoredApps = Defaults[.ignoredApps]
  let savedIgnoredPasteboardTypes = Defaults[.ignoredPasteboardTypes]
  let savedIgnoreRegexp = Defaults[.ignoreRegexp]

  override func setUp() {
    super.setUp()
    Defaults[.enabledPasteboardTypes] = Defaults.Keys.enabledPasteboardTypes.defaultValue
    Defaults[.ignoreAllAppsExceptListed] = false
    Defaults[.ignoreEvents] = false
    Defaults[.ignoreOnlyNextEvent] = false
    Defaults[.ignoredApps] = []
    Defaults[.ignoredPasteboardTypes] = Defaults.Keys.ignoredPasteboardTypes.defaultValue
    Defaults[.ignoreRegexp] = []
    clipboard.onNewCopy { [weak self] in self?.captured.append($0) }
  }

  override func tearDown() {
    pasteboard.releaseGlobally()
    Defaults[.enabledPasteboardTypes] = savedEnabledTypes
    Defaults[.ignoreEvents] = savedIgnoreEvents
    Defaults[.ignoreOnlyNextEvent] = savedIgnoreOnlyNextEvent
    Defaults[.ignoreAllAppsExceptListed] = savedIgnoreAllAppsExceptListed
    Defaults[.ignoredApps] = savedIgnoredApps
    Defaults[.ignoredPasteboardTypes] = savedIgnoredPasteboardTypes
    Defaults[.ignoreRegexp] = savedIgnoreRegexp
    super.tearDown()
  }

  @MainActor
  func testChangesListenerAndAddHooks() {
    let interval = Defaults[.clipboardCheckInterval]
    // Keep the host application's shared clipboard observer from starting a second timer.
    Defaults.withoutPropagation { Defaults[.clipboardCheckInterval] = 0.05 }
    defer { Defaults.withoutPropagation { Defaults[.clipboardCheckInterval] = interval } }

    let hookExpectation = expectation(description: "Polling delivers the copied text")
    clipboard.onNewCopy { item in
      XCTAssertEqual(item.text, "bar")
      hookExpectation.fulfill()
    }
    clipboard.start()
    defer { clipboard.stop() }
    writeText("bar")
    waitForExpectations(timeout: 5)
    XCTAssertEqual(captured.map(\.text), ["bar"])
  }

  @MainActor
  func testIgnoreStringWithOnlySpaces() {
    writeText(" ")
    captureChange()
    XCTAssertTrue(captured.isEmpty)
  }

  @MainActor
  func testIgnoreStringWithOnlyNewlines() {
    writeText("\n")
    captureChange()
    XCTAssertTrue(captured.isEmpty)
  }

  @MainActor
  func testDoesNotIgnoreRTF() throws {
    let text = NSAttributedString(string: "foo")
    let rtf = try XCTUnwrap(text.rtf(from: NSRange(location: 0, length: text.length), documentAttributes: [:]))
    let item = NSPasteboardItem()
    XCTAssertTrue(item.setData(rtf, forType: .rtf))
    writeItems([item])
    captureChange()
    XCTAssertEqual(captured.map(\.rtfData), [rtf])
  }

  @MainActor
  func testDoesNotIgnoreHTML() {
    let html = "<p>foo</p>"
    pasteboard.declareTypes([.html], owner: nil)
    XCTAssertTrue(pasteboard.setString(html, forType: .html))
    captureChange()
    XCTAssertEqual(captured.map(\.htmlData), [Data(html.utf8)])
  }

  @MainActor
  func testIgnoreEventsIsEnabled() {
    Defaults[.ignoreEvents] = true
    writeText("foo")
    captureChange()
    XCTAssertTrue(captured.isEmpty)
  }

  @MainActor
  func testIgnoreOnlyNextEventIsEnabled() {
    Defaults[.ignoreEvents] = true
    Defaults[.ignoreOnlyNextEvent] = true
    writeText("foo")
    captureChange()
    XCTAssertTrue(captured.isEmpty)
    XCTAssertTrue(Defaults[.ignoreEvents])
    XCTAssertFalse(Defaults[.ignoreOnlyNextEvent])
  }

  @MainActor
  func testIgnoreApplication() throws {
    Defaults[.ignoredApps] = [try XCTUnwrap(clipboard.sourceApp?.bundleIdentifier)]
    writeText("blocked")
    captureChange()
    XCTAssertTrue(captured.isEmpty)

    Defaults[.ignoredApps] = ["com.example.OtherApp"]
    writeText("allowed")
    captureChange()
    XCTAssertEqual(captured.map(\.text), ["allowed"])
  }

  @MainActor
  func testIgnoreAllApplicationsExcept() throws {
    let app = try XCTUnwrap(clipboard.reportedSourceApp?.bundleIdentifier)
    Defaults[.ignoreAllAppsExceptListed] = true
    Defaults[.ignoredApps] = ["com.example.OtherApp"]
    writeText("blocked")
    captureChange()
    XCTAssertTrue(captured.isEmpty)

    Defaults[.ignoredApps] = [app]
    writeText("allowed")
    captureChange()
    XCTAssertEqual(captured.map(\.text), ["allowed"])
    XCTAssertEqual(captured.map(\.application), [app])
    XCTAssertEqual(clipboard.sourceAppReads, 2)
  }

  @MainActor
  func testIgnoreUnknownApplicationWhenOnlyListedAppsAreAllowed() throws {
    Defaults[.ignoreAllAppsExceptListed] = true
    Defaults[.ignoredApps] = [try XCTUnwrap(clipboard.reportedSourceApp?.bundleIdentifier)]
    clipboard.reportedSourceApp = nil

    writeText("blocked")
    captureChange()
    XCTAssertTrue(captured.isEmpty)
  }

  @MainActor
  func testAcceptUnknownApplicationWhenListedAppsAreExcluded() {
    Defaults[.ignoredApps] = ["com.example.OtherApp"]
    clipboard.reportedSourceApp = nil

    writeText("allowed")
    captureChange()
    XCTAssertEqual(captured.map(\.text), ["allowed"])
    XCTAssertEqual(captured.map(\.application), [nil])
  }

  @MainActor
  func testIgnoreTransientTypes() {
    writeText("bar", with: [transientType])
    XCTAssertTrue(pasteboard.types?.contains(transientType) == true)
    captureChange()
    XCTAssertTrue(captured.isEmpty)
  }

  @MainActor
  func testIgnoreCustomTypes() {
    Defaults[.ignoredPasteboardTypes] = [customType.rawValue]
    writeText("bar", with: [customType])
    XCTAssertTrue(pasteboard.types?.contains(customType) == true)
    captureChange()
    XCTAssertTrue(captured.isEmpty)
  }

  @MainActor
  func testIgnoreCopiesWithUnknownTypes() {
    pasteboard.declareTypes([unknownType], owner: nil)
    XCTAssertTrue(pasteboard.setString(" ", forType: unknownType))
    captureChange()
    XCTAssertTrue(captured.isEmpty)
  }

  @MainActor
  func testCopy() {
    let imageData = image.tiffRepresentation!
    let contents = [
      HistoryItemContent(type: stringType.rawValue, value: "foo".data(using: .utf8)!),
      HistoryItemContent(type: tiffType.rawValue, value: imageData),
      HistoryItemContent(type: fileURLType.rawValue, value: "file://foo.bar".data(using: .utf8)!)
    ]
    let item = HistoryItem()
    Storage.shared.context.insert(item)
    item.contents = contents
    item.application = "com.foo.bar"
    clipboard.copy(item)
    XCTAssertEqual(pasteboard.string(forType: .string), "foo")
    XCTAssertEqual(pasteboard.data(forType: .tiff), imageData)
    XCTAssertEqual(pasteboard.string(forType: .fileURL), "file://foo.bar")
    XCTAssertEqual(pasteboard.string(forType: .fromMaccy), "")
    XCTAssertEqual(pasteboard.string(forType: .source), "com.foo.bar")
  }

  @MainActor
  func testCopyWithoutFormatting() {
    let contents = [
      HistoryItemContent(type: stringType.rawValue, value: "foo".data(using: .utf8)!),
      HistoryItemContent(type: fileURLType.rawValue, value: "file://foo.bar".data(using: .utf8)!),
      HistoryItemContent(type: rtfType.rawValue,
                         value: coloredString.rtf(from: NSRange(location: 0, length: coloredString.length),
                                                  documentAttributes: [:]))
    ]
    let item = HistoryItem()
    Storage.shared.context.insert(item)
    item.contents = contents
    item.application = "com.foo.bar"
    clipboard.copy(item, removeFormatting: true)
    XCTAssertEqual(pasteboard.string(forType: .string), "foo")
    XCTAssertEqual(pasteboard.string(forType: .fromMaccy), "")
    XCTAssertEqual(pasteboard.string(forType: .source), "com.foo.bar")
    XCTAssertEqual(pasteboard.string(forType: .fileURL), "file://foo.bar")
    XCTAssertNil(pasteboard.data(forType: .rtf))
  }

  @MainActor
  func testHandlesItemsWithoutData() throws {
    Defaults[.enabledPasteboardTypes] = [.fileURL, .string]
    writeText("bar", with: [.fileURL])
    captureChange()

    let item = try XCTUnwrap(pasteboard.pasteboardItems?.first)
    XCTAssertTrue(Set(item.types).isSuperset(of: [.fileURL, .string]))
    XCTAssertNil(item.data(forType: .fileURL))
    XCTAssertEqual(item.string(forType: .string), "bar")

    XCTAssertEqual(captured.count, 1)
    let savedItem = try XCTUnwrap(captured.first)
    XCTAssertEqual(savedItem.text, "bar")
    XCTAssertTrue(savedItem.fileURLs.isEmpty)
  }

  @MainActor
  func testMergesMultipleItems() throws {
    let item1 = NSPasteboardItem()
    XCTAssertTrue(item1.setString("foo", forType: .string))
    let item2 = NSPasteboardItem()
    let imageData = try XCTUnwrap(image.tiffRepresentation)
    XCTAssertTrue(item2.setData(imageData, forType: .tiff))
    writeItems([item1, item2])
    captureChange()

    XCTAssertEqual(captured.count, 1)
    let savedItem = try XCTUnwrap(captured.first)
    XCTAssertEqual(savedItem.text, "foo")
    XCTAssertEqual(savedItem.imageData, imageData)
    XCTAssertEqual(Set(savedItem.contents.map(\.type)), [tiffType.rawValue, stringType.rawValue])
  }

  @MainActor
  func testRemovesDisabledTypes() {
    Defaults[.enabledPasteboardTypes] = [.fileURL]
    let item = NSPasteboardItem()
    let fileURL = Data("file://foo.bar".utf8)
    XCTAssertTrue(item.setString("foo", forType: .string))
    XCTAssertTrue(item.setData(image.tiffRepresentation!, forType: .tiff))
    XCTAssertTrue(item.setData(fileURL, forType: .fileURL))
    writeItems([item])
    captureChange()

    XCTAssertEqual(captured.map { $0.contents.map(\.type) }, [[fileURLType.rawValue]])
    XCTAssertEqual(captured.first?.contents.first?.value, fileURL)
  }

  @MainActor
  func testRemovesDynamicTypes() {
    let item = NSPasteboardItem()
    XCTAssertTrue(item.setString("foo", forType: .string))
    XCTAssertTrue(item.setData(Data(), forType: dynamicType))
    writeItems([item])
    captureChange()

    XCTAssertEqual(captured.map(\.text), ["foo"])
    XCTAssertEqual(captured.map { $0.contents.map(\.type) }, [[stringType.rawValue]])
  }

  private func writeText(_ text: String, with additionalTypes: [NSPasteboard.PasteboardType] = [],
                         file: StaticString = #filePath, line: UInt = #line) {
    pasteboard.declareTypes([.string] + additionalTypes, owner: nil)
    XCTAssertTrue(pasteboard.setString(text, forType: .string), file: file, line: line)
  }

  private func writeItems(_ items: [NSPasteboardItem], file: StaticString = #filePath, line: UInt = #line) {
    pasteboard.clearContents()
    XCTAssertTrue(pasteboard.writeObjects(items), file: file, line: line)
  }

  @MainActor
  private func captureChange(file: StaticString = #filePath, line: UInt = #line) {
    let newChangeCount = pasteboard.changeCount
    XCTAssertNotEqual(newChangeCount, clipboard.changeCount, file: file, line: line)
    clipboard.checkForChangesInPasteboard()
    XCTAssertEqual(clipboard.changeCount, newChangeCount, file: file, line: line)
  }
}
// swiftlint:enable type_body_length
