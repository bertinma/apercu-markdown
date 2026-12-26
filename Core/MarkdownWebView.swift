import WebKit

/// La page qui affiche un document.
@MainActor
final class MarkdownWebView: NSObject, WKNavigationDelegate {
    let webView: WKWebView
    private let resourcesRoot: URL
    private var loading: CheckedContinuation<Void, Error>?
    /// Seul le chargement de la page est autorisé : un document ne peut pas naviguer ailleurs.
    private var mayNavigate = false

    init(resourcesRoot: URL) {
        self.resourcesRoot = resourcesRoot
        let configuration = WKWebViewConfiguration()
        let handler = PreviewSchemeHandler(resourcesRoot: resourcesRoot)
        configuration.setURLSchemeHandler(handler, forURLScheme: PreviewSchemeHandler.appScheme)
        configuration.setURLSchemeHandler(handler, forURLScheme: PreviewSchemeHandler.documentScheme)
        webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 900, height: 1000), configuration: configuration)
        super.init()
        webView.navigationDelegate = self
    }

    func show(fileAt url: URL) async throws {
        let (text, truncated) = try MarkdownText.read(url)
        let page = try String(contentsOf: resourcesRoot.appendingPathComponent("page.html"), encoding: .utf8)

        // Les chemins d'images relatifs se résolvent depuis le dossier du document.
        var base = URLComponents()
        base.scheme = PreviewSchemeHandler.documentScheme
        base.host = ""
        base.path = url.deletingLastPathComponent().path + "/"

        try await withCheckedThrowingContinuation { continuation in
            loading = continuation
            mayNavigate = true
            webView.loadHTMLString(page, baseURL: base.url)
        }
        let script = truncated ? "window.showRaw(source, true)" : "window.renderDocument(source)"
        _ = try await webView.callAsyncJavaScript(script, arguments: ["source": text], contentWorld: .page)
    }

    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        defer { mayNavigate = false }
        return mayNavigate ? .allow : .cancel
    }

    private func finishLoading(_ error: Error? = nil) {
        if let error { loading?.resume(throwing: error) } else { loading?.resume() }
        loading = nil
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        finishLoading()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        finishLoading(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        finishLoading(error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        finishLoading(CocoaError(.featureUnsupported))
    }
}
