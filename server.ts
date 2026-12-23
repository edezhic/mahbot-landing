import { createHash } from "node:crypto";
import { brotliCompressSync, constants, gzipSync } from "node:zlib";
import faviconIco from "./assets/mb-icon.ico" with { type: "file" };
import tabIcon from "./assets/favicon-32.png" with { type: "file" };
import appleTouchIcon from "./assets/apple-touch-icon.png" with { type: "file" };
import { readBeacon } from "./src/beacon";
import { LANGS, PAGES, type Lang, type Page } from "./src/content";
import { watchClientDocument } from "./src/mcp";
import { watchRelease, type Release } from "./src/release";
import { renderCapability, renderPage, type Install } from "./src/site";

const DEFAULT_PORT = 8794;
const configuredPort = Number(process.env.PORT?.trim() || Number.NaN);
/** `PORT=0` asks the operating system for a free port; the startup line reports the one it bound. */
const PORT = Number.isInteger(configuredPort) && configuredPort >= 0 ? configuredPort : DEFAULT_PORT;
const HOST = process.env.HOST ?? "127.0.0.1";

/** Phones, tablets, consoles and TVs: some carry a desktop's tokens (an iPad has "Mac OS X", Android has "Linux"). */
const NOT_A_COMPUTER =
  /android|iphone|ipad|ipod|mobile|tablet|kindle|silk|windows phone|xbox|smart-?tv|tizen|web[0o]s|hpwos|crkey|appletv/i;

/** Robots and command-line clients: they ask for every page and can install nothing. */
const ROBOT = /bot|crawler|spider|slurp|headless|lighthouse|curl|wget|python|go-http-client|java\/|okhttp|axios|node-fetch|undici/i;

/**
 * The install command that fits the visitor. Only a desktop system is a confident answer; everyone
 * else gets both, because a wrong guess hides the one the visitor needs.
 */
function installFor(userAgent: string | null): Install {
  if (!userAgent || ROBOT.test(userAgent) || NOT_A_COMPUTER.test(userAgent)) return "both";
  if (/\bwindows\b/i.test(userAgent)) return "windows";
  if (/\bmacintosh\b|\bmac os x\b|\blinux\b/i.test(userAgent)) return "unix";
  return "both";
}

const isLang = (value: string): value is Lang => (LANGS as readonly string[]).includes(value);
const isPage = (value: string): value is Page => (PAGES as readonly string[]).includes(value);

/** The preference written by a pick in the switcher; page views never set it. */
const CHOICE_COOKIE = "lang-choice";

/** The language the visitor picked in the switcher, while the browser still holds that pick. */
function chosenLang(cookie: string | null): Lang | null {
  if (!cookie) return null;
  for (const part of cookie.split(";")) {
    const [name, value] = part.trim().split("=");
    if (name === CHOICE_COOKIE && value && isLang(value)) return value;
  }
  return null;
}

/**
 * A weighted list header — `Accept-Language`, `Accept-Encoding` — as name/weight pairs, best first.
 * Names are case-insensitive and may carry whitespace before their parameters; `q` defaults to 1.
 */
function weighted(header: string | null): { name: string; q: number }[] {
  if (!header) return [];
  return header
    .split(",")
    .flatMap((part) => {
      const [token, ...params] = part.split(";");
      const name = token.trim().toLowerCase();
      if (!name) return [];
      const weight = params.map((param) => param.trim().toLowerCase()).find((param) => param.startsWith("q="));
      const q = weight ? Number(weight.slice(2)) : 1;
      return [{ name, q: Number.isFinite(q) ? q : 0 }];
    })
    .sort((a, b) => b.q - a.q);
}

/** The browser's first supported primary subtag in its preference order, skipping q<=0 and `*`. */
function preferredLang(header: string | null): Lang | null {
  for (const { name, q } of weighted(header)) {
    if (q <= 0 || name === "*") continue;
    const match = LANGS.find((lang) => lang === name.split("-")[0]);
    if (match) return match;
  }
  return null;
}

/** What the site can send: Brotli first, gzip for clients without it, the page itself for the rest. */
type Encoding = "br" | "gzip" | "identity";

type Variant = { body: Uint8Array; etag: string };

/** A short digest of the exact bytes: the validator changes whenever one byte of the page does. */
const digest = (body: Uint8Array) =>
  createHash("sha256").update(body).digest("base64url").slice(0, 12);

/**
 * One page in its three encodings: the bytes and the validator that names them. The validator carries
 * the page's identity and the encoding, so no cache can pair one body with another's description.
 */
function variants(html: string, tag: string): Record<Encoding, Variant> {
  const variant = (encoding: Encoding, body: Uint8Array): Variant => ({
    body,
    etag: `"${tag}-${encoding}-${digest(body)}"`,
  });
  return {
    br: variant("br", brotliCompressSync(html, { params: { [constants.BROTLI_PARAM_QUALITY]: 11 } })),
    gzip: variant("gzip", gzipSync(html, { level: 9 })),
    identity: variant("identity", Buffer.from(html)),
  };
}

