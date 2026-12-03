import Cocoa
import UniformTypeIdentifiers
import WebKit

/// The Mac app: one window showing the visualizer (index.html),
/// fed with the sound the Mac is playing.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, WKScriptMessageHandler, WKUIDelegate {
    private var window: NSWindow!
    private var webView: WKWebView!
    private let tap = SystemAudioTap()
    private var timer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMenu()

        // The page talks to the app through window.webkit.messageHandlers.mewsic
        let config = WKWebViewConfiguration()
        config.userContentController.add(self, name: "mewsic")
        config.mediaTypesRequiringUserActionForPlayback = []
        webView = WKWebView(frame: .zero, configuration: config)
        webView.uiDelegate = self
        webView.setValue(false, forKey: "drawsBackground")   // no white flash while loading

        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1100, height: 720),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: false)
        window.title = "Mewsic"
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.backgroundColor = NSColor(red: 5 / 255, green: 6 / 255, blue: 10 / 255, alpha: 1)
        window.minSize = NSSize(width: 560, height: 420)
        window.collectionBehavior = [.fullScreenPrimary]
        window.contentView = webView
        window.center()
        window.setFrameAutosaveName("MewsicWindow")   // remembers size and position
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        if let page = Bundle.main.url(forResource: "index", withExtension: "html") {
            webView.loadFileURL(page, allowingReadAccessTo: page.deletingLastPathComponent())
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func applicationWillTerminate(_ notification: Notification) { stopListening() }

    // MARK: - Messages from the page

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let cmd = body["cmd"] as? String else { return }
        switch cmd {
        case "start": startListening()
        case "stop": stopListening()
        case "fullscreen": window.toggleFullScreen(nil)
        case "openSettings":
            let pane = "x-apple.systempreferences:com.apple.preference.security?Privacy_AudioCapture"
            if let url = URL(string: pane) { NSWorkspace.shared.open(url) }
        default: break
        }
    }

    private func startListening() {
        do {
            try tap.start()
            run("mewsicNative.status({ok: true, rate: \(tap.sampleRate)})")
            timer?.invalidate()
            let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.sendSound() }
            }
            RunLoop.main.add(timer, forMode: .common)   // keeps running while the window is resized
            self.timer = timer
        } catch {
            run("mewsicNative.status({ok: false, error: \(jsString(error.localizedDescription))})")
        }
    }

    private func stopListening() {
        timer?.invalidate()
        timer = nil
        tap.stop()
    }

    /// Send the latest sound to the page, about 60 times a second.
    private func sendSound() {
        guard window.occlusionState.contains(.visible) else { return }   // skip work when hidden
        let samples = tap.latest(2048)
        let data = samples.withUnsafeBufferPointer { Data(buffer: $0) }
        run("mewsicNative.push('\(data.base64EncodedString())')")
    }

    private func run(_ script: String) {
        webView.evaluateJavaScript(script, completionHandler: nil)
    }

    private func jsString(_ text: String) -> String {
        guard let data = try? JSONEncoder().encode(text), let json = String(data: data, encoding: .utf8) else { return "''" }
        return json
    }

    // MARK: - "Choose music" in the page opens the Mac's file picker

    func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping ([URL]?) -> Void) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.audio]
        panel.beginSheetModal(for: window) { response in
            completionHandler(response == .OK ? panel.urls : nil)
        }
    }

    // MARK: - Menu bar

    private func buildMenu() {
        let menu = NSMenu()

        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About Mewsic", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide Mewsic", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(withTitle: "Quit Mewsic", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(submenu(appMenu))

        let viewMenu = NSMenu(title: "View")
        let full = viewMenu.addItem(withTitle: "Enter Full Screen", action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f")
        full.keyEquivalentModifierMask = [.command, .control]
        menu.addItem(submenu(viewMenu))

        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        menu.addItem(submenu(windowMenu))
        NSApp.windowsMenu = windowMenu

        NSApp.mainMenu = menu
    }

    private func submenu(_ menu: NSMenu) -> NSMenuItem {
        let item = NSMenuItem()
        item.submenu = menu
        return item
    }
}
