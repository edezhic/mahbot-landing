import { copyFile, mkdir, rm, writeFile } from "node:fs/promises";
import { join } from "node:path";
import { LANGS, PAGES } from "./src/content";
import { ICONS, renderCapability, renderPage } from "./src/site";

const DIST = join(import.meta.dir, "dist");

await rm(DIST, { recursive: true, force: true });
await mkdir(DIST, { recursive: true });

// Plain files cannot ask GitHub, so the static copy carries no release version.
for (const lang of LANGS) {
  await mkdir(join(DIST, lang), { recursive: true });
  await writeFile(join(DIST, lang, "index.html"), renderPage(lang, "both", null));
  for (const page of PAGES) {
    await mkdir(join(DIST, lang, page), { recursive: true });
    await writeFile(join(DIST, lang, page, "index.html"), renderCapability(lang, page, null));
  }
}

// A plain static server shows the English page at the entry address.
await writeFile(join(DIST, "index.html"), renderPage("en", "both", null));

// The icons are root-absolute files, so the static copy needs its own.
for (const { path, source } of ICONS) await copyFile(source, join(DIST, path.slice(1)));

console.log(
  `dist/: index.html, ${LANGS.map((lang) => `${lang}/`).join(" ")}, ` +
    `${LANGS.length * PAGES.length} capability pages, ${ICONS.map(({ path }) => path.slice(1)).join(" ")}`,
);
