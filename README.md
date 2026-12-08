# mahbot-landing

MahBot's landing page, in English, Russian and Spanish: the hero, then what it does, how to get it, how it
works and what it is, with the repository and the newest release in the top-left corner of every page — and
a page of its own for each of the four capabilities. A stranger opens it and within a minute knows whether
the product is for them; the install command is the page's only call to action.

## Run it

```sh
bun start
```

That builds `dist/` and serves the site on <http://127.0.0.1:8794/>. Bun 1.2 or newer is the only requirement:
the project has no dependencies, so a fresh clone needs nothing installed first.

- `PORT` — port to listen on, default `8794`; `HOST` — bind address, default `127.0.0.1`.
- `bun run build` writes the static site to `dist/`; `dist/` is not committed.
- `bun start` is the one command to hand to anything that starts the site.
- `RELEASE_API` — where the page's version comes from, default GitHub's newest release of the product;
  `RELEASE_INTERVAL_MS` — how often it is asked, default five minutes. The smoke test points both at a
  stub, so a new release and a failed check are exercised without a network.
- `MCP_CLIENT_URL` — where the MCP client document is fetched from, default `mcp-client.json` on the
  product repository's `main` branch; `MCP_CLIENT_INTERVAL_MS` — how often it is re-fetched, default
  three minutes. The smoke test points both at its stub too.
- `BEACON_FILE` — the file the beacon's document is read from, default
  `/var/lib/mahbot-peers/beacon.json`. The smoke test points it at a file in its working directory, so
  the address is exercised without a beacon on the machine.

`server.ts` is both the local server and the deployment entry: the pages and icons are compiled into it,
so `bun build --compile server.ts` produces a single self-contained binary that needs no files beside it
at runtime.

## Pages

| Address | What it is |
| --- | --- |
| `/` | The entry: the complete page in the visitor's language — the pick made in the switcher, then `Accept-Language`, then English. Served, never redirected. |
| `/en/`, `/ru/`, `/es/` | The same page at its own address. These are the canonical ones, and the page names its language address in `<link rel="canonical">`, so the entry is not a duplicate. |
| `/en/automations/` … `/es/media/` | Twelve capability pages: one per capability, at the same Latin slug — `automations`, `software`, `documents`, `media` — in all three languages. Each carries the capability's name, an introduction, a block of three request → result exchanges, five worked examples and, on automations alone, an integrations block, then a block of three hard cases, then the landing page's own closing call to action and, last on the page, a link back to the overview. The examples and the hard cases are cards that fill the content column — three across on a wide screen, two on a tablet, one on a phone — while the page's running text keeps a narrow measure. Each names itself as its canonical address, and both the slashed and the unslashed form answer with the page and no redirect. |

The switcher is the browser's own disclosure: a compact control at the top-right of the hero — the page's
first block, with no band above it — showing the current language's two-letter code, which opens to list the
three languages as plain links. Its mirror in the top-left corner holds the repository's mark and, beside
it, the newest release: the page's first links, ahead of the heading, and the same size and treatment as the
switcher. The pair never wraps and never meets the switcher, down to 375 px. A pick is an ordinary link to
`/{lang}/?lang={lang}` that lands on that language's page; the page's one script serves only the copy control
on the install commands. On a capability page the same link names the page as well —
`/{lang}/automations/?lang={lang}` — so a pick stays where the visitor was, in the language it names.

A pick records the language in one cookie, `lang-choice`, that holds the language code and nothing else.
Only a pick writes it, never a page view, and it has no expiry of its own: the browser decides how long it
keeps it, usually until the session ends. It carries `Path=/`, `HttpOnly`, `SameSite=Lax` and `Secure` — the
site is HTTPS only. It is a functional interface preference, which is why it needs no consent; the session
lifetime is a separate decision. The stored pick is read at `/` alone, so an explicit `/ru/` address always
wins, and the `lang` cookie older versions wrote on every page view is not read at all.