/** Everything the site serves as a page, keyed the way a request looks it up. */
type Site = {
  pages: Map<Lang, Record<Install, Record<Encoding, Variant>>>;
  capabilities: Map<string, Record<Encoding, Variant>>;
};

/**
 * The whole site rendered and compressed once: doing that per request would cost more than the
 * transfer it saves. A new release changes every page, so the site is rebuilt and swapped in one
 * assignment, and no request sees a half-built one.
 */
function build(release: Release | null): Site {
  const pages = new Map<Lang, Record<Install, Record<Encoding, Variant>>>();
  const capabilities = new Map<string, Record<Encoding, Variant>>();
  for (const lang of LANGS) {
    pages.set(lang, {
      unix: variants(renderPage(lang, "unix", release), `${lang}-unix`),
      windows: variants(renderPage(lang, "windows", release), `${lang}-windows`),
      both: variants(renderPage(lang, "both", release), `${lang}-both`),
    });
    for (const page of PAGES) {
      capabilities.set(
        `${lang}/${page}`,
        variants(renderCapability(lang, page, release), `${lang}-${page}`),
      );
    }
  }
  return { pages, capabilities };
}

/** Until the first check answers, the pages name no release; every check that changes one rebuilds. */
let site = build(null);

/**
 * The icons are embedded in the binary, which is all the droplet receives. They are separate files,
 * not part of any page, and no release changes them.
 */
const ICON_CACHE = "public, max-age=86400";
const icons: Record<string, { body: Uint8Array; type: string }> = {
  "/favicon.ico": { body: await Bun.file(faviconIco).bytes(), type: "image/vnd.microsoft.icon" },
  "/favicon-32.png": { body: await Bun.file(tabIcon).bytes(), type: "image/png" },
  "/apple-touch-icon.png": { body: await Bun.file(appleTouchIcon).bytes(), type: "image/png" },
};

/** Brotli, then gzip, then no encoding at all: the cheapest coding the client says it accepts. */
function negotiate(header: string | null): Encoding {
  const accepted = new Map(weighted(header).map(({ name, q }) => [name, q]));
  // `*` covers every coding the header does not name.
  const any = accepted.get("*") ?? 0;
  if ((accepted.get("br") ?? any) > 0) return "br";
  if ((accepted.get("gzip") ?? any) > 0) return "gzip";
  return "identity";
}

/**
 * The visitor's own copy of this exact variant is still current: confirm it instead of resending it.
 * The comparison is the weak one of RFC 9110, and `*` matches anything.
 */
