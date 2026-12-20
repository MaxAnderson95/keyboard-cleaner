import AppKit
import SwiftUI

@main
@MainActor
enum KeyboardCleanerApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        app.run()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let session = CleaningSession()
    private let updater = Updater()
    private var windows: [NSWindow] = []
    private var presentingUpdate = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Sparkle relaunches the app after installing an update from the post-clean alert; locking input again then
        // would force a second clean.
        if Updater.consumeUpdateRelaunch() {
            NSApp.terminate(nil)
            return
        }
        NSApp.mainMenu = Self.makeMainMenu()
        let mainScreen = NSScreen.main
        windows = NSScreen.screens.map { screen in
            let content: AnyView = screen == mainScreen
                ? AnyView(RootView(session: session, updater: updater))
                : AnyView(Backdrop(session: session))
            return OverlayWindow(screen: screen, content: content)
        }
        session.onPhaseChange = { [weak self] phase in self?.apply(phase) }
        session.onUnlocked = { [weak self] in self?.leave() }
        session.startCleaning()
        apply(session.phase)
        NSApp.activate()
        windows.forEach { $0.makeKeyAndOrderFront(nil) }
        windows.first { $0.screen == mainScreen }?.makeKey()
    }

    // While Sparkle's windows are the only ones on screen, closing one (such as the alert, before the download progress
    // window opens) must not quit the app mid-update.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { !presentingUpdate }

    /// Quits after a finished clean, unless a scheduled update is waiting. Then the overlay steps aside for Sparkle's
    /// alert, and the app quits when the update session ends or Sparkle relaunches it to install.
    private func leave() {
        guard updater.hasPendingUpdate else {
            NSApp.terminate(nil)
            return
        }
        presentingUpdate = true
        NSApp.presentationOptions = []
        windows.forEach {
            $0.level = .normal
            $0.orderOut(nil)
        }
        updater.presentPendingUpdate { NSApp.terminate(nil) }
    }

    private func apply(_ phase: CleaningSession.Phase) {
        // System Settings has to be able to sit above us while Accessibility access is granted.
        let level: NSWindow.Level = phase == .needsPermission ? .normal : .screenSaver
        windows.forEach { $0.level = level }

        var options: NSApplication.PresentationOptions = [.hideDock, .hideMenuBar]
        if phase == .cleaning || phase == .finished {
            options.formUnion([.disableProcessSwitching, .disableForceQuit, .disableSessionTermination,
                               .disableHideApplication, .disableAppleMenu])
        }
        NSApp.presentationOptions = options

        if phase == .ready {
            NSApp.activate()
            windows.forEach { $0.orderFrontRegardless() }
        }
    }

    private static func makeMainMenu() -> NSMenu {
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Quit Keyboard Cleaner", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let appItem = NSMenuItem()
        appItem.submenu = appMenu
        let menu = NSMenu()
        menu.addItem(appItem)
        return menu
    }
}

/// A borderless, see-through window covering one whole screen.
final class OverlayWindow: NSWindow {
    init(screen: NSScreen, content: AnyView) {
        super.init(contentRect: screen.frame, styleMask: [.borderless, .fullSizeContentView], backing: .buffered, defer: false)
        setFrame(screen.frame, display: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isMovable = false
        animationBehavior = .none
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        contentView = NSHostingView(rootView: content.ignoresSafeArea())
    }

    // AppKit otherwise pulls the window below the menu bar.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}
