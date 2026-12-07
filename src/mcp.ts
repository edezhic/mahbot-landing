import { REPOSITORY_SLUG } from "./content";

/**
 * The MCP OAuth client document is the product's file, not this site's: the site keeps a copy of the
 * bytes and passes them on untouched, because the document names its own client by address.
 */
const SOURCE =
  process.env.MCP_CLIENT_URL ||
  `https://raw.githubusercontent.com/${REPOSITORY_SLUG}/main/mcp-client.json`;

/**
 * The file host caches the file for five minutes on top of this refresh, so a change reaches the
 * address within about eight. Anything that is not a sane interval falls back to three minutes; the
 * smoke test shortens it to watch a change arrive.
 */
const configuredInterval = Number(process.env.MCP_CLIENT_INTERVAL_MS);
const INTERVAL =
  configuredInterval >= 100 && configuredInterval <= 86_400_000
    ? configuredInterval
    : 3 * 60_000;

/** The document as the repository holds it; a throw says why it could not be had. */
async function latest(): Promise<Uint8Array> {
  const response = await fetch(SOURCE, {
    headers: { "User-Agent": "mahbot-landing" },
    // A hung request must not hold the next check back for good.
    signal: AbortSignal.timeout(10_000),
  });
  if (!response.ok) throw new Error(`the file host answered ${response.status}`);
  const body = new Uint8Array(await response.arrayBuffer());
  // Whatever the product publishes is served; only nothing at all is not a document.
  if (body.length === 0) throw new Error("the document is empty");
  return body;
}

const same = (a: Uint8Array, b: Uint8Array) =>
  a.length === b.length && a.every((byte, index) => byte === b[index]);

/**
 * Follows the document for as long as the site runs: once soon after it starts serving, then every
 * few minutes. `onChange` runs only when the bytes change, so the address's validator stands still
 * while the document does. A failed fetch — unreachable, a 404, an empty body — keeps the last copy
 * and is logged when the failure begins rather than on every attempt: a file the product has not
 * published yet must not fill the log.
 */
export function watchClientDocument(onChange: (body: Uint8Array) => void): void {
  let served: Uint8Array | null = null;
  let failing = false;
  let busy = false;
  const check = async () => {
    if (busy) return;
    busy = true;
    try {
      const body = await latest();
      const changed = served === null || !same(served, body);
      const recovered = failing;
      failing = false;
      if (!changed && !recovered) return;
      // The bytes are remembered once the site has taken them, so a callback that throws is retried.
      if (changed) onChange(body);
      served = body;
      console.log(`mcp-client.json ${body.length} bytes`);
    } catch (error) {
      if (failing) return;
      failing = true;
      console.error(`mcp-client.json unavailable: ${error instanceof Error ? error.message : error}`);
    } finally {
      busy = false;
    }
  };
  void check();
  setInterval(check, INTERVAL);
}