function unchanged(request: Request, etag: string): boolean {
  const header = request.headers.get("if-none-match");
  if (header === null) return false;
  const bare = (candidate: string) => candidate.trim().replace(/^W\//, "");
  return header.split(",").some((candidate) => {
    const value = candidate.trim();
    return value === "*" || bare(value) === bare(etag);
  });
}

/** The stored bytes with the headers that describe them; a matching validator gets an empty 304. */
function respond(body: Uint8Array, headers: Record<string, string>, request: Request): Response {
  if (unchanged(request, headers.ETag)) return new Response(null, { status: 304, headers });
  return new Response(body, { headers });
}

/** A language address is stable, so a short freshness window makes a repeat visit cost no request. */
const PAGE_CACHE = "private, max-age=60, must-revalidate";
/** The install command follows the client, so a cache must never reuse one variant for another. */
const PAGE_VARY = "Accept-Encoding, User-Agent";
/** A capability page is the same for every visitor: only the coding it travels in varies. */
const CAPABILITY_VARY = "Accept-Encoding";

/** The entry address is chosen per visitor, so it is confirmed on every visit instead of being reused. */
const ENTRY_CACHE = "private, no-cache";
/** At the entry the stored pick and the browser's preference decide the language too. */
const ENTRY_VARY = "Accept-Encoding, User-Agent, Accept-Language, Cookie";

/** The document changes only when the client's identity does, so minutes of freshness cost nothing. */
const DOCUMENT_CACHE = "public, max-age=120";

/** The beacon's key can rotate, so a client may hold its fingerprint for a minute and no longer. */
const BEACON_CACHE = "public, max-age=60";

/** The document as last fetched successfully; null until the first fetch succeeds. */
let clientDocument: Variant | null = null;

/**
 * A document that is not a page: its bytes as stored, a validator over them and no encoding — a
 * reader compares the document's own bytes, so they are never re-encoded.
 */
function sendDocument(body: Uint8Array, etag: string, cache: string, request: Request): Response {
  return respond(
    body,
    {
      "Content-Type": "application/json",
      ETag: etag,
      "Cache-Control": cache,
      "X-Content-Type-Options": "nosniff",
    },
    request,
  );
}

/** Nothing at this address, and whether a cache may keep that answer. */
function notFound(cache?: string): Response {
  const headers: Record<string, string> = { "Content-Type": "text/plain; charset=utf-8" };
  if (cache) headers["Cache-Control"] = cache;
  return new Response("Not found\n", { status: 404, headers });
}

/**
 * A page, served the same at the entry address and at its own: the bytes and the validator are one,
 * so the two addresses cannot drift apart. Only what describes the choice differs.
 */
function send(
  variant: Record<Encoding, Variant>,
  lang: Lang,
  cache: string,
  vary: string,
  request: Request,
): Response {
  const encoding = negotiate(request.headers.get("accept-encoding"));
  const { body, etag } = variant[encoding];
  const headers: Record<string, string> = {
    "Content-Type": "text/html; charset=utf-8",
    "Content-Language": lang,
    ETag: etag,
    "Cache-Control": cache,
    Vary: vary,
    "X-Content-Type-Options": "nosniff",
  };
  if (encoding !== "identity") headers["Content-Encoding"] = encoding;
  return respond(body, headers, request);
}

/**
 * The one response that writes the cookie: a pick in the switcher lands on the page it was made on,
 * and the cookie has no expiry of its own.
 */
function pick(lang: Lang, page: Page | null): Response {
  return new Response(null, {
    status: 302,
    headers: {
      Location: page ? `/${lang}/${page}/` : `/${lang}/`,
      "Set-Cookie": `${CHOICE_COOKIE}=${lang}; Path=/; Secure; HttpOnly; SameSite=Lax`,
      // A cached reply would skip the cookie on a repeat pick.
      "Cache-Control": "no-store",
    },
  });
}

/** The entry address: the pick, then the browser's own preferences, then English. */
function entryLang(request: Request): Lang {
  return (
    chosenLang(request.headers.get("cookie")) ??
    preferredLang(request.headers.get("accept-language")) ??
    "en"
  );
}

const server = Bun.serve({
  port: PORT,
  hostname: HOST,
  fetch(request) {
    // A page is retrieved, never submitted: nothing here takes state, so other methods are refused.
    if (request.method !== "GET" && request.method !== "HEAD") {
      return new Response("Method not allowed\n", {
        status: 405,
        headers: { "Content-Type": "text/plain; charset=utf-8", Allow: "GET, HEAD" },
      });
    }

    const url = new URL(request.url);
    const { pathname } = url;

    // The entry serves the page itself, in the language the visitor would otherwise be sent to.
    if (pathname === "/") {
      const lang = entryLang(request);
      const install = installFor(request.headers.get("user-agent"));
      return send(site.pages.get(lang)![install], lang, ENTRY_CACHE, ENTRY_VARY, request);
    }

    // Every other address is a language, optionally with a capability page under it. One trailing
    // slash is allowed and nothing else, so both forms answer the same and every other shape is a 404.
    const segments = pathname.split("/").slice(1);
    if (segments[segments.length - 1] === "") segments.pop();
    const lang = isLang(segments[0]) ? segments[0] : null;
    const page = segments.length === 2 && isPage(segments[1]) ? segments[1] : null;
    const found = !lang
      ? undefined
      : page
        ? site.capabilities.get(`${lang}/${page}`)
        : segments.length === 1
          ? site.pages.get(lang)![installFor(request.headers.get("user-agent"))]
          : undefined;

    // A pick in the switcher is the only thing that writes the cookie: its link is the page's own
    // address marked with the language it names. A marker naming another language moves nobody.
    if (request.method === "GET" && lang && found && url.searchParams.get("lang") === lang) {
      return pick(lang, page);
    }
    if (lang && found) {
      return send(found, lang, PAGE_CACHE, page ? CAPABILITY_VARY : PAGE_VARY, request);
    }

    // The MCP OAuth client document: the product's own file, passed on exactly as the repository
    // holds it because it names its own client by address.
    if (pathname === "/mcp-client.json") {
      // Before the first fetch succeeds the address is not there, and that 404 must not be cached:
      // the moment the document appears, a client asking for it must see it.
      if (!clientDocument) return notFound("no-cache");
      return sendDocument(clientDocument.body, clientDocument.etag, DOCUMENT_CACHE, request);
    }

    // The network beacon's address and key fingerprint, written by the beacon's own deployment to a
    // file on this machine. Like the client document it is passed on as the file holds it.
    if (pathname === "/beacon.json") {
      const body = readBeacon();
      // A missing, unreadable or unusable file is no document: the answer must not be stored.
      if (!body) return notFound("no-store");
      return sendDocument(body, `"beacon-${digest(body)}"`, BEACON_CACHE, request);
    }

    // The icons are separate files the browser fetches for its own chrome, never part of the page.
    const icon = icons[pathname];
    if (icon) {
      return new Response(icon.body, {
        headers: {
          "Content-Type": icon.type,
          "Cache-Control": ICON_CACHE,
          "X-Content-Type-Options": "nosniff",
        },
      });
    }

    return notFound();
  },
});

console.log(`MahBot landing on http://${HOST}:${server.port}/`);

// The socket is listening before the first check starts, so startup never waits for GitHub.
watchRelease((release) => {
  site = build(release);
});

// The document follows the product on its own; a failed fetch leaves the last copy in place.
watchClientDocument((body) => {
  clientDocument = { body, etag: `"mcp-${digest(body)}"` };
});