The install block follows the request's `User-Agent`: a Windows client gets the PowerShell command, a desktop
macOS or Linux client the shell command, and everyone else — phones, tablets, robots, a missing or unrecognised
agent — both.

Served by any plain static file server, `dist/` is the whole site but three things: `/` shows the English page,
every language stays reachable through the switcher, the twelve capability pages answer at their slashed
addresses, and a pick simply opens that language's page — plain files ignore the marker and cannot record a
choice. Plain files cannot pick a command either, so `dist/` always carries both, and each page's styles and
copy travel inside it, with the landing pages carrying their one script inside it too; only the icons are
separate files. What plain files cannot carry is the newest release, which is the running server's
knowledge, and the two documents the server publishes beside the pages — the MCP client document, which names
a production address, and the beacon's document, read from a file on the machine; so `dist/` pages show the
repository mark alone and no copy of either document exists there. Only the binary chooses a language at `/`,
compresses, validates, names a release and passes the documents through; that divergence is deliberate.

## Icons

The tab icon, the browser's default `/favicon.ico` and the Apple touch icon come from the product's own
artwork in <https://github.com/edezhic/mahbot> under `assets/`, covered by that project's MIT OR
Apache-2.0 licence. Nothing is redrawn: `assets/mb-icon.ico`, `assets/mb-icon-256.png` and
`assets/mb-icon-1024.png` are the product's files, copied verbatim. The two served reductions are
committed because the deploy runner has no image tools:

```sh
magick assets/mb-icon-256.png -filter lanczos -resize 32x32 -strip -depth 8 \
  -define png:color-type=6 assets/favicon-32.png
magick assets/mb-icon-1024.png -filter lanczos -resize 180x180 -background '#05060a' \
  -alpha remove -alpha off -strip -depth 8 assets/apple-touch-icon.png
```

The page declares the 32×32 PNG as its tab icon and `/apple-touch-icon.png`; `/favicon.ico` stays at the
browser's default address for clients that ask for it directly. The 32×32 reduction is the tab icon because
the 256px artwork turns soft at tab size, while 32px is exact on a 2× display and reduces cleanly on a 1×
one. The tab icon keeps the artwork's transparent corners; the Apple touch icon is flattened onto the page
background because iOS paints transparency black. `server.ts` embeds the three served files in the binary,
so the droplet needs nothing but the binary; `bun run build` copies them to the root of `dist/`. Each
answers with its own content type — `image/png` for the two PNGs, `image/vnd.microsoft.icon` for the ICO —
and `Cache-Control: public, max-age=86400`: the addresses carry no version, so a day is long enough to
spare a repeat visit and short enough that new artwork does not stay invisible for long.

## Delivery

Every page is one request: the styles travel inside the document, stripped of the comments that document
them in the source, and the landing pages carry their one script inside it too. The icon files are separate:
the browser fetches an icon for its own chrome, not as part of the page. The GitHub mark in the top-left
corner is drawn in the page, so it costs no file and no request. The server keeps `/styles.css` answering, so
a page left in a browser's cache from before the change is not rendered unstyled.

The landing page's one script is the copy control on the install commands. It adds a button to each command
panel, so the control is absent from the markup until the script runs; with scripting off the commands are
read and selected by hand as before, and nothing else on the page gains behaviour. A click on the button, or
anywhere on the panel, puts the exact command on the clipboard — the whole line even when the panel clips it
— and the button shows a tick for two seconds, or a cross when the browser refused the write; the label is
never replaced and no word appears on screen. The button is a real control in the tab order, takes the page's
focus ring and is named after the command it copies, and the result is announced through a polite status
region without moving focus. The script carries no words of its own: the three invisible strings arrive in
the page's `data-copy-*` attributes, so one copy of the file serves every language and every install variant.
The clipboard API exists only in a secure context, which production is; a copy served over plain HTTP shows
the failure state rather than a fallback (a browser treats localhost as secure, so the local preview copies
too). The capability pages carry no script.

