# mahbot-landing

MahBot's landing page in English, Russian and Spanish: the hero, then what it does, how to get it, how
it works and what it is, with the repository and the newest release in the top-left corner of every
page — and a page of its own for each of the four capabilities. The install command is the page's only
call to action.

## Run it

```sh
bun start
```

That builds `dist/` and serves the site on <http://127.0.0.1:8794/>. Bun 1.4 or newer is the only
requirement; the project has no dependencies.

- `PORT` — port to listen on, default `8794` (`0` asks the operating system for a free port); `HOST` —
  bind address, default `127.0.0.1`.
- `RELEASE_API` — where the page's version comes from, default GitHub's newest release of the product;
  `RELEASE_INTERVAL_MS` — how often it is asked, default five minutes.
- `MCP_CLIENT_URL` — where the MCP client document is fetched from, default `mcp-client.json` on the
  product repository's `main` branch; `MCP_CLIENT_INTERVAL_MS` — how often it is re-fetched, default
  three minutes.
- `BEACON_FILE` — the file the beacon's document is read from, default
  `/var/lib/mahbot-peers/beacon.json`.
- `bun run build` writes the static site to `dist/`; `dist/` is not committed.

`server.ts` is both the local server and the deployment entry: the pages and icons are compiled into it,
so `bun build --compile server.ts` produces a single self-contained binary that needs no files beside it
at runtime.

## Pages

| Address | What it is |
| --- | --- |
| `/` | The entry: the complete page in the visitor's language — the pick made in the switcher, then `Accept-Language`, then English. Served, never redirected. |
| `/en/`, `/ru/`, `/es/` | The same page at its own address. These are canonical, and the page names its language address in `<link rel="canonical">`. |
| `/en/automations/` … `/es/media/` | Twelve capability pages, at the same Latin slug in all three languages: `automations`, `software`, `documents`, `media`. Each carries the capability's name, an introduction, three request → result exchanges, five worked examples, an integrations block on automations alone, three hard cases, the landing page's closing call to action and a link back. Both the slashed and the unslashed form answer with the page and no redirect, except that a `?lang=` pick on either form redirects to the slashed address. |

The switcher is the browser's own disclosure at the top-right of the hero; its mirror in the top-left
holds the repository's mark and, beside it, the newest release. A pick is an ordinary link to
`/{lang}/?lang={lang}` — or `/{lang}/{page}/?lang={lang}` on a capability page — so it stays where the
visitor was.

A pick records the language in one cookie, `lang-choice`, and nothing else. Only a pick writes it,
never a page view; it has no expiry of its own, and carries `Path=/`, `HttpOnly`, `SameSite=Lax` and
`Secure`. The stored pick is read at `/` alone, so an explicit `/ru/` address always wins.

The install block follows the request's `User-Agent`: a Windows client gets the PowerShell command, a
desktop macOS or Linux client the shell command, and everyone else — phones, tablets, robots, a missing
or unrecognised agent — both.

Each of the four capability cards holds one link: the invitation at the card's foot, stretched over the
whole card, so a click anywhere on it — the title, the text, the space around them — opens that
capability's page in the current language. All four invitations read the same — "See it at work", beside
a small arrow — and each link's accessible name adds the capability it leads to, so the four are told
apart by name. With the pointer on the card, or the link focused by keyboard, the card's top hairline
and the rule under the invitation turn teal and the arrow slides to the right; the focus ring is drawn
around the card, not around the invitation alone. A touch screen has no pointer, so there the same
highlight follows how close the card is to the centre of the screen, fading with distance; a browser too
old for scroll-driven animation keeps the card at rest, and under reduced motion there is no scrolling
highlight at all.

Every navigation from one document to another cross-fades over about a quarter of a second — the page
being left fading out as the page being opened fades in — with no other motion: no sliding, no scaling.
It is the browser's own cross-document view transition, opted into in the page's stylesheet alone, so it
needs no script and works with scripting off; the language pick's redirect fades like any other
navigation, a reload does not, and a jump within a page is not a navigation. A browser too old to
support it opens the next page as it does today, and under reduced motion the site's styles switch the
transition off, so the next page appears immediately.

Served by a plain static file server, `dist/` is the whole site but four things: `/` shows the English
page, plain files cannot pick a command (so both are always carried) or record a language, a
capability page answers only at its slashed address, and the pages show no release and no documents.
The styles travel inside every page and the copy script inside the landing pages; only the icons are
separate files.

