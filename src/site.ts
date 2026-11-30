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
<style>${styles}</style>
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
  <section class="section" id="what">
    <h2>${c.whatTitle}</h2>
    <div class="prose">
      ${c.what.map((paragraph) => `<p>${paragraph}</p>`).join("\n      ")}
    </div>
  </section>
  <section class="section" id="does">
    <h2>${c.doesTitle}</h2>
    <div class="cards">
      ${c.does.map(card).join("\n      ")}
    </div>
  </section>
  <section class="section" id="reach">
    <h2>${c.reachTitle}</h2>
    <div class="cards">
      ${c.reach.map(card).join("\n      ")}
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
      <a href="${REPOSITORY}">${c.repositoryLabel}</a>
      <a href="${RELEASES}">${c.releasesLabel}</a>
    </p>
  </section>
</main>
<footer class="site-footer">
  <p>${c.footer}</p>
</footer>
</body>
</html>
`;
}
