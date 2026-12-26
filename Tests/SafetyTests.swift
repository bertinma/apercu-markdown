import Foundation
import Testing
@testable import Core

@MainActor
@Suite(.serialized)
struct ImageTests {
    @Test func relativeImages() async throws {
        let v = try await render("![a](carre.png)\n![b](<mon image é.png>)\n![c](mon%20image%20%C3%A9.png)",
                                 files: ["carre.png": png, "mon image é.png": png])
        #expect(try await imageWidths(in: v) == [1, 1, 1])
    }

    @Test func absoluteImagePath() async throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("abs-\(UUID().uuidString).png")
        try png.write(to: file)
        let v = try await render("![a](\(file.path))")
        #expect(try await imageWidths(in: v) == [1])
    }

    @Test func missingImageDoesNotBlockTheText() async throws {
        let v = try await render("# T\n\n![a](absente.png)")
        #expect(try await imageWidths(in: v) == [0])
        try await assertCount("h1", 1, in: v)
    }

    @Test func onlyImagesAreServed() {
        #expect(PreviewSchemeHandler.resource(for: URL(string: "md-doc:///etc/hosts")!,
                                              resourcesRoot: resources) == nil)
    }

    @Test func linkDisguisedAsImageIsRefused() throws {
        let link = FileManager.default.temporaryDirectory.appendingPathComponent("lien-\(UUID().uuidString).png")
        try FileManager.default.createSymbolicLink(atPath: link.path, withDestinationPath: "/etc/hosts")
        #expect(PreviewSchemeHandler.resource(for: URL(string: "md-doc://\(link.path)")!,
                                              resourcesRoot: resources) == nil)
    }

    @Test func appSchemeCannotEscapeResources() {
        #expect(PreviewSchemeHandler.resource(for: URL(string: "md-app:///%2E%2E/%2E%2E/%2E%2E/%2E%2E/%2E%2E/%2E%2E/%2E%2E/%2E%2E/etc/hosts")!,
                                              resourcesRoot: resources) == nil)
    }
}

@MainActor
@Suite(.serialized)
struct SafetyTests {
    @Test func hostileDocumentRunsNothing() async throws {
        let v = try await render("""
        <script>window.pwned = 1</script>
        <img src="x" onerror="window.pwned = 2">
        <img src="https://exemple.invalid/a.png">
        <iframe src="https://exemple.invalid/"></iframe>
        <meta http-equiv="refresh" content="0;url=https://exemple.invalid/">
        <link rel="dns-prefetch" href="//exemple.invalid">
        <base href="https://exemple.invalid/">
        <form action="https://exemple.invalid/"><input name="q"></form>
        """)
        try await Task.sleep(for: .seconds(1))
        #expect(try await js("return window.pwned === undefined", in: v) as? Bool == true)
        let blocked = try await js("return window.blocked", in: v) as? [String]
        #expect(blocked?.contains("https://exemple.invalid/a.png") == true)
        try await assertCount("#content script, #content iframe, #content meta, #content link, #content base, #content form", 0, in: v)
        try await assertCount("#content [onerror]", 0, in: v)
        #expect(v.webView.url?.scheme == "md-doc")
    }

    @Test func pageCannotNavigateAway() async throws {
        let v = try await render("# T")
        _ = try await js("location.href = 'about:blank'", in: v)   // réussirait si rien ne la bloquait
        try await Task.sleep(for: .seconds(1))
        #expect(v.webView.url?.scheme == "md-doc")
        try await assertCount("h1", 1, in: v)
    }

    @Test func decoding() {
        #expect(MarkdownText.decode(Data([0xE9])) == "é")                           // Latin-1
        #expect(MarkdownText.decode(Data([0xFF, 0xFE, 0xE9, 0x00])) == "é")         // UTF-16
        #expect(MarkdownText.decode(Data([0xEF, 0xBB, 0xBF, 0x23])) == "#")         // UTF-8 avec BOM
        #expect(MarkdownText.decode(Data("é".utf8)) == "é")
    }

    @Test func largeFileIsShownRawAndTruncated() async throws {
        // « # TT\n » fait 5 octets : la limite tombe au milieu d'un « é ».
        let v = try await render("# TT\n" + String(repeating: "é", count: MarkdownText.rawTextLimit))
        try await assertCount("pre.raw", 1, in: v)
        try await assertCount("p.note", 1, in: v)
        try await assertCount("h1", 0, in: v)
        let end = try await js("return document.querySelector('pre.raw').textContent.slice(-3)", in: v) as? String
        #expect(end == "ééé")
    }
}
