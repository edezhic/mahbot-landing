import { LANGS, type Lang } from "./src/content";
import { renderPage, styles } from "./src/site";

const DEFAULT_PORT = 8794;
const configuredPort = Number(process.env.PORT);
const PORT = Number.isInteger(configuredPort) && configuredPort > 0 ? configuredPort : DEFAULT_PORT;
const HOST = process.env.HOST ?? "127.0.0.1";

const isLang = (value: string): value is Lang => (LANGS as readonly string[]).includes(value);

/** The language the visitor chose on an earlier visit. */
function rememberedLang(cookie: string | null): Lang | null {
  if (!cookie) return null;
  for (const part of cookie.split(";")) {
    const [name, value] = part.trim().split("=");
    if (name === "lang" && value && isLang(value)) return value;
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

const pages = Object.fromEntries(LANGS.map((lang) => [lang, renderPage(lang)])) as Record<Lang, string>;

function page(lang: Lang): Response {
  return new Response(pages[lang], {
    headers: {
      "Content-Type": "text/html; charset=utf-8",
      "Content-Language": lang,
      "Cache-Control": "private, no-cache",
      // The remembered choice: a functional cookie holding nothing but the language code.
      "Set-Cookie": `lang=${lang}; Path=/; Max-Age=31536000; SameSite=Lax; HttpOnly`,
      "X-Content-Type-Options": "nosniff",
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
    const path = new URL(request.url).pathname;

    if (path === "/") {
      const lang =
        rememberedLang(request.headers.get("cookie")) ??
        preferredLang(request.headers.get("accept-language")) ??
        "en";
      return new Response(null, {
        status: 302,
        headers: {
          Location: `/${lang}/`,
          "Cache-Control": "no-store",
          Vary: "Cookie, Accept-Language",
        },
      });
    }

    const segment = path.slice(1).replace(/\/$/, "");
    if (isLang(segment)) return page(segment);

    if (path === "/styles.css") return asset(styles, "text/css; charset=utf-8");

    return new Response("Not found\n", {
      status: 404,
      headers: { "Content-Type": "text/plain; charset=utf-8" },
    });
  },
});

console.log(`MahBot landing on http://${HOST}:${server.port}/`);