`src/copy.js` is the script's only source: `src/site.ts` inlines it into the landing pages, and the deploy's
guard accepts one script per page only when it is this file, and none on the capability pages. A second
script or a script with a source fails the deploy, as do an `on…=` handler and a `javascript:` URL; the
guard still refuses images, fonts, imports, preloads, frames and media, and runs on the served pages and on
the static build alike.

The top-left corner names the product's newest published release, fetched by the running site and never by
the visitor's browser. One request every five minutes goes to GitHub's newest-release endpoint, which skips
drafts and prereleases; the tag is what the page shows, linked to that release's page, with the product's
name and the version as its accessible name, and marked so a translator leaves the token alone. Nothing is
requested per visitor and nothing is requested per page. A change rebuilds every page around the new
version, so each page's validator changes with its bytes and a copy a visitor holds is no longer confirmed:
with the one-minute freshness window, a release published now is visible on a reload within about six
minutes. A check that fails — GitHub unreachable, rate-limiting or answering with no release — keeps the
version the site last saw, leaves a line in the service log, and never stops the site; a site that has never
had a version shows the mark alone, with no gap where the version would be. The first check starts after the
socket is listening, so startup never waits for GitHub.

The site compresses its own responses once — Brotli, gzip, or neither — and again, in one pass, whenever
the release changes; the proxy leaves that alone. Each page response carries a validator, so a
repeat visit to a language address or a capability page inside a one-minute window costs no request and a
later one is confirmed with a `304` instead of the body; what a response varies by is declared, so no cache
hands one visitor another's page. The landing page follows the visitor's browser for its install command, so
it varies by the user agent as well as the coding; a capability page carries no install command and is the
same for everyone, so it varies by the encoding alone and is cacheable like the language pages. Page views
set no cookie. The icons are served as stored, never compressed, and carry no validator.

## The MCP client document

An MCP authorisation server reads one document from this site to identify MahBot as a client, and it is not
a page: `https://mahbot.com/mcp-client.json` is the product's own file, passed through. It is the exact path
and nothing else — `/mcp-client.json/` is a `404` — and the apex answers it directly, with no redirect to
`www` or to a language version. It is not linked from any page, belongs to no language and ignores the
language cookie.

The bytes are the product repository's `mcp-client.json` on `main` —
`https://raw.githubusercontent.com/edezhic/mahbot/main/mcp-client.json` — served exactly as they are there:
nothing is re-serialised, re-indented, re-encoded or given a byte-order mark, and no newline is added
or removed. The document names its own client by address and callback port, so a byte that differs names
the wrong client. It answers `application/json` with no parameter, `Cache-Control: public, max-age=120` and
a validator over the bytes, so a repeat visit inside two minutes needs no request and a later one is
confirmed with a `304` instead of the document.

The running site keeps its own copy and re-fetches it every three minutes, the way it follows the newest
release, so a change in the repository reaches the address within about eight minutes — the file host caches
the file for five on top of that refresh — and a client holding a copy sees it within about ten. A failed
fetch changes nothing: an unreachable host, a `404` for a file that moved and an empty body all leave the
last good copy being served, and the failure is written to the service log once when it begins rather than
on every attempt, so a file the product has not published yet does not fill the log. A restart fetches at
once; if that fetch fails the address answers `404` until one succeeds, and that `404` carries
`Cache-Control: no-cache`, so the moment the document appears a client sees it. There is no
`Access-Control-Allow-Origin`: the authorisation server reads the document over its own connection, and no
browser does.

The document is never part of `dist/`, so the static build — and the preview served from it — answers `404`
for it: the file names a production address, and a copy on any other host would name the wrong client. The
deploy's live gate asserts nothing about it, because until the product publishes the file the address
answers `404` and a check there would fail every deploy; the smoke run proves the behaviour against its
stub instead.

## The beacon's document

