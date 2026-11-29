import { mkdir, rm, writeFile } from "node:fs/promises";
import { join } from "node:path";
import { LANGS } from "./src/content";
import { renderPage, styles } from "./src/site";

const DIST = join(import.meta.dir, "dist");

await rm(DIST, { recursive: true, force: true });
await mkdir(DIST, { recursive: true });

for (const lang of LANGS) {
  await mkdir(join(DIST, lang), { recursive: true });
  await writeFile(join(DIST, lang, "index.html"), renderPage(lang, "both"));
}

// A plain static server shows the English page at the entry address; plain files cannot pick a command.
await writeFile(join(DIST, "index.html"), renderPage("en", "both"));
await writeFile(join(DIST, "styles.css"), styles);

console.log(`dist/: index.html + ${LANGS.map((lang) => `${lang}/`).join(" ")} + styles.css`);
