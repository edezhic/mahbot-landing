# mahbot-landing

MahBot's landing page: what MahBot is, what it does and how to get it, in English, Russian and Spanish.
A stranger opens it and within a minute knows whether the product is for them; the install command is the
page's only call to action.

## Run it

```sh
bun start
```

That builds `dist/` and serves the site on <http://127.0.0.1:8794/>. Bun 1.2 or newer is the only requirement:
the project has no dependencies, so a fresh clone needs nothing installed first.

- `PORT` — port to listen on, default `8794`; `HOST` — bind address, default `127.0.0.1`.
- `bun run build` writes the static site to `dist/`; `dist/` is not committed.
- `bun start` is the one command to hand to anything that starts the site.

`server.ts` is both the local server and the deployment entry: the pages are compiled into it, so
`bun build --compile server.ts` produces a single self-contained binary that reads no files at runtime.

## Pages

| Address | What it is |
| --- | --- |
| `/` | The entry: sends the visitor to their language — the remembered choice, then `Accept-Language`, then English. |
| `/en/`, `/ru/`, `/es/` | The complete page in each language. Never redirected. |

A language choice is remembered in one cookie that holds the language code and nothing else. The switcher is
plain links and the page carries no JavaScript.

Served by any plain static file server, `dist/` is a complete site: `/` shows the English page and every
language stays reachable through the switcher.

## Content

Claims follow the product README at <https://github.com/edezhic/mahbot> but not its wording where it
overstates a fresh install: voice, spoken replies and local transcription are off by default, the
document tool writes into its own output folder, and rendering a page is the rasterizer's job rather
than a document operation. The install commands and links are repeated verbatim, and the three
languages must say the same thing. Copy lives in `src/content.ts`, one object per language; styles in
`src/styles.css`; `src/site.ts` renders every page from them.
