import SwiftUI
import WebKit

extension Candy {
    var settingsWall: CGFloat { min(edge, 28) }
}

// The kit paints its own glass, board, refraction and light in the local WebKit process.
// Only Settings is interactive. Game names, folders and launch arguments stay in Swift.
struct GlassWeb: NSViewRepresentable {
    enum Kind: String { case main, settings, panel }
    let kind: Kind
    let c: Candy
    var header: CGFloat = 0
    var lamp: CGFloat = 0
    var tab: Int = 0
    var english = true
    var sound = true
    var model: Model? = nil
    var close: (() -> Void)? = nil
    @Environment(\.controlActiveState) private var activity
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.colorSchemeContrast) private var contrast

    final class Surface: WKWebView {
        var interactive = false
        var headerOnly = false
        override func hitTest(_ point: NSPoint) -> NSView? {
            guard interactive else { return nil }
            if headerOnly {
                let local = convert(point, from: superview)
                if (isFlipped ? local.y : bounds.height - local.y) > 142 { return nil }
            }
            return super.hitTest(point)
        }
        override var acceptsFirstResponder: Bool { interactive }
        override func menu(for event: NSEvent) -> NSMenu? { nil }
    }
    @MainActor final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        weak var m: Model?
        var close: (() -> Void)?
        var ready = false
        var state: [String: Any] = [:]
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            ready = true
            render(webView)
        }
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            ready = false
            webView.reload()
        }
        func webView(
            _ view: WKWebView, decidePolicyFor action: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            decisionHandler(
                action.request.url == GlassWeb.url && action.targetFrame?.isMainFrame == true ? .allow : .cancel
            )
        }
        func render(_ view: WKWebView) {
            guard ready else { return }
            view.callAsyncJavaScript(
                "window.renderOrbit(state)", arguments: ["state": state], in: nil, in: .page
            ) { result in
                if case .failure(let error) = result { NSLog("Orbit glass: %@", error.localizedDescription) }
            }
        }
        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let m, message.frameInfo.isMainFrame, message.frameInfo.request.url == GlassWeb.url else {
                return
            }
            if let id = message.body as? Int, let tab = SettingsTab(rawValue: id) {
                guard tab != m.preferencesTab else { return }
                UISounds.play(.move)
                m.preferencesTab = tab
                if tab == .platforms && m.expandedPlatform == nil {
                    m.expandedPlatform = m.filter ?? m.currentPlatform
                }
            } else if let command = message.body as? String {
                switch command {
                case "close":
                    UISounds.play(.back)
                    close?()
                case "pt", "en":
                    UISounds.play(.move)
                    m.language(command)
                case "soundOff", "soundOn":
                    let enabled = command == "soundOn"
                    m.prefs.interfaceSounds = enabled
                    UISounds.enabled = enabled
                    UISounds.play(.confirm)
                    m.save()
                default: break
                }
            }
        }
    }
    static let url = Bundle.main.url(forResource: "orbit", withExtension: "html", subdirectory: "Candyglass")!
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeNSView(context: Context) -> Surface {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        if kind == .settings { config.userContentController.add(context.coordinator, name: "orbit") }
        let view = Surface(frame: .zero, configuration: config)
        view.interactive = kind == .settings
        view.underPageBackgroundColor = .clear
        view.navigationDelegate = context.coordinator
        view.loadFileURL(Self.url, allowingReadAccessTo: Bundle.main.resourceURL!)
        return view
    }
    func updateNSView(_ view: Surface, context: Context) {
        let owner = context.coordinator
        view.headerOnly = tab != 0
        owner.m = model
        owner.close = close
        let wall: CGFloat = switch kind {
        case .main: c.edge
        case .settings: c.settingsWall
        case .panel: c.dialogWall
        }
        let args: [String: Any] = [
            "kind": kind.rawValue, "theme": c.id.lowercased().replacingOccurrences(of: " ", with: "-"),
            "active": activity != .inactive, "opaque": opaque, "more": contrast == .increased || c.highContrast,
            "edge": wall, "header": header,
            "tab": tab, "english": english, "lamp": lamp,
            "sound": sound,
        ]
        guard !(owner.state as NSDictionary).isEqual(to: args) else { return }
        owner.state = args
        owner.render(view)
    }
    static func dismantleNSView(_ view: Surface, coordinator: Coordinator) {
        view.configuration.userContentController.removeScriptMessageHandler(forName: "orbit")
        view.navigationDelegate = nil
        view.stopLoading()
    }
}

extension GlassWeb {
    @MainActor static func ownsNavigation(_ event: NSEvent) -> Bool {
        guard [115, 119, 123, 124, 125, 126, 36, 49].contains(event.keyCode) else { return false }
        var view = event.window?.firstResponder as? NSView
        while let current = view {
            if current is Surface { return true }
            view = current.superview
        }
        return false
    }
}
