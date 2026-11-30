import { copyFile, mkdir, rm, writeFile } from "node:fs/promises";
import { join } from "node:path";
import { LANGS, PAGES } from "./src/content";
import { renderCapability, renderPage } from "./src/site";

const DIST = join(import.meta.dir, "dist");
const ASSETS = join(import.meta.dir, "assets");

/** The served icons and the vendored files they come from. */
const ICONS = [
  ["mb-icon.ico", "favicon.ico"],
  ["favicon-32.png", "favicon-32.png"],
  ["apple-touch-icon.png", "apple-touch-icon.png"],
] as const;

await rm(DIST, { recursive: true, force: true });
await mkdir(DIST, { recursive: true });

// Plain files cannot ask GitHub: the static copy carries no release version in its footer.
for (const lang of LANGS) {
  await mkdir(join(DIST, lang), { recursive: true });
  await writeFile(join(DIST, lang, "index.html"), renderPage(lang, "both", null));
  for (const page of PAGES) {
    await mkdir(join(DIST, lang, page), { recursive: true });
    await writeFile(join(DIST, lang, page, "index.html"), renderCapability(lang, page, null));
  }
}

// A plain static server shows the English page at the entry address; plain files cannot pick a command.
await writeFile(join(DIST, "index.html"), renderPage("en", "both", null));

// A copy of the site served from plain files carries the icons too: they are root-absolute files.
for (const [from, to] of ICONS) await copyFile(join(ASSETS, from), join(DIST, to));

console.log(
  `dist/: index.html, ${LANGS.map((lang) => `${lang}/`).join(" ")}, ` +
    `${LANGS.length * PAGES.length} capability pages, ${ICONS.map(([, to]) => to).join(" ")}`,
);
