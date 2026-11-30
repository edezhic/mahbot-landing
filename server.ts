import { LANGS, type Lang } from "./src/content";
import { INSTALLS, renderPage, styles, type Install } from "./src/site";

const DEFAULT_PORT = 8794;
const configuredPort = Number(process.env.PORT);
const PORT = Number.isInteger(configuredPort) && configuredPort > 0 ? configuredPort : DEFAULT_PORT;
const HOST = process.env.HOST ?? "127.0.0.1";

/** Phones, tablets, consoles and TVs: some carry a desktop's tokens (an iPad has "Mac OS X", Android has "Linux"). */
const NOT_A_COMPUTER =
  /android|iphone|ipad|ipod|mobile|tablet|kindle|silk|windows phone|xbox|smart-?tv|tizen|web[0o]s|hpwos|crkey|appletv/i;

/** Robots and command-line clients: they ask for every page and can install nothing. */
const ROBOT = /bot|crawler|spider|slurp|headless|lighthouse|curl|wget|python|go-http-client|java\/|okhttp|axios|node-fetch|undici/i;

/**
 * The install command that fits the visitor. Only a desktop system is a confident answer; everyone
 * else gets both commands, because a wrong guess hides the one the visitor needs.
 */
function installFor(userAgent: string | null): Install {
  if (!userAgent || ROBOT.test(userAgent) || NOT_A_COMPUTER.test(userAgent)) return "both";
  if (/\bwindows\b/i.test(userAgent)) return "windows";
  if (/\bmacintosh\b|\bmac os x\b|\blinux\b/i.test(userAgent)) return "unix";
  return "both";
}

const isLang = (value: string): value is Lang => (LANGS as readonly string[]).includes(value);

/**
 * The pick made in the language switcher. The name is new on purpose: the year-long `lang` cookie
 * that earlier versions wrote on every page view is never read, so it stops counting as a choice.
 */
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

/** RFC 4647 lookup over the browser's preferences: exact tag first, then the primary subtag. */
function preferredLang(header: string | null): Lang | null {
  if (!header) return null;
  const ranked = header
    .split(",")
    .map((part) => {
      const [tag, ...params] = part.trim().split(";");
      const weight = params
        .map((param) => param.trim().toLowerCase())
        .find((param) => param.startsWith("q="));
      return { tag: tag.trim().toLowerCase(), q: weight ? Number(weight.slice(2)) : 1 };
    })
    .filter(({ tag, q }) => tag !== "" && Number.isFinite(q) && q > 0)
    .sort((a, b) => b.q - a.q);

  for (const { tag } of ranked) {
    if (tag === "*") continue;
    const match = LANGS.find((lang) => lang === tag || lang === tag.split("-")[0]);
    if (match) return match;
  }
  return null;
}

const pages = Object.fromEntries(
  LANGS.map((lang) => [
    lang,
    Object.fromEntries(INSTALLS.map((install) => [install, renderPage(lang, install)])),
  ]),
) as Record<Lang, Record<Install, string>>;

/** A language page. Nothing is written here: only a pick in the switcher sets the cookie. */
function page(lang: Lang, install: Install): Response {
  return new Response(pages[lang][install], {
    headers: {
      "Content-Type": "text/html; charset=utf-8",
      "Content-Language": lang,
      "Cache-Control": "private, no-cache",
      // The install block depends on the client, so a cache must never reuse one variant for another.
      Vary: "User-Agent",
      "X-Content-Type-Options": "nosniff",
    },
  });
}

/**
 * The one response that writes the cookie: a pick in the switcher. It lands on the chosen language's
 * page, and the cookie has no expiry of its own — no Max-Age, no Expires.
 */
function pick(lang: Lang): Response {
  return new Response(null, {
    status: 302,
    headers: {
      Location: `/${lang}/`,
      "Set-Cookie": `${CHOICE_COOKIE}=${lang}; Path=/; Secure; HttpOnly; SameSite=Lax`,
      // A cached reply would skip the cookie on a repeat pick.
      "Cache-Control": "no-store",
    },
  });
}

/** The entry address: the pick, then the browser's own preferences, then English. */
function entry(request: Request): Response {
  const lang =
    chosenLang(request.headers.get("cookie")) ??
    preferredLang(request.headers.get("accept-language")) ??
    "en";
  return new Response(null, {
    status: 302,
    headers: {
      Location: `/${lang}/`,
      "Cache-Control": "no-store",
      // The answer depends on the cookie and on the browser's preferences, so no cache may reuse it.
      Vary: "Cookie, Accept-Language",
    },
  });
}

function asset(body: string, type: string): Response {
  return new Response(body, {
    headers: {
      "Content-Type": type,
      // No-cache like the pages, so a deploy never pairs fresh HTML with a stale stylesheet.
      "Cache-Control": "no-cache",
      "X-Content-Type-Options": "nosniff",
    },
  });
}

const server = Bun.serve({
  port: PORT,
  hostname: HOST,
  fetch(request) {
    const url = new URL(request.url);
    const { pathname } = url;
    const segment = pathname.slice(1).replace(/\/$/, "");
    const atEntry = pathname === "/";
    const picked = url.searchParams.get("lang");

    // A pick in the switcher is the only thing that writes the cookie, and its link is the page's own
    // address marked with the language it names: /{lang}/?lang={lang}. Nothing else records anything.
    if (request.method === "GET" && picked === segment && isLang(picked)) return pick(picked);

    if (atEntry) return entry(request);
    if (isLang(segment)) return page(segment, installFor(request.headers.get("user-agent")));

    if (pathname === "/styles.css") return asset(styles, "text/css; charset=utf-8");

    return new Response("Not found\n", {
      status: 404,
      headers: { "Content-Type": "text/plain; charset=utf-8" },
    });
  },
});

console.log(`MahBot landing on http://${HOST}:${server.port}/`);
