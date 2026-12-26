import Foundation
import Testing
@testable import Core

/// Documents ordinaires qui s'affichaient mal.
@MainActor
@Suite(.serialized)
struct RobustnessTests {
    @Test(arguments: ["Le forfait coûte 5$/mois ou 10$ par an.",
                      "Il coûte 20$, puis 30$.",
                      "De 5$-10$ environ.",
                      "Ajoute $HOME/bin:$PATH à ton shell."])
    func dollarsInProseStayText(source: String) async throws {
        let v = try await render(source)
        try await assertCount(".katex", 0, in: v)
        let text = try await js("return document.querySelector('#content p').textContent", in: v) as? String
        #expect(text == source)
    }

    @Test func mathNextToPunctuationStillWorks() async throws {
        let v = try await render("Soit ($x$), l'axe $y$-z et $t$.")
        try await assertCount(".katex", 3, in: v)
    }

    @Test func displayMathRightAfterTextStillWorks() async throws {
        let v = try await render("Texte\n$$x^2$$")
        try await assertCount(".katex-display", 1, in: v)
        try await assertCount("#content > p", 1, in: v)
    }

    @Test(arguments: ["---\n\n# Titre\n\nTexte **gras**\n\n---\n\nSuite",
                      "---\n---\n# Titre\n\nTexte **gras**\n\n---"])
    func leadingRuleIsNotFrontMatter(source: String) async throws {
        let v = try await render(source)
        try await assertCount("pre.front-matter", 0, in: v)
        try await assertCount("h1", 1, in: v)
        try await assertCount("strong", 1, in: v)
    }

    @Test func frontMatterMayStartWithACommentAndHoldLists() async throws {
        let v = try await render("---\n# commentaire\ntitle: x\ntags:\n  - a\n---\n# T")
        try await assertCount("pre.front-matter", 1, in: v)
        try await assertCount("h1", 1, in: v)
    }

    @Test func manyUnclosedFormulasRenderQuickly() async throws {
        let start = ContinuousClock.now
        _ = try await render(String(repeating: "$$x\n", count: 4_000))
        #expect(ContinuousClock.now - start < .seconds(3))
    }

    @Test func longProseRendersQuickly() async throws {
        let paragraph = String(repeating: "mot ", count: 25) + "\n\n"
        let start = ContinuousClock.now
        _ = try await render(String(repeating: paragraph, count: 18_000))
        #expect(ContinuousClock.now - start < .seconds(3))
    }

    @Test func hugeCodeBlockIsNotHighlighted() async throws {
        let v = try await render("```swift\n" + String(repeating: "let a = 1\n", count: 20_000) + "```")
        try await assertCount("pre code", 1, in: v)
        try await assertCount(".hljs-keyword", 0, in: v)
    }

    @Test(arguments: ["height", "width"])
    func imageKeepsItsRequestedSize(side: String) async throws {
        let v = try await render("<img src=\"carre.png\" \(side)=\"40\">", files: ["carre.png": png])
        _ = try await imageWidths(in: v)
        let size = try await js("const i = document.images[0]; return [i.offsetWidth, i.offsetHeight]", in: v) as? [Int]
        #expect(size == [40, 40])
    }

    @Test func documentStylesCannotHideThePage() async throws {
        let v = try await render("<style>body{display:none}</style>\n\n# Titre")
        let display = try await js("return getComputedStyle(document.body).display", in: v) as? String
        #expect(display != "none")
    }
}
