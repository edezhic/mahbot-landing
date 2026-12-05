import styles from "./styles.css" with { type: "text" };
import copyScript from "./copy.js" with { type: "text" };
import {
  LANGS,
  REPOSITORY,
  UNIX_INSTALL,
  WINDOWS_INSTALL,
  content,
  type Block,
  type Copy,
  type Exchange,
  type Lang,
  type Page,
} from "./content";
import type { Release } from "./release";

/** The stylesheet as it is delivered: its comments document the source and need not reach every visitor. */
export const STYLES = styles.replace(/\/\*[\s\S]*?\*\//g, "");

/** Which install command a page carries: the visitor's desktop system, or both when unsure. */
export const INSTALLS = ["unix", "windows", "both"] as const;
export type Install = (typeof INSTALLS)[number];

/** One install command: the panel is the click target, and the script adds the copy button to its label row. */
const command = (label: string, line: string, primary: boolean) =>
  `<div class="command${primary ? " primary" : ""}"><p class="command-label">${label}</p><div class="command-scroll"><pre tabindex="0"><code>${line}</code></pre></div></div>`;

/** A language code and a language's own name are identifiers, not words: the attribute is the standard opt-out, the class is the one Chrome's built-in translator reads. */
const NO_TRANSLATE = 'translate="no" class="notranslate"';

/**
 * A pick, not a visit: the marker is what tells the server to record the choice, and the address
 * names the page the visitor is on, so a pick stays where it was. Plain files ignore the marker.
 */
const switchLink = (lang: Lang, current: Lang, path: string) => {
  const { languageName } = content[lang];
  const currentAttr = lang === current ? ' aria-current="page"' : "";
  return `<a href="/${lang}${path}/?lang=${lang}" hreflang="${lang}" lang="${lang}" ${NO_TRANSLATE}${currentAttr}>${languageName}</a>`;
};

/** Drawn in the page: the mark costs no image file and no request. */
const GLOBE = `<svg class="globe" viewBox="0 0 16 16" aria-hidden="true"><circle cx="8" cy="8" r="6.25"/><ellipse cx="8" cy="8" rx="2.9" ry="6.25"/><path d="M1.75 8h12.5"/></svg>`;

/** The GitHub mark, drawn the same way; the link's label is the name a screen reader announces. */
const GITHUB = `<svg class="github-mark" viewBox="0 0 16 16" aria-hidden="true"><path d="M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38 0-.19-.01-.82-.01-1.49-2.01.37-2.53-.49-2.69-.94-.09-.23-.48-.94-.82-1.13-.28-.15-.68-.52-.01-.53.63-.01 1.08.58 1.23.82.72 1.21 1.87.87 2.33.66.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82.64-.18 1.32-.27 2-.27.68 0 1.36.09 2 .27 1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48 0 1.07-.01 1.93-.01 2.2 0 .21.15.46.55.38A8.01 8.01 0 0 0 16 8c0-4.42-3.58-8-8-8z"/></svg>`;

/**
 * The "how it works" drawings. A person is a head and a shallow shoulder arc, an agent a rounded
 * square with two dots, a message a line with an arrowhead; both drawings are decorative and carry no
 * words. The first shows the reader's one conversation, in teal, and the work handed on to the agents
 * that fit; the second, drawn smaller and in muted, shows other people's single messages crossing into
 * the system. The glyph helpers fix the proportions once, so both drawings carry the same shapes.
 */
const round = (value: number) => Math.round(value * 100) / 100;

/** A person: a head and a shoulder arc beneath it, outline only. */
const person = (x: number, y: number, r: number) => {
  const halfWidth = round(1.5 * r);
  const endpoint = round(2.8 * r);
  const control = round(0.6 * r);
  return `<circle cx="${x}" cy="${y}" r="${r}"/><path d="M${round(x - halfWidth)} ${round(y + endpoint)} Q${x} ${round(y + control)} ${round(x + halfWidth)} ${round(y + endpoint)}"/>`;
};

/** An agent: a rounded square with two filled dots, the same glyph at any size. */
const agent = (x: number, y: number, size: number) => {
  const half = size / 2;
  const offset = round(half * 0.33);
  const dot = round(size * 0.07);
  return `<rect x="${round(x - half)}" y="${round(y - half)}" width="${size}" height="${size}" rx="${round(size * 0.21)}"/><circle class="dot" cx="${round(x - offset)}" cy="${y}" r="${dot}"/><circle class="dot" cx="${round(x + offset)}" cy="${y}" r="${dot}"/>`;
};

const FLOW_ONE = `<svg class="flow-art" viewBox="0 0 260 110" aria-hidden="true">
          ${person(20, 40, 8.5)}
          <g class="accent">
            <path d="M40 38 H103"/><path class="head" d="M111 38 L103 34 L103 42 Z"/>
            <path d="M103 54 H47"/><path class="head" d="M39 54 L47 50 L47 58 Z"/>
          </g>
          ${agent(135, 41, 38)}
          <g class="dashed">
            <path d="M158 41 L199 19"/><path class="head" d="M206 15 L200.9 22.3 L197.1 15.3 Z"/>
            <path d="M158 41 H198"/><path class="head" d="M206 41 L198 45 L198 37 Z"/>
            <path d="M158 41 L199 63"/><path class="head" d="M206 67 L197.1 66.7 L200.9 59.7 Z"/>
          </g>
          ${agent(222, 15, 24)}
          ${agent(222, 41, 24)}
          ${agent(222, 67, 24)}
        </svg>`;

const FLOW_TWO = `<svg class="flow-art flow-quiet" viewBox="0 0 260 110" aria-hidden="true">
          <path class="edge" d="M130 16 V94"/>
          ${person(80, 23, 6)}
          ${person(80, 46, 6)}
          ${person(80, 69, 6)}
          ${agent(178, 32, 24)}
          ${agent(178, 55, 24)}
          ${agent(178, 78, 24)}
          <path d="M90 32 H158"/><path class="head" d="M166 32 L158 28.5 L158 35.5 Z"/>
          <path d="M90 55 H158"/><path class="head" d="M166 55 L158 51.5 L158 58.5 Z"/>
          <path d="M90 78 H158"/><path class="head" d="M166 78 L158 74.5 L158 81.5 Z"/>
        </svg>`;

/** Everything the head and the previews say about one page, whichever page it is. */
type Meta = { title: string; description: string; locale: string };

/** The head every page shares; only what the page is about differs. */
const head = ({ title, description, locale }: Meta, lang: Lang, canonical: string) => {
  const alternates = LANGS.filter((other) => other !== lang)
    .map((other) => `<meta property="og:locale:alternate" content="${content[other].locale}">`)
    .join("\n");
  return `<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${title}</title>
<meta name="description" content="${description}">
<meta name="theme-color" content="#05060a">
<meta property="og:type" content="website">
<meta property="og:site_name" content="MahBot">
<meta property="og:title" content="${title}">
<meta property="og:description" content="${description}">
<meta property="og:locale" content="${locale}">
${alternates}
<meta name="twitter:card" content="summary">
<link rel="canonical" href="${canonical}">
<link rel="icon" href="/favicon-32.png" type="image/png" sizes="32x32">
<link rel="apple-touch-icon" href="/apple-touch-icon.png">
<style>${STYLES}</style>`;
};

/**
 * The switcher: drawn in the header's top-right corner but last in the markup, so the skip link
 * still lands on the content. `path` is the page the pick keeps the visitor on.
 */
const picker = (c: Copy, lang: Lang, path: string) =>
  `<details class="language-picker">
      <summary><span ${NO_TRANSLATE}>${lang.toUpperCase()}</span><span class="visually-hidden">${c.languagesLabel}</span>${GLOBE}</summary>
      <nav class="language-menu" aria-label="${c.languagesLabel}">
        ${LANGS.map((other) => switchLink(other, lang, path)).join("\n        ")}
      </nav>
    </details>`;

/** The version and its address arrive from the network, so everything inserted from them is escaped. */
const escape = (value: string) => value.replace(/[&<>"']/g, (ch) => `&#${ch.charCodeAt(0)};`);

/**
 * The top-left pair, the mirror of the language control: the repository's mark and, beside it, the
 * newest release the site knows. Drawn in the page, so no file and no request. A site with no version
 * yet shows the mark alone rather than a gap. The version arrives from the network, so it is escaped;
 * it is a token, not a word, so a translator leaves it as GitHub names it.
 */
const marks = (c: Copy, release: Release | null) => {
  const version = release
    ? `<a class="release notranslate" translate="no" href="${escape(release.url)}" aria-label="${escape(c.releaseLabel(release.version))}">${escape(release.version)}</a>`
    : "";
  return `<header class="site-marks"><a class="github" href="${REPOSITORY}" aria-label="${c.repositoryLabel}">${GITHUB}</a>${version}</header>`;
};

/** A capability card and the link to its page; the link's label names the capability, its text does not. */
const card = (lang: Lang, { title, body, page, more, moreLabel }: Block) =>
  `<article class="card"><h3>${title}</h3><p>${body}</p><p class="links"><a href="/${lang}/${page}/" aria-label="${moreLabel}">${more}</a></p></article>`;

/**
 * One exchange in the product's own conversation: the visitor's words on the left, MahBot's on the
 * right — the inverse of the usual messaging convention. Left and right mean nothing to a screen
 * reader, so each bubble opens with a hidden label naming who is speaking; the role mark above an
 * answer is drawn by the stylesheet and says nothing.
 */
const exchange = (c: Copy, { request, answer, how }: Exchange) =>
  `<article class="exchange">
        <p class="bubble request"><span class="visually-hidden">${c.youLabel}</span> ${request}</p>
        <p class="bubble answer"><span class="visually-hidden">${c.botLabel}</span> ${answer}</p>
        <p class="how"><span class="how-label">${c.howLabel}</span> ${how}</p>
      </article>`;

/**
 * One complete page, the only source of both the served and the built HTML. The stylesheet and the
 * copy script travel inside the document, so the page itself is one request; the icons are separate
 * files the browser fetches for its own chrome. The canonical names the language address, which is
 * what the entry address serves without redirecting to it. `release` is the version the top-left
 * corner names, or null when the site has none to name.
 */
export function renderPage(lang: Lang, install: Install, release: Release | null): string {
  const c = content[lang];

  const unix = { label: c.unixLabel, line: UNIX_INSTALL };
  const windows = { label: c.winLabel, line: WINDOWS_INSTALL };
  const shown = install === "both" ? [unix, windows] : [install === "windows" ? windows : unix];
  // The first command is the primary one, so a lone command never takes the secondary style.
  const commands = shown.map(({ label, line }, index) => command(label, line, index === 0)).join("\n      ");

  return `<!doctype html>
<html lang="${lang}">
<head>
${head(c, lang, `/${lang}/`)}
</head>
<body data-copy-label="${escape(c.copyLabel)}" data-copy-done="${escape(c.copyDone)}" data-copy-error="${escape(c.copyError)}">
<a class="skip-link" href="#main">${c.skip}</a>
${marks(c, release)}
<main id="main">
  <section class="hero">
    <p class="eyebrow">${c.eyebrow}</p>
    <h1>MahBot</h1>
    <p class="tagline">${c.tagline}</p>
    <p class="lede">${c.lede}</p>
    <a class="button" href="#get">${c.cta}</a>
    ${picker(c, lang, "")}
  </section>
  <section class="section" id="does">
    <h2>${c.doesTitle}</h2>
    <div class="cards">
      ${c.does.map((block) => card(lang, block)).join("\n      ")}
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
  </section>
  <section class="section" id="how">
    <h2>${c.howTitle}</h2>
    <div class="flows">
      <div class="flow">
        ${FLOW_ONE}
        <p>${c.how[0]}</p>
      </div>
      <div class="flow">
        ${FLOW_TWO}
        <p>${c.how[1]}</p>
      </div>
    </div>
  </section>
  <section class="section" id="what">
    <h2>${c.whatTitle}</h2>
    <div class="prose">
      ${c.what.map((paragraph) => `<p>${paragraph}</p>`).join("\n      ")}
    </div>
  </section>
</main>
<script>${copyScript}</script>
</body>
</html>
`;
}

/**
 * A capability page: the capability's name, its introduction, the request → result exchanges, the
 * worked examples, the integrations block where the capability has one, the hard cases, and the
 * landing page's own closing call to action. It carries no install command, so nothing on it follows
 * the visitor's browser.
 */
export function renderCapability(lang: Lang, page: Page, release: Release | null): string {
  const c = content[lang];
  const { title, description, heading, intro, exchanges, examples, integrations, hardCases } =
    c.pages[page];

  const asked = exchanges.items.map((item) => exchange(c, item)).join("\n      ");
  const worked = examples
    .map(({ title, text }) => `<article class="card"><h2>${title}</h2><p>${text}</p></article>`)
    .join("\n      ");
  const hard = hardCases.items
    .map(({ title, text }) => `<article class="card"><h3>${title}</h3><p>${text}</p></article>`)
    .join("\n      ");

  const block = integrations
    ? `<section class="section">
    <h2>${integrations.title}</h2>
    <div class="prose">
      <p>${integrations.text}</p>
    </div>
  </section>
  `
    : "";

  return `<!doctype html>
<html lang="${lang}">
<head>
${head({ title, description, locale: c.locale }, lang, `/${lang}/${page}/`)}
</head>
<body>
<a class="skip-link" href="#main">${c.skip}</a>
${marks(c, release)}
<main id="main">
  <section class="hero page">
    <h1>${heading}</h1>
    <p class="lede">${intro}</p>
    ${picker(c, lang, `/${page}`)}
  </section>
  <section class="section">
    <h2>${exchanges.title}</h2>
    <div class="exchanges">
      ${asked}
    </div>
  </section>
  <section class="section">
    <div class="cards examples">
      ${worked}
    </div>
  </section>
  ${block}<section class="section">
    <h2>${hardCases.title}</h2>
    <div class="cards examples">
      ${hard}
    </div>
  </section>
  <section class="section" id="get">
    <div class="prose">
      <p>${c.getLede}</p>
    </div>
    <a class="button" href="/${lang}/#get">${c.cta}</a>
    <p class="links">
      <a href="/${lang}/">${c.back}</a>
    </p>
  </section>
</main>
</body>
</html>
`;
}