A network client of MahBot needs two things before it can reach the beacon and trust it: the address the
beacon listens on and the fingerprint of its key. This site publishes them at
`https://mahbot.com/beacon.json` — the exact path and nothing else, so `/beacon.json/` is a `404` — and the
apex answers it directly, with no redirect to `www` or to a language version. It is not linked from any
page, belongs to no language and ignores the language cookie.

The site neither generates, derives nor stores the document: the beacon's own deployment writes
`/var/lib/mahbot-peers/beacon.json` on the same machine, atomically and world-readable, and the site reads
that file and passes its bytes on exactly as they are — nothing is re-serialised, re-indented, re-encoded or
given a byte-order mark, and no newline is added or removed, because a re-serialised document would change
what the fingerprint means. The file holds a JSON object with the beacon's address — a literal IPv4 address
and port, no scheme and no path — and the fingerprint, 64 lower-case hexadecimal characters:

```json
{"address":"178.62.30.96:4433","fingerprint":"64 lower-case hexadecimal characters"}
```

Any other field is passed through untouched, and the values are not checked: an address that is not an IPv4
and port is still served, because that is the beacon's business, not this site's. The file is `0644` in a
`0755` directory the beacon's deploy account owns, so the site's service reads it as any other unprivileged
reader would: its sandbox stays as it is, with no exception and no shared account. The file is read on each
request behind an in-memory copy keyed on its modification time and size, so a new document reaches the
address on the next request — no restart and no deploy. It is small by the writer's contract and is read
whole, with no limit of this site's own. It answers `application/json` with no parameter,
`Cache-Control: public, max-age=60` and a validator over the bytes, so a repeat visit inside a minute needs
no request and a later one is confirmed with a `304` instead of the document. A client may hold a
fingerprint for up to a minute after a key rotation, which is what a minute of freshness costs. It is never
compressed and declares no `Vary`, and it carries no `Access-Control-Allow-Origin`: the network client
reads the document over its own connection, and no browser does.

A file that is missing, unreadable, or not that JSON object — an empty object, a list, a field of the wrong
type, bytes that are not UTF-8 — is no document at all, and the address answers `404` with
`Cache-Control: no-store`. There is no last-known-good copy, because a client verifying against a
fingerprint of a key that no longer exists is worse off than one that has nothing. The absence is normal
rather than an error: a machine without a beacon serves every page exactly as it does today, and the
service log gains one line when the state changes — the document appearing, its fingerprint changing, it
disappearing — not one per request. So on a host with no beacon the address answers `404` until the
beacon's own deployment first writes the file; that is the expected state, not a defect, and the deploy's
live gate asserts nothing about the address for that reason. The smoke run proves the behaviour offline,
pointing `BEACON_FILE` at a file in its working directory.

The document is never part of `dist/`, so the static build — and the preview served from it — answers `404`
for it, and this repository never holds a copy. A release built before this route existed answers `404`
too, so a rollback takes the address away; that is expected, not a regression.

## Deploy

`.github/workflows/deploy.yml` compiles `server.ts` into one self-contained Linux x86-64 binary and installs or
updates it on the droplet. It runs on every push to `main` and on manual dispatch; a manual run with **build
only** checked compiles and smoke-tests the artifact and touches nothing else.

The build pins Bun 1.4.5 and runs `bun build --compile --target=bun-linux-x64-baseline` directly — never
`bun start`, which would also start a server. The baseline target does not require AVX2, and the binary needs
no language runtime; autoloading of `.env` and `bunfig.toml` is disabled, so only the unit's environment
configures it. Every run starts the artifact on a port proven free and smoke-tests it there, so a check can
never measure a stale process: the entry answers with the page in the visitor's language, the page is one
request and arrives compressed in the coding the client asked for, its validator is confirmable, the twelve
capability pages answer and vary by encoding alone, and a page view writes no cookie while a pick in the
switcher writes one, for the session only — and a pick on a capability page lands on that page in the
language it names. The release checks run against a stub the smoke run drives: a published release changes
every page's validator so no held copy is confirmed, a failing check keeps the pages it last built and
leaves a line in the log, and a site that has never had a release still starts and serves. The document's
source is driven the same way: the address answers `404` until the stub publishes a file, then serves its
bytes exactly, picks up a change, keeps the last copy when the stub answers `404`, and logs the absence once.
The beacon's document is proven from a file in the smoke run's own directory: the address answers `404` with
`no-store` until that file is there, then serves its bytes exactly and never re-encoded, follows a rotation
without a restart, and answers `404` again once the file is removed, unreadable or not the document.

