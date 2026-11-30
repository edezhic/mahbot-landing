import styles from "./styles.css" with { type: "text" };
import {
  LANGS,
  RELEASES,
  REPOSITORY,
  UNIX_INSTALL,
  WINDOWS_INSTALL,
  content,
  type Block,
  type Lang,
} from "./content";

/** The stylesheet as it is delivered: its comments document the source and need not reach every visitor. */
export const STYLES = styles.replace(/\/\*[\s\S]*?\*\//g, "");

/** Which install command a page carries: the visitor's desktop system, or both when unsure. */
export const INSTALLS = ["unix", "windows", "both"] as const;
export type Install = (typeof INSTALLS)[number];

const card = ({ title, body }: Block) =>
  `<article class="card"><h3>${title}</h3><p>${body}</p></article>`;

const command = (label: string, line: string, primary: boolean) =>
  `<div class="command${primary ? " primary" : ""}"><p class="command-label">${label}</p><div class="command-scroll"><pre tabindex="0"><code>${line}</code></pre></div></div>`;

/** A language code and a language's own name are identifiers, not words: the attribute is the standard opt-out, the class is the one Chrome's built-in translator reads. */
const NO_TRANSLATE = 'translate="no" class="notranslate"';

/** A pick, not a visit: the marker is what tells the server to record the choice; plain files ignore it. */
const switchLink = (lang: Lang, current: Lang) => {
  const { languageName } = content[lang];
  const currentAttr = lang === current ? ' aria-current="page"' : "";
  return `<a href="/${lang}/?lang=${lang}" hreflang="${lang}" lang="${lang}" ${NO_TRANSLATE}${currentAttr}>${languageName}</a>`;
};

/** Drawn in the page: the mark costs no image file and no request. */
const GLOBE = `<svg class="globe" viewBox="0 0 16 16" aria-hidden="true"><circle cx="8" cy="8" r="6.25"/><ellipse cx="8" cy="8" rx="2.9" ry="6.25"/><path d="M1.75 8h12.5"/></svg>`;

/** The GitHub mark, drawn the same way; the link's label is the name a screen reader announces. */
const GITHUB = `<svg class="github-mark" viewBox="0 0 16 16" aria-hidden="true"><path d="M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38 0-.19-.01-.82-.01-1.49-2.01.37-2.53-.49-2.69-.94-.09-.23-.48-.94-.82-1.13-.28-.15-.68-.52-.01-.53.63-.01 1.08.58 1.23.82.72 1.21 1.87.87 2.33.66.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82.64-.18 1.32-.27 2-.27.68 0 1.36.09 2 .27 1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48 0 1.07-.01 1.93-.01 2.2 0 .21.15.46.55.38A8.01 8.01 0 0 0 16 8c0-4.42-3.58-8-8-8z"/></svg>`;

/**
 * One complete page, the only source of both the served and the built HTML. The stylesheet travels
 * inside the document, so the page itself is one request; the icons are separate files the browser
 * fetches for its own chrome. The canonical names the language address, which is what the entry
 * address serves without redirecting to it. The language picker is drawn in the hero's top-right
 * corner but comes last in the markup, so the skip link still lands on the call to action.
 */
export function renderPage(lang: Lang, install: Install): string {
  const c = content[lang];
  const alternates = LANGS.filter((other) => other !== lang)
    .map((other) => `<meta property="og:locale:alternate" content="${content[other].locale}">`)
    .join("\n");

  const unix = { label: c.unixLabel, line: UNIX_INSTALL };
  const windows = { label: c.winLabel, line: WINDOWS_INSTALL };
  const shown = install === "both" ? [unix, windows] : [install === "windows" ? windows : unix];
  // The first command is the primary one, so a lone command never takes the secondary style.
  const commands = shown.map(({ label, line }, index) => command(label, line, index === 0)).join("\n      ");

  return `<!doctype html>
<html lang="${lang}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${c.title}</title>
<meta name="description" content="${c.description}">
<meta name="theme-color" content="#05060a">
<meta property="og:type" content="website">
<meta property="og:site_name" content="MahBot">
<meta property="og:title" content="${c.title}">
<meta property="og:description" content="${c.description}">
<meta property="og:locale" content="${c.locale}">
${alternates}
<meta name="twitter:card" content="summary">
<link rel="canonical" href="/${lang}/">
<link rel="icon" href="/favicon-32.png" type="image/png" sizes="32x32">
<link rel="apple-touch-icon" href="/apple-touch-icon.png">
<style>${STYLES}</style>
</head>
<body>
<a class="skip-link" href="#main">${c.skip}</a>
<main id="main">
  <section class="hero">
    <p class="eyebrow">${c.eyebrow}</p>
    <h1>MahBot</h1>
    <p class="tagline">${c.tagline}</p>
    <p class="lede">${c.lede}</p>
    <a class="button" href="#get">${c.cta}</a>
    <details class="language-picker">
      <summary><span ${NO_TRANSLATE}>${lang.toUpperCase()}</span><span class="visually-hidden">${c.languagesLabel}</span>${GLOBE}</summary>
      <nav class="language-menu" aria-label="${c.languagesLabel}">
        ${LANGS.map((other) => switchLink(other, lang)).join("\n        ")}
      </nav>
    </details>
  </section>
  <section class="section" id="does">
    <h2>${c.doesTitle}</h2>
    <div class="cards">
      ${c.does.map(card).join("\n      ")}
    </div>
  </section>
  <section class="section" id="get">
    <h2>${c.getTitle}</h2>
    <div class="prose">
      <p>${c.getLede}</p>
    </div>
    <div class="commands">
      ${commands}
    </div>
    <p class="links">
      <a href="${RELEASES}">${c.releasesLabel}</a>
    </p>
  </section>
  <section class="section" id="what">
    <h2>${c.whatTitle}</h2>
    <div class="prose">
      ${c.what.map((paragraph) => `<p>${paragraph}</p>`).join("\n      ")}
    </div>
  </section>
</main>
<footer class="site-footer">
  <p>${c.footer}</p>
  <a class="github" href="${REPOSITORY}" aria-label="${c.repositoryLabel}">${GITHUB}</a>
</footer>
</body>
</html>
`;
}
