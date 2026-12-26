import Foundation
import UniformTypeIdentifiers
import WebKit

/// Sert à la page les fichiers de l'application (`md-app:`) et les images du disque (`md-doc:`).
final class PreviewSchemeHandler: NSObject, WKURLSchemeHandler {
    static let appScheme = "md-app"
    static let documentScheme = "md-doc"

    private let resourcesRoot: URL
    private var active: [ObjectIdentifier: WKURLSchemeTask] = [:]

    init(resourcesRoot: URL) {
        self.resourcesRoot = resourcesRoot
    }

    static func resource(for url: URL, resourcesRoot: URL) -> (data: Data, mimeType: String)? {
        switch url.scheme {
        case appScheme:
            let root = resourcesRoot.standardizedFileURL.path
            let file = resourcesRoot.appendingPathComponent(url.path).standardizedFileURL
            guard file.path.hasPrefix(root + "/") else { return nil }
            return read(file)
        case documentScheme:
            // Uniquement des images, type vérifié après résolution des liens symboliques.
            let file = URL(fileURLWithPath: url.path).resolvingSymlinksInPath()
            guard UTType(filenameExtension: file.pathExtension)?.conforms(to: .image) == true else { return nil }
            return read(file)
        default:
            return nil
        }
    }

    private static func read(_ file: URL) -> (data: Data, mimeType: String)? {
        guard let data = try? Data(contentsOf: file) else { return nil }
        let types = ["js": "text/javascript", "css": "text/css", "woff2": "font/woff2"]
        let mime = types[file.pathExtension.lowercased()]
            ?? UTType(filenameExtension: file.pathExtension)?.preferredMIMEType
            ?? "application/octet-stream"
        return (data, mime)
    }

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        let id = ObjectIdentifier(task)
        active[id] = task
        guard let url = task.request.url else { return }
        let root = resourcesRoot
        // Hors du fil principal : macOS peut suspendre la lecture le temps d'une demande d'autorisation.
        DispatchQueue.global(qos: .userInitiated).async {
            let found = Self.resource(for: url, resourcesRoot: root)
            DispatchQueue.main.async { self.finish(id, url: url, with: found) }
        }
    }

    private func finish(_ id: ObjectIdentifier, url: URL, with found: (data: Data, mimeType: String)?) {
        guard let task = active.removeValue(forKey: id) else { return }
        guard let found else {
            task.didFailWithError(URLError(.fileDoesNotExist))
            return
        }
        let headers = ["Content-Type": found.mimeType, "Content-Length": String(found.data.count)]
        task.didReceive(HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: headers)!)
        task.didReceive(found.data)
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {
        active.removeValue(forKey: ObjectIdentifier(task))
    }
}