The landing page's one script is the copy control on the install commands. It adds a button to each
command panel, copies the exact command on a click of the button or the panel, and shows a tick for two
seconds or a cross when the browser refused the write. Its three invisible strings arrive in the page's
`data-copy-*` attributes, so one copy of the file serves every language and install variant. Capability
pages carry no script.

## Documents

`https://mahbot.com/mcp-client.json` is the product's own file, passed through; an MCP authorisation
server reads it to identify MahBot as a client. It is the exact path and nothing else, is not linked
from any page, belongs to no language and ignores the language cookie.

The bytes are the product repository's `mcp-client.json` on `main`, served exactly as they are there:
nothing is re-serialised, re-indented, re-encoded or given a byte-order mark. The document names its
own client by address and callback port, so a byte that differs names the wrong client. It answers
`application/json` with `Cache-Control: public, max-age=120` and a validator. The running site
re-fetches it every three minutes; a failed fetch leaves the last good copy being served, and is logged
once when the failure begins. Before the first successful fetch the address answers `404` with
`Cache-Control: no-cache`, so the moment the document appears a client sees it.

`https://mahbot.com/beacon.json` publishes the network beacon's address and key fingerprint. The site
neither generates nor stores it: the beacon's own deployment writes
`/var/lib/mahbot-peers/beacon.json` on the same machine, and the site reads that file and passes its
bytes on exactly as they are. It answers `application/json` with `Cache-Control: public, max-age=60`
and a validator, is never compressed and declares no `Vary`. The file is read on each request behind an
in-memory copy keyed on its modification time and size, so a rotation reaches the address on the next
request without a restart — unless the new file has the same size and lands within the same timestamp
tick, which the stat cannot tell apart.

A file that is missing, unreadable or not a JSON object with string `address` and `fingerprint` fields
— including bytes that are not UTF-8 — is no document: the address answers `404` with
`Cache-Control: no-store`. There is no last-known-good copy, because a stale fingerprint is worse than
none. The service log gains one line when the fingerprint changes or the document goes absent,
not one per request.

Neither document is part of `dist/`, so the static build answers `404` for both.

## Icons

The tab icon, the browser's default `/favicon.ico` and the Apple touch icon come from the product's own
artwork in <https://github.com/edezhic/mahbot> under `assets/`, covered by that project's MIT OR
Apache-2.0 licence. `assets/mb-icon.ico` is the product's file, copied verbatim. The two served
reductions are committed because the deploy runner has no image tools; the recipe reads the artwork
from the product repository:

```sh
tmp=$(mktemp -d)
for size in 256 1024; do
  curl -fsSL -o "$tmp/mb-icon-$size.png" \
    "https://raw.githubusercontent.com/edezhic/mahbot/main/assets/mb-icon-$size.png"
done
magick "$tmp/mb-icon-256.png" -filter lanczos -resize 32x32 -strip -depth 8 \
  -define png:color-type=6 assets/favicon-32.png
magick "$tmp/mb-icon-1024.png" -filter lanczos -resize 180x180 -background '#05060a' \
  -alpha remove -alpha off -strip -depth 8 assets/apple-touch-icon.png
rm -rf "$tmp"
```

The page declares the 32×32 PNG as its tab icon and `/apple-touch-icon.png`; `/favicon.ico` stays at
the browser's default address. The tab icon keeps the artwork's transparent corners; the Apple touch
icon is flattened onto the page background because iOS paints transparency black. `server.ts` embeds
the three files in the binary, and `bun run build` copies them to the root of `dist/`. Each answers
with its own content type and `Cache-Control: public, max-age=86400`.

## Deploy

`.github/workflows/deploy.yml` compiles `server.ts` into one self-contained Linux x86-64 binary and
installs it on the droplet. It runs on every push to `main` and on manual dispatch; a manual run with
**build only** checked compiles and smoke-tests the artifact and touches nothing else.

