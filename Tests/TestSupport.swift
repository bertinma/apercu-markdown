import Foundation
import Testing
import WebKit
@testable import Core

let resources = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("Resources")

/// PNG 1×1.
let png = Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhWmjXwAAAABJRU5ErkJggg==")!

/// Écrit le document (et ses fichiers voisins) dans un dossier temporaire, puis l'affiche.
@MainActor
func render(_ markdown: String, files: [String: Data] = [:]) async throws -> MarkdownWebView {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("apercu-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    for (name, data) in files { try data.write(to: folder.appendingPathComponent(name)) }
    let document = folder.appendingPathComponent("doc.md")
    try Data(markdown.utf8).write(to: document)
    let view = MarkdownWebView(resourcesRoot: resources)
    try await view.show(fileAt: document)
    _ = try await view.webView.callAsyncJavaScript("await window.diagramsDone", contentWorld: .page)
    return view
}

@MainActor
func js(_ body: String, _ arguments: [String: Any] = [:], in view: MarkdownWebView) async throws -> Any? {
    try await view.webView.callAsyncJavaScript(body, arguments: arguments, contentWorld: .page)
}

@MainActor
func assertCount(_ selector: String, _ expected: Int, in view: MarkdownWebView,
                 sourceLocation: SourceLocation = #_sourceLocation) async throws {
    let found = try await js("return document.querySelectorAll(selector).length", ["selector": selector], in: view) as? Int
    #expect(found == expected, "sélecteur \(selector)", sourceLocation: sourceLocation)
}

/// Largeurs réelles des images, une fois chargées (0 = image absente).
@MainActor
func imageWidths(in view: MarkdownWebView) async throws -> [Int] {
    try await js("""
        const images = [...document.images];
        await Promise.all(images.map(i => i.decode().catch(() => {})));
        return images.map(i => i.naturalWidth);
        """, in: view) as? [Int] ?? []
}
