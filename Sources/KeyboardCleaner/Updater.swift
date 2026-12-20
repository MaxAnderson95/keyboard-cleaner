import AppKit
import Observation
import Sparkle

/// Sparkle's standard updater, reading `SUFeedURL` and `SUPublicEDKey` from Info.plist.
///
/// Keyboard Cleaner locks all input from launch until the clean finishes, so Sparkle never shows a scheduled update
/// itself. The update waits in `pendingVersion` until `presentPendingUpdate(then:)` shows it once input is unlocked.
@MainActor @Observable
final class Updater: NSObject, SPUUpdaterDelegate, SPUStandardUserDriverDelegate {
    private nonisolated static let relaunchedForUpdateKey = "RelaunchedForUpdate"

    /// Whether Sparkle launched this process right after installing an update, which only happens after a finished
    /// clean. Clears the record so the next launch cleans normally.
    static func consumeUpdateRelaunch() -> Bool {
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: relaunchedForUpdateKey) else { return false }
        defaults.removeObject(forKey: relaunchedForUpdateKey)
        return true
    }

    /// The version of a scheduled update the user has not looked at yet.
    private(set) var pendingVersion: String?
    private(set) var canCheckForUpdates = false

    @ObservationIgnored private var controller: SPUStandardUpdaterController!
    @ObservationIgnored private var canCheckObservation: NSKeyValueObservation?
    @ObservationIgnored private var onSessionEnd: (@MainActor @Sendable () -> Void)?

    override init() {
        super.init()
        controller = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: self, userDriverDelegate: self)
        canCheckObservation = controller.updater.observe(\.canCheckForUpdates, options: [.initial, .new]) { [weak self] updater, _ in
            MainActor.assumeIsolated { self?.canCheckForUpdates = updater.canCheckForUpdates }
        }
    }

    func checkForUpdates() {
        NSApplication.shared.activate()
        controller.checkForUpdates(nil)
    }

    /// A scheduled update is waiting and Sparkle can show it now.
    var hasPendingUpdate: Bool { pendingVersion != nil && canCheckForUpdates }

    /// Shows the pending update in Sparkle's alert and calls `onSessionEnd` once the user dismisses or skips it.
    /// Installing it ends with Sparkle quitting and relaunching the app instead.
    func presentPendingUpdate(then onSessionEnd: @escaping @MainActor @Sendable () -> Void) {
        self.onSessionEnd = onSessionEnd
        checkForUpdates()
    }

    nonisolated func updaterWillRelaunchApplication(_ updater: SPUUpdater) {
        UserDefaults.standard.set(true, forKey: Self.relaunchedForUpdateKey)
    }

    nonisolated var supportsGentleScheduledUpdateReminders: Bool { true }

    nonisolated func standardUserDriverShouldHandleShowingScheduledUpdate(_ update: SUAppcastItem, andInImmediateFocus immediateFocus: Bool) -> Bool {
        false
    }

    nonisolated func standardUserDriverWillHandleShowingUpdate(_ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem, state: SPUUserUpdateState) {
        guard !handleShowingUpdate else { return }
        let version = update.displayVersionString
        MainActor.assumeIsolated { pendingVersion = version }
    }

    nonisolated func standardUserDriverDidReceiveUserAttention(forUpdate update: SUAppcastItem) {
        MainActor.assumeIsolated { pendingVersion = nil }
    }

    nonisolated func standardUserDriverWillFinishUpdateSession() {
        MainActor.assumeIsolated {
            pendingVersion = nil
            guard let onSessionEnd else { return }
            self.onSessionEnd = nil
            // Let Sparkle finish closing its session before the caller acts on it.
            DispatchQueue.main.async(execute: onSessionEnd)
        }
    }
}
