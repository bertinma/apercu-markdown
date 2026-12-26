'use strict';

const HTML_ESCAPES = { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' };
const escapeHTML = text => text.replace(/[&<>"]/g, c => HTML_ESCAPES[c]);

function renderMath(tex, display) {
  try {
    return katex.renderToString(tex, { displayMode: display, throwOnError: true, strict: 'ignore' });
  } catch {
    const marks = display ? '$$' : '$';
    return `<code class="math-error">${escapeHTML(marks + tex + marks)}</code>`;
  }
}

// Une formule en bloc ne contient ni $$ ni ligne vide : un $$ jamais fermé est écarté sans relire la suite.
const BLOCK_MATH = String.raw`\$\$((?:(?!\$\$|\n[ \t]*\n)[\s\S])+?)\$\$[ \t]*(?:\n|$)`;
const BLOCK_MATH_HERE = new RegExp('^' + BLOCK_MATH);
const BLOCK_MATH_LATER = new RegExp(String.raw`\n` + BLOCK_MATH);

// Les formules sont des jetons marked : le code n'est ainsi jamais interprété.
const blockMath = {
  name: 'blockMath',
  level: 'block',
  start(src) {
    // marked coupe le paragraphe à l'endroit renvoyé puis relit la suite : on ne signale que les formules
    // réellement fermées, dans le bloc en cours (src est tout le reste du fichier).
    const end = src.search(/\n[ \t]*\n/);
    const found = BLOCK_MATH_LATER.exec(end < 0 ? src : src.slice(0, end));
    return found ? found.index + 1 : -1;
  },
  tokenizer(src) {
    const found = BLOCK_MATH_HERE.exec(src);
    if (found) return { type: 'blockMath', raw: found[0], text: found[1].trim() };
  },
  renderer: token => renderMath(token.text, true) + '\n',
};

const inlineMath = {
  name: 'inlineMath',
  level: 'inline',
  start: src => src.indexOf('$'),
  tokenizer(src, tokens) {
    // Un $ collé à une lettre ou un chiffre est un montant ou une variable : « 10$ », « US$ ».
    if (/[\p{L}\p{N}]$/u.test(tokens.at(-1)?.raw.slice(-2) ?? '')) return;
    let found = /^\$\$([^$]+?)\$\$/.exec(src);
    if (found) return { type: 'inlineMath', raw: found[0], text: found[1].trim(), display: true };
    // Pas d'espace après le $ ouvrant ni avant le fermant, ni lettre ni chiffre après le fermant.
    found = /^\$(?![\s$])((?:\\.|[^\\$\n])+?)(?<!\s)\$(?![\p{L}\p{N}])/u.exec(src);
    if (found) return { type: 'inlineMath', raw: found[0], text: found[1], display: false };
  },
  renderer: token => renderMath(token.text, token.display),
};

const parser = new marked.Marked({ gfm: true });

parser.use({
  extensions: [blockMath, inlineMath],
  renderer: {
    code({ text, lang }) {
      const language = (lang || '').trim().split(/\s+/)[0];
      if (language === 'mermaid') {
        return `<pre><code class="language-mermaid">${escapeHTML(text)}</code></pre>\n`;
      }
      // Colorer un très gros bloc figerait l'aperçu plusieurs secondes.
      const known = language && text.length <= 100_000 && hljs.getLanguage(language);
      const html = known ? hljs.highlight(text, { language }).value : escapeHTML(text);
      return `<pre><code class="hljs">${html}</code></pre>\n`;
    },
  },
});

function loadScript(url) {
  return new Promise((resolve, reject) => {
    const script = document.createElement('script');
    script.src = url;
    script.onload = resolve;
    script.onerror = reject;
    document.head.append(script);
  });
}

async function renderDiagrams(root) {
  const blocks = root.querySelectorAll('pre > code.language-mermaid');
  if (!blocks.length) return;
  // Mermaid est lourd : chargé seulement quand le document en a besoin.
  await loadScript('md-app:///vendor/mermaid.min.js');
  const dark = window.matchMedia('(prefers-color-scheme: dark)').matches;
  mermaid.initialize({ startOnLoad: false, securityLevel: 'strict', theme: dark ? 'dark' : 'default' });
  let number = 0;
  for (const code of blocks) {
    const source = code.textContent;
    try {
      // Un diagramme invalide reste affiché comme code.
      if (!(await mermaid.parse(source, { suppressErrors: true }))) continue;
      const { svg } = await mermaid.render(`diagramme-${++number}`, source);
      const figure = document.createElement('div');
      figure.className = 'mermaid';
      figure.innerHTML = svg;
      code.parentElement.replaceWith(figure);
    } catch (error) {
      console.warn(error);
    }
  }
}

// Ce que la politique de contenu a refusé de charger.
window.blocked = [];
document.addEventListener('securitypolicyviolation', event => window.blocked.push(event.blockedURI));

// Analyse dans un <template> inerte : rien ne se charge ni ne s'exécute avant le nettoyage.
function sanitize(html) {
  const template = document.createElement('template');
  template.innerHTML = html;
  template.content
    // style : celui d'un document s'appliquerait à toute la page et pourrait la vider.
    .querySelectorAll('script, style, link, meta, base, iframe, frame, object, embed, form')
    .forEach(element => element.remove());
  for (const element of template.content.querySelectorAll('*')) {
    for (const { name } of [...element.attributes]) {
      if (name.startsWith('on')) element.removeAttribute(name);
    }
  }
  return template.content;
}

window.diagramsDone = Promise.resolve();

window.showRaw = function (source, truncated) {
  const content = document.getElementById('content');
  const pre = document.createElement('pre');
  pre.className = 'raw';
  pre.textContent = source;
  content.replaceChildren(pre);
  if (truncated) {
    const note = document.createElement('p');
    note.className = 'note';
    note.textContent = 'Fichier volumineux : seul le début est affiché, en texte brut.';
    content.prepend(note);
  }
  window.diagramsDone = Promise.resolve();
};

window.renderDocument = function (source) {
  try {
    let text = source.replace(/\r\n?/g, '\n');
    let header = '';
    // Un en-tête YAML commence tout de suite par « clé: » ; sinon, --- est un simple trait horizontal.
    const front = /^---[ \t]*\n((?:#.*\n)*[\p{L}\p{N}_"'].*?:(?=[ \t\n])[\s\S]*?)\n---[ \t]*(?:\n|$)/u.exec(text);
    if (front) {
      header = `<pre class="front-matter"><code>${escapeHTML(front[1])}</code></pre>`;
      text = text.slice(front[0].length);
    }
    const content = document.getElementById('content');
    content.replaceChildren(sanitize(header + parser.parse(text)));
    window.diagramsDone = renderDiagrams(content);
  } catch (error) {
    console.warn(error);
    window.showRaw(source, false);
  }
};