The static-site check, build and smoke always run. Server steps run only when the deployment credentials
are present: with none, the run ends green and the summary says the deploy was skipped. A partial set fails
the run and names the missing secret. `SITE_DOMAIN` is required whenever the credentials are present; with
the credentials absent it is ignored.

### Secrets and variable

| Name | Kind | Value |
| --- | --- | --- |
| `DEPLOY_HOST` | secret | `178.62.30.96` |
| `DEPLOY_USER` | secret | `root` |
| `DEPLOY_SSH_KEY` | secret | the private half of the `mahbot-landing` ed25519 key, without a passphrase |
| `DEPLOY_HOST_KEY` | secret | one `known_hosts` line for the droplet, ed25519 preferred |
| `SITE_DOMAIN` | variable | `mahbot.com` — the apex name, without `www` |

Get the host key once, outside the workflow, and store the printed line as `DEPLOY_HOST_KEY`:

```sh
ssh-keyscan -t ed25519 178.62.30.96
```

Check the printed key against the droplet before storing it — for example `ssh-keygen -lf
/etc/ssh/ssh_host_ed25519_key.pub` in the droplet's console — so the workflow pins a key you verified, not one
it discovered. The workflow accepts the line as printed (`178.62.30.96 ssh-ed25519 AAAA...`), the
`[178.62.30.96]:22 ...` form, or a bare key. If the droplet is rebuilt its host key changes: the run fails on
host-key verification, and you repeat `ssh-keyscan`, check the new key out of band and update the secret. A
missing `DEPLOY_HOST_KEY` fails the run and says so.

### The server

Ubuntu 24.04 on x86-64, reachable as `root` with that key, with 22/80/443 open and `mahbot.com` plus
`www.mahbot.com` already pointing at it. The droplet is provisioned separately; the action only prepares it to
serve the site, and it needs nothing installed by hand: the first run installs the Caddy reverse proxy from
the distribution's packages — 2.6 on Ubuntu 24.04 — and creates the unprivileged `mahbot-landing` user.

The app listens on `127.0.0.1:8794` only; the proxy is the only public listener. The service is capped at
`MemoryMax=256M`, well above the footprint of a static server, so the ceiling does not cause a restart loop.
To change the port, edit `PORT` in `/etc/mahbot-landing.env` and re-run the workflow.

Caddy obtains one certificate per hostname — one for `mahbot.com` and one for `www.mahbot.com` — stores them
in its own data directory under `/var/lib/caddy` and keeps them across deploys, so a redeploy never re-issues.
The action creates or changes no DNS records.

The site is served over HTTPS only: HTTP answers every request with a permanent redirect to the same path and
query on `https://mahbot.com`, and `www` lands on the encrypted apex too, so no visitor is ever shown an
unencrypted copy. Every encrypted answer for either name — the pages, and the redirect that sends `www` to the
apex — carries `Strict-Transport-Security: max-age=15552000`, without `includeSubDomains` and without
`preload`; no plain-HTTP answer carries it. Once a browser has seen that header it refuses plain HTTP to these
names for six months, so a certificate that later lapses becomes an outage with no fallback — which is why the
deploy is as strict as it is about certificates. The certificate is not part of the release: it lives in the
proxy's own storage and a rollback does not restore it, so a certificate problem is fixed by re-running the
deploy, not by putting an older release back. The deploy waits briefly for issuance and, if no valid
certificate exists for either name when it finishes, the deploy fails, the summary says TLS is the reason and
the run is red. The proxy keeps its configuration and its certificate storage through that failure, so a retry
re-attempts issuance instead of starting from a broken state.

