# Aperçu Markdown

Press Space on a `.md` file in Finder to see it formatted: headings, lists, checkboxes, tables, highlighted code, Mermaid diagrams, math formulas and local images, in light or dark mode.

It is a Quick Look extension that you build and sign on your own Mac. No Xcode, no developer account.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="screenshots/preview-dark.png">
  <img src="screenshots/preview-light.png" alt="A Markdown file rendered in Quick Look: heading, checklist, table, highlighted Swift code, a formula and a diagram" width="868">
</picture>

## Requirements

- macOS 14 or later, on Apple Silicon or Intel.
- Apple's Command Line Tools: `xcode-select --install`.
- An account that can write to `/Applications`.
- An Internet connection for the first build, which downloads the JavaScript libraries.

So far it has only been run on macOS 27.3 on Apple Silicon. It builds for macOS 14 and for Intel, but has not been tried there: reports are welcome.

## Install or update

```bash
git clone https://github.com/bertinma/apercu-markdown.git
cd apercu-markdown
scripts/install.sh
```

Then select a `.md` or `.markdown` file in Finder and press Space. 

To update, run `git pull` and `scripts/install.sh` again.

The app is installed in Applications as “Apercu Markdown” (no cedilla: with it, the extension crashes). It does not need to stay open. Its own messages are in French.

If nothing changes, check System Settings > General > Login Items & Extensions > Quick Look. If another Markdown Quick Look extension is installed, turn it off there.

## Permission prompt for images

The first time a document in **Documents, Desktop or Downloads** references a local image, macOS asks whether “Aperçu Markdown” may access that folder. The choice is yours: if you decline, those images do not appear and everything else still does. The prompt comes back after a reinstall, because the local signature changes.

## What the extension is allowed to do

- **Read any file you can read.** Needed for images. The code only serves image files to the page.
- **Connect to the network.** Required by Apple's web view. The page forbids any external loading and any navigation.

Scripts found in a document are never run.

## Limitations

- Links are shown but cannot be clicked.
- Images hosted on the Internet are not loaded.
- Above 2 MB, only the beginning of the file is shown, as plain text.
- Code blocks over 100,000 characters are not highlighted.
- A `$` stuck to a letter or digit is treated as text, so a formula written right against a word is not typeset.

## Uninstall

Move “Apercu Markdown” to the Trash.

## Development

```bash
scripts/test.sh
```

The tests use the Command Line Tools and have not been tried with a full Xcode install.

| Folder | Content |
|---|---|
| `Core/` | File reading, serving of resources and images, web view |
| `Resources/` | Page, rendering (`render.js`), style. `vendor/` is downloaded by `scripts/vendor.sh` |
| `QuickLook/` | Quick Look extension |
| `App/` | App that carries the extension, and its icon (drawn by `scripts/icon.swift`) |
| `Tests/` | Tests and sample document |

## Third-party libraries

Downloaded from jsDelivr at pinned versions when you build. They are not part of this repository.

| Library | Version | License |
|---|---|---|
| [marked](https://github.com/markedjs/marked) | 18.4.4 | MIT |
| [highlight.js](https://github.com/highlightjs/highlight.js), with its Atom One themes | 11.13.0 | BSD-3-Clause |
| [KaTeX](https://github.com/KaTeX/KaTeX) | 0.19.2 | MIT |
| [Mermaid](https://github.com/mermaid-js/mermaid) | 13.0.0 | MIT |

## License

MIT, see [LICENSE](LICENSE).
