import { mkdir, rm, writeFile } from "node:fs/promises";
import { join } from "node:path";
import { LANGS } from "./src/content";
import { favicon, renderPage, styles } from "./src/site";

const DIST = join(import.meta.dir, "dist");

await rm(DIST, { recursive: true, force: true });
await mkdir(DIST, { recursive: true });

for (const lang of LANGS) {
  await mkdir(join(DIST, lang), { recursive: true });
  await writeFile(join(DIST, lang, "index.html"), renderPage(lang));
}

// A plain static server shows the English page at the entry address.
await writeFile(join(DIST, "index.html"), renderPage("en"));
await writeFile(join(DIST, "styles.css"), styles);
await writeFile(join(DIST, "favicon.svg"), favicon);

console.log(`dist/: index.html + ${LANGS.map((lang) => `${lang}/`).join(" ")} + styles.css + favicon.svg`);
