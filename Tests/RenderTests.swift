import AppKit
import Foundation
import Testing
@testable import Core

@MainActor
@Suite(.serialized)
struct RenderTests {
    @Test func gfm() async throws {
        let v = try await render("# T\n\n- [x] a\n- [ ] b\n\n| a | b |\n|---|---|\n| 1 | 2 |\n\n> c\n\n~~d~~ [e](https://exemple.invalid)")
        for (selector, n) in [("h1", 1), ("input[type=checkbox]", 2), ("table", 1),
                              ("blockquote", 1), ("del", 1), ("a[href]", 1)] {
            try await assertCount(selector, n, in: v)
        }
    }

    @Test func codeIsHighlighted() async throws {
        let v = try await render("```swift\nlet a = 1\n```")
        try await assertCount("pre code .hljs-keyword", 1, in: v)
    }

    @Test(arguments: ["---\ntitle: x\n---\n# T", "---\r\ntitle: x\r\n---\r\n# T"])
    func frontMatterIsShownAsCode(source: String) async throws {
        let v = try await render(source)
        try await assertCount("pre.front-matter", 1, in: v)
        try await assertCount("h1", 1, in: v)
        try await assertCount("hr", 0, in: v)
    }

    @Test func math() async throws {
        let v = try await render("A : $\\pi r^2$\n\n$$\\int_0^1 x\\,dx$$")
        try await assertCount(".katex", 2, in: v)
        try await assertCount(".katex-display", 1, in: v)
    }

    @Test func mathFontsLoad() async throws {
        let v = try await render("$\\int_0^1 x\\,dx$")
        let loaded = try await js("""
            await document.fonts.load('16px KaTeX_Main');
            return [...document.fonts].some(f => f.family.includes('KaTeX_Main') && f.status === 'loaded');
            """, in: v) as? Bool
        #expect(loaded == true)
    }

    @Test func amountsAreNotMath() async throws {
        let v = try await render("Prix : 5 $ puis 10 $. Ou $5 et $10.")
        try await assertCount(".katex", 0, in: v)
    }

    @Test func dollarsInCodeStayCode() async throws {
        let v = try await render("`$x$`\n\n```\n$$y$$\n```")
        try await assertCount(".katex", 0, in: v)
        try await assertCount("code", 2, in: v)
    }

    @Test func invalidMathStaysVisible() async throws {
        let v = try await render("$\\frac{$")
        try await assertCount("code.math-error", 1, in: v)
    }

    @Test func mermaid() async throws {
        let v = try await render("```mermaid\ngraph TD; A-->B\n```")
        try await assertCount(".mermaid svg", 1, in: v)
        try await assertCount("pre", 0, in: v)
    }

    @Test func invalidMermaidStaysCode() async throws {
        let v = try await render("```mermaid\npas un diagramme\n```")
        try await assertCount("pre code.language-mermaid", 1, in: v)
        try await assertCount("svg", 0, in: v)
    }

    @Test func displayMathIsNotClipped() async throws {
        let v = try await render("$$\\int_0^1 x^2 \\, dx = \\frac{1}{3}$$")
        let clipped = try await js("""
            await document.fonts.ready;
            const e = document.querySelector('.katex-display');
            return e.scrollHeight - e.clientHeight;
            """, in: v) as? Int
        #expect(clipped == 0)
    }

    @Test func emptyFile() async throws {
        let v = try await render("")
        try await assertCount("#content", 1, in: v)
        try await assertCount("#content > *", 0, in: v)
    }

    @Test(arguments: [NSAppearance.Name.aqua, .darkAqua])
    func codeBlocksUseTheThemeBackground(appearance: NSAppearance.Name) async throws {
        let v = try await render("```swift\nlet a = 1\n```")
        v.webView.appearance = NSAppearance(named: appearance)
        try await Task.sleep(for: .milliseconds(300))
        let found = try await js("""
            const theme = document.body.appendChild(document.createElement('div'));
            theme.className = 'hljs';
            const pre = document.querySelector('pre'), code = pre.firstElementChild;
            return [getComputedStyle(theme).backgroundColor, getComputedStyle(code).backgroundColor,
                    String(pre.clientWidth - code.offsetWidth)];
            """, in: v) as? [String]
        #expect(found?[1] == found?[0])
        #expect(found?[2] == "0", "le fond du thème remplit le bloc, sans second cadre")
    }
}