The build pins Bun 1.4.5 and runs `bun build --compile --target=bun-linux-x64-baseline
--no-compile-autoload-dotenv --no-compile-autoload-bunfig --outfile mahbot-landing server.ts` — never
`bun start`. The two `--no-compile-autoload-*` flags disable autoloading of `.env` and `bunfig.toml`,
so only the unit's environment configures the binary. On Bun 1.4 the x64 binary itself targets Nehalem
(SSE4.2) and selects AVX2 or AVX-512 at runtime, so it needs no AVX2; `-baseline` is kept as a
backward-compatibility alias for that same binary. The build job runs the static-site check and
smoke-tests the compiled artifact against a stub for the release and the MCP client document.
The deploy job uploads the artifact, installs it after a checksum check, and verifies the public site;
a run whose commit is no longer the head of `main` does not deploy, and a run that cannot read the head
fails instead of deploying. If verification fails, or the install itself fails after the release was
switched, the release that was serving before is restored; a first install that fails is torn down.

The static-site check, build and smoke always run; server steps run only when the deployment
credentials are present. A partial set fails the run and names the missing secret. `SITE_DOMAIN` is
required whenever the credentials are present.

### Secrets and variable

| Name | Kind | Value |
| --- | --- | --- |
| `DEPLOY_HOST` | secret | the droplet's address |
| `DEPLOY_USER` | secret | `root` |
| `DEPLOY_SSH_KEY` | secret | the private half of the deploy ed25519 key, without a passphrase |
| `DEPLOY_HOST_KEY` | secret | one `known_hosts` line for the droplet, ed25519 preferred |
| `SITE_DOMAIN` | variable | the apex name, without `www` |

Get the host key once, outside the workflow, and store the printed line as `DEPLOY_HOST_KEY`:

```sh
ssh-keyscan -t ed25519 <host>
```

Check the printed key against the droplet before storing it. If the droplet is rebuilt its host key
changes: the run fails on host-key verification, and you repeat `ssh-keyscan`, check the new key out of
band and update the secret.

### The server

Ubuntu 24.04 on x86-64, reachable as `root` with that key, with 22/80/443 open and the apex and `www`
already pointing at it. The first run installs the Caddy reverse proxy from the distribution's
packages — 2.6 on Ubuntu 24.04 — and creates the unprivileged `mahbot-landing` user.

The app listens on `127.0.0.1:8794` only; the proxy is the only public listener. The service is capped
at `MemoryMax=256M`, well above the footprint of a static server. To change the port, edit `PORT` in
`/etc/mahbot-landing.env` and re-run the workflow. Caddy obtains one certificate per hostname and keeps
them across deploys.

The site is served over HTTPS only: HTTP answers every request with a permanent redirect to the same
path and query on the apex, and `www` lands on the encrypted apex too. Every encrypted answer carries
`Strict-Transport-Security: max-age=15552000`, without `includeSubDomains` and without `preload`; no
plain-HTTP answer carries it. Once a browser has seen that header it refuses plain HTTP to these names
for six months, so a certificate that later lapses becomes an outage with no fallback.

The certificate is not part of the release: it lives in the proxy's own storage and a rollback does not
restore it, so a certificate problem is fixed by re-running the deploy, not by putting an older release
back. A rollback restores the release, not the proxy: the Caddyfile written by the failed run stays in
place, so HSTS and the proxy's settings outlive it.

### First deploy

Set the deployment secrets and the `SITE_DOMAIN` variable, then push to `main` (or run the workflow
manually with **build only** unchecked). The first run is green only once the certificates exist for
both names, so a domain whose DNS does not resolve to the droplet yet shows up as a red deploy that
says TLS is the reason.

## Content

Claims follow the product README at <https://github.com/edezhic/mahbot>. The media card states what the
work produces, not what it needs. Where a case needs something the product has no built-in tool for,
the agent builds the missing piece itself, so no copy hedges about what the product supposedly cannot
do. A capability the product genuinely lacks stays off the page and is raised with the owner for a
decision. The install commands are repeated verbatim, and the three languages must say the same thing.

The owner's wording, supplied in each language, is used verbatim and never translated, reworded or
extended. The capability cards' invitation is the owner's wording too, and is the same on all four, so
each link's accessible name adds the capability it leads to. Copy lives in `src/content.ts`, one object
per language, with a `pages` record for the capability pages; styles in `src/styles.css`; `src/site.ts`
renders every page from them.

The Spanish page is general European Spanish: where a word differs between Spain and Latin America, the
European form is used (`ordenador`, `vídeo`), and neutral terms stay as they are. The locale tag is
`es_ES`: one Spanish version for every Spanish-speaking visitor, `/es/` with `lang="es"`, not a
regional variant.
