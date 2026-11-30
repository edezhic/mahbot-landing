import { copyFile, mkdir, rm, writeFile } from "node:fs/promises";
import { join } from "node:path";
import { LANGS } from "./src/content";
import { renderPage } from "./src/site";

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

for (const lang of LANGS) {
  await mkdir(join(DIST, lang), { recursive: true });
  await writeFile(join(DIST, lang, "index.html"), renderPage(lang, "both"));
}

// A plain static server shows the English page at the entry address; plain files cannot pick a command.
await writeFile(join(DIST, "index.html"), renderPage("en", "both"));

// A copy of the site served from plain files carries the icons too: they are root-absolute files.
for (const [from, to] of ICONS) await copyFile(join(ASSETS, from), join(DIST, to));

console.log(`dist/: index.html, ${LANGS.map((lang) => `${lang}/`).join(" ")}, ${ICONS.map(([, to]) => to).join(" ")}`);
