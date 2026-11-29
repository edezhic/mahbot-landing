import styles from "./styles.css" with { type: "text" };
import favicon from "./favicon.svg" with { type: "text" };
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

export { favicon, styles };

const card = ({ title, body }: Block) =>
  `<article class="card"><h3>${title}</h3><p>${body}</p></article>`;

const command = (label: string, line: string, primary = false) =>
  `<div class="command${primary ? " primary" : ""}"><p class="command-label">${label}</p><pre tabindex="0"><code>${line}</code></pre></div>`;

const switchLink = (lang: Lang, current: Lang) => {
  const { languageName } = content[lang];
  const currentAttr = lang === current ? ' aria-current="page"' : "";
  return `<a href="/${lang}/" hreflang="${lang}" lang="${lang}"${currentAttr}>${languageName}</a>`;
};

/** One complete page: the only source of both the served and the built HTML. */
export function renderPage(lang: Lang): string {
  const c = content[lang];
  const alternates = LANGS.filter((other) => other !== lang)
    .map((other) => `<meta property="og:locale:alternate" content="${content[other].locale}">`)
    .join("\n");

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
<link rel="icon" href="/favicon.svg" type="image/svg+xml">
<link rel="stylesheet" href="/styles.css">
</head>
<body>
<a class="skip-link" href="#main">${c.skip}</a>
<header class="site-header">
  <a class="site-wordmark" href="/${lang}/">MahBot</a>
  <nav class="languages" aria-label="${c.languagesLabel}">
    ${LANGS.map((other) => switchLink(other, lang)).join("\n    ")}
  </nav>
</header>
<main id="main">
  <section class="hero">
    <p class="eyebrow">${c.eyebrow}</p>
    <h1>MahBot</h1>
    <p class="tagline">${c.tagline}</p>
    <p class="lede">${c.lede}</p>
    <a class="button" href="#get">${c.cta}</a>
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
      ${command(c.unixLabel, UNIX_INSTALL, true)}
      ${command(c.winLabel, WINDOWS_INSTALL)}
    </div>
    <ul class="notes">
      ${c.notes.map((note) => `<li>${note}</li>`).join("\n      ")}
    </ul>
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