### Verification and rollback

After the switch the workflow checks the public address from the runner: that HTTP redirects permanently to
HTTPS with the path and query intact, that the entry answers with the page itself and in the visitor's
language rather than with a redirect, that the page is one request — its styles and its one copy script
inside it — and arrives compressed, validated and confirmable, that each of the twelve capability pages
answers in its own language, names its own address as the canonical one, carries no script, content image or
font, varies by encoding alone and is confirmable, that the icons answer with their own types and the
vendored bytes, that HSTS is on both names over HTTPS and on neither over plain HTTP, that `www` lands on
the encrypted apex, and that the language cookie is written only by a pick in the switcher — `Secure`, and
absent from every page view. A failed check turns the run red and puts back the release that was serving
before the run; a first install that never served is removed instead. The summary names the release that is
serving after a rollback, and says plainly when a rollback could not complete and the site may be down.

A rollback restores the release, not the proxy: the Caddyfile written by the run that failed stays in place,
so HSTS and the site's own compression outlive it. That is deliberate — the proxy configuration is not part of
a release — but it means a rollback is never a way to undo a proxy change.

### First deploy

Set the four secrets and the `SITE_DOMAIN` variable, then push to `main` (or run the workflow manually with
**build only** unchecked). That is the whole procedure; the droplet is already provisioned. The first run is
green only once the certificates exist for both names, so a domain whose DNS does not resolve to the droplet
yet shows up as a red deploy that says TLS is the reason. To exercise the no-credentials path, run the
workflow in a fork without secrets: the static-site check, build and smoke run, the deploy is skipped, and
the run is green.

The local tunnel is a preview only. Run with the site's own command it answers as production does at the site's
level — language, compression, validators, cookies, icons; HSTS and the HTTPS redirect are the proxy's and no
tunnel has them. Served as plain `dist/` files its `/` is the English page and a pick records nothing. That
difference is expected.

## Content

Claims follow the product README at <https://github.com/edezhic/mahbot> but not its wording where it
overstates a fresh install: voice, spoken replies and local transcription are off by default. The media
card states what the work produces, not what it needs: it deliberately names no prerequisite for image
and video work. The page shows what the product does: where a case needs something the product has no
built-in tool for — a mailbox, a weekday-at-nine schedule, a service with no API — the agent builds the
missing piece itself, so no copy hedges about what the product supposedly cannot do. A capability the
product genuinely lacks stays off the page and is raised with the owner for a decision, never written in
as a limitation. The install commands are repeated verbatim, and the three languages must say the same
thing.

The request → result exchanges are the product's own conversation, drawn in the page: the visitor's
request on the left and MahBot's answer on the right — the inverse of the usual messaging convention,
and deliberate — in the product's ink, two fills and a monospace face from the system's own stack, with a
decorative role mark above each answer. No image, no webfont, no request. Left and right mean nothing to
a screen reader, so each bubble carries a hidden label naming who is speaking.

The owner's own wording, supplied in each language, is used verbatim and never translated, reworded or
extended: the hero — eyebrow, tagline, lede and button — the install lede, the "how it works" heading and
its two paragraphs, the four capability cards with their bodies and "learn more" links, each capability
page's title, introduction, exchanges, worked examples, integrations block and hard cases, and the page and
social titles. The four "learn more" links read alike, so each one's accessible name adds the capability it
leads to, and the visible words stay inside it. Copy lives in `src/content.ts`, one object per language, with
a `pages` record for the capability pages; styles in `src/styles.css`, inlined into every page; `src/site.ts`
renders every page from them.

The Spanish page is general European Spanish: where a word differs between Spain and Latin America, or the
choice is ambiguous, the European form is used (`ordenador`, `vídeo`), and neutral terms stay as they are.
The locale tag is `es_ES`: one Spanish version for every Spanish-speaking visitor, `/es/` with `lang="es"`,
not a regional variant.
