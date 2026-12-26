import Cocoa
import Quartz

/// Point d'entrée de Coup d'œil.
@objc(PreviewViewController)
final class PreviewViewController: NSViewController, QLPreviewingController {
    private var markdownView: MarkdownWebView?

    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 900, height: 1000))
        preferredContentSize = view.frame.size
    }

    func preparePreviewOfFile(at url: URL) async throws {
        let resources = Bundle(for: Self.self).resourceURL!.appendingPathComponent("Resources")
        let markdownView = MarkdownWebView(resourcesRoot: resources)
        self.markdownView = markdownView
        fill(with: markdownView.webView)
        do {
            try await markdownView.show(fileAt: url)
        } catch {
            // Au pire, le texte brut : jamais un aperçu vide.
            try showPlainText(of: url)
        }
    }

    private func fill(with content: NSView) {
        view.subviews.forEach { $0.removeFromSuperview() }
        content.frame = view.bounds
        content.autoresizingMask = [.width, .height]
        view.addSubview(content)
    }

    private func showPlainText(of url: URL) throws {
        let scroll = NSTextView.scrollableTextView()
        let textView = scroll.documentView as! NSTextView
        textView.isEditable = false
        textView.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
        textView.string = try MarkdownText.read(url).text
        fill(with: scroll)
    }
}
