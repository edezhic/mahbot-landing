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

## Deploy

`.github/workflows/deploy.yml` compiles `server.ts` into one self-contained Linux x86-64 binary and installs or
updates it on the droplet. It runs on every push to `main` and on manual dispatch; a manual run with **build
only** checked compiles and smoke-tests the artifact and touches nothing else.

The build pins Bun 1.4.5 and runs `bun build --compile --target=bun-linux-x64-baseline` directly — never
`bun start`, which would also start a server. The baseline target does not require AVX2, and the binary needs
no language runtime; autoloading of `.env` and `bunfig.toml` is disabled, so only the unit's environment
configures it. Every run smoke-tests `/en/`, `/ru/` and `/es/` from the compiled artifact.

Build and smoke always run. Server steps run only when the deployment credentials are present: with none, the
run ends green and the summary says the deploy was skipped. A partial set fails the run and names the missing
secret. `SITE_DOMAIN` is required whenever the credentials are present; with the credentials absent it is
ignored.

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
serve the site, and it needs nothing installed by hand. The first run installs the Caddy reverse proxy and its
package dependencies, creates the unprivileged `mahbot-landing` user, and writes:

- `/opt/mahbot-landing/releases/<commit>/mahbot-landing` — the binary. At most two releases are kept;
  `current` and `previous` are symlinks switched atomically, so a missing or half-written artifact is never
  served.
- `/etc/systemd/system/mahbot-landing.service` — enabled at boot, `Restart=always`, `MemoryMax=256M`,
  `TasksMax=64`, `NoNewPrivileges`, `ProtectSystem=strict`, `ProtectHome`, `PrivateTmp`. The app is a small
  static server, so the ceiling sits well above its footprint and does not cause a restart loop.
- `/etc/mahbot-landing.env` — `PORT=8794` and `HOST=127.0.0.1`, written once and never overwritten.
- `/etc/caddy/Caddyfile` — the site and the `www` redirect, owned by the workflow.

The app listens on `127.0.0.1:8794` only; the proxy is the only public listener. To change the port, edit
`PORT` in `/etc/mahbot-landing.env` and re-run the workflow, which restarts the service and repoints the proxy.

Caddy obtains one certificate covering the apex and `www`, stores it in its own data directory under
`/var/lib/caddy` and keeps it across deploys, so a redeploy never re-issues. HTTP serves the page directly
instead of redirecting, so it works whether or not a certificate exists; `www` redirects to the apex over the
scheme the request used. The action creates or changes no DNS records. If issuance has not succeeded when the run ends,
the deploy is still green, the summary says TLS is pending and why, and the next run retries.

### Verification and rollback

After the switch the workflow verifies from the runner, not from the droplet, with `curl --resolve` pinning
the droplet's address, so a stale resolver cannot turn a working deploy red. It follows `/` to the language
page and checks the `MahBot` wordmark and the `lang` attribute on `/en/`, `/ru/` and `/es/`, so a proxy
placeholder cannot pass. A failed verification restores the previous release and turns the run red; if there
is no distinct previous release, the artifact that was already serving is left in place. A first install that
never served is torn down — the service disabled and the proxy site removed — and the run says what failed.

Deploys are serialised by a `deploy-production` concurrency group and a stale-commit guard: two pushes never
interleave, and an older run never deploys after a newer one. A build-only run never joins that queue.
Re-running the deploy for the head commit converges the machine without accumulating releases, units or proxy
sites; a re-run of an older commit is skipped.

### First deploy

Set the four secrets and the `SITE_DOMAIN` variable, then push to `main` (or run the workflow manually with
**build only** unchecked). That is the whole procedure; the droplet is already provisioned. To exercise the
no-credentials path, run the workflow in a fork without secrets: build and smoke run, the deploy is skipped,
and the run is green.

The local tunnel is a preview only: it serves `dist/` as static files, so its `/` is the English page, while
production `/` redirects to the visitor's language. That difference is expected.

## Content

Claims follow the product README at <https://github.com/edezhic/mahbot> but not its wording where it
overstates a fresh install: voice, spoken replies and local transcription are off by default, the
document tool writes into its own output folder, and rendering a page is the rasterizer's job rather
than a document operation. The install commands and links are repeated verbatim, and the three
languages must say the same thing. Copy lives in `src/content.ts`, one object per language; styles in
`src/styles.css`; `src/site.ts` renders every page from them.
