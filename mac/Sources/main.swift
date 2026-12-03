import Cocoa

// Starting point of the Mac app. Everything that touches the window
// runs on the main thread, so say so up front.
MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()   // stays alive because app.run() never returns
    app.delegate = delegate
    app.setActivationPolicy(.regular)
    app.run()
}
