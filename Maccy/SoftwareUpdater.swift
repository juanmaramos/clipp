import Sparkle

@Observable
@MainActor
class SoftwareUpdater: NSObject, SPUUpdaterDelegate {
  static let shared = SoftwareUpdater()
  let isDevelopmentBuild = Bundle.main.bundleIdentifier?.hasSuffix(".dev") == true
  var allowsUpdateChecks: Bool {
    !isDevelopmentBuild && !CommandLine.arguments.contains("enable-testing") &&
      !CommandLine.arguments.contains("development-preview")
  }
  var isPrepared: Bool { updaterController != nil }

  var automaticallyChecksForUpdates = false {
    didSet {
      guard allowsUpdateChecks, let updater, updater.automaticallyChecksForUpdates != automaticallyChecksForUpdates else { return }
      updater.automaticallyChecksForUpdates = automaticallyChecksForUpdates
    }
  }

  private var updater: SPUUpdater? { updaterController?.updater }
  @ObservationIgnored
  private var automaticallyChecksForUpdatesObservation: NSKeyValueObservation?

  @ObservationIgnored
  private var updaterController: SPUStandardUpdaterController?

  func start() {
    guard updaterController == nil else { return }
    let controller = SPUStandardUpdaterController(startingUpdater: allowsUpdateChecks,
                                                  updaterDelegate: self, userDriverDelegate: nil)
    updaterController = controller
    guard allowsUpdateChecks else { return }

    automaticallyChecksForUpdates = controller.updater.automaticallyChecksForUpdates
    automaticallyChecksForUpdatesObservation = controller.updater.observe(\.automaticallyChecksForUpdates) { [weak self] _, _ in
      Task { @MainActor [weak self] in
        guard let self, let updater = self.updater else { return }
        self.automaticallyChecksForUpdates = updater.automaticallyChecksForUpdates
      }
    }
  }

  func checkForUpdates() {
    guard allowsUpdateChecks else { return }
    updater?.checkForUpdates()
  }

  nonisolated func updater(_ updater: SPUUpdater, didAbortWithError error: any Error) {
    let nsError = error as NSError
    NSLog("Sparkle update aborted [domain=%@ code=%ld]: %@", nsError.domain, nsError.code, nsError.localizedDescription)
    if let failureReason = nsError.localizedFailureReason {
      NSLog("Sparkle failure reason: %@", failureReason)
    }
    if let recoverySuggestion = nsError.localizedRecoverySuggestion {
      NSLog("Sparkle recovery suggestion: %@", recoverySuggestion)
    }
  }

  nonisolated func updater(_ updater: SPUUpdater, didFinishUpdateCycleFor updateCheck: SPUUpdateCheck, error: (any Error)?) {
    guard let error else {
      NSLog("Sparkle update cycle finished successfully for check type %ld", updateCheck.rawValue)
      return
    }

    let nsError = error as NSError
    NSLog("Sparkle update cycle finished with error [domain=%@ code=%ld]: %@", nsError.domain, nsError.code, nsError.localizedDescription)
  }
}
