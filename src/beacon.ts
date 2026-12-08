import { readFileSync, statSync, type Stats } from "node:fs";

/**
 * The network beacon's document — the address it listens on and the fingerprint of its key — is
 * written by the beacon's own deployment to a file on the machine, not by this site. The site only
 * reads it and passes the bytes on untouched: a re-serialised document would change what the
 * fingerprint means. Until that deployment writes it, the address is simply not there.
 */
const FILE = process.env.BEACON_FILE || "/var/lib/mahbot-peers/beacon.json";

/** The bytes last read and the file they came from: a stat is enough to know they are still current. */
let cached: { modified: number; size: number; body: Uint8Array } | null = null;

/** The fingerprint last served — `undefined` before the first read — so a change is logged once. */
let state: string | null | undefined;

const reason = (error: unknown) => (error instanceof Error ? error.message : String(error));

/** The fingerprint as a log line can carry it: one printable line, whatever the writer wrote. */
const printable = (value: string) => value.replace(/[^\x20-\x7e]/g, "");

/**
 * Nothing to serve, and why: logged only when the answer changes, so a machine without a beacon
 * leaves one line rather than one per request. The cached bytes go with it — a copy must not outlive
 * the file it was read from.
 */
function absent(why: string): null {
  cached = null;
  if (state !== null) {
    state = null;
    console.log(`beacon.json absent: ${why}`);
  }
  return null;
}

/**
 * The fingerprint the file names, or null when the bytes are not the document the beacon writes: a
 * JSON object carrying an address and a fingerprint as strings. What the values say is the beacon's
 * business — an address that is not an IPv4 and port is still passed on.
 */
function fingerprintOf(body: Uint8Array): string | null {
  let parsed: unknown;
  try {
    // A fatal decoder refuses invalid UTF-8 rather than replacing it: mangled bytes are not a document.
    parsed = JSON.parse(new TextDecoder("utf-8", { fatal: true }).decode(body));
  } catch {
    return null;
  }
  if (typeof parsed !== "object" || parsed === null || Array.isArray(parsed)) return null;
  const { address, fingerprint } = parsed as Record<string, unknown>;
  return typeof address === "string" && typeof fingerprint === "string" ? fingerprint : null;
}

/**
 * The document as the file holds it, read again whenever the file changes — so the beacon's next
 * deployment reaches the address without a restart here — and answered from the last read while the
 * file's modification time and size are unchanged. The read is synchronous, like the rest of the
 * request handler: a small file, and only when it changed. A file that is missing, unreadable or not
 * the document is no document at all: there is no last-known-good copy, because a stale fingerprint
 * is worse than none.
 */
export function readBeacon(): Uint8Array | null {
  let stats: Stats;
  try {
    stats = statSync(FILE);
  } catch (error) {
    return absent(reason(error));
  }
  if (cached && cached.modified === stats.mtimeMs && cached.size === stats.size) return cached.body;
  cached = null;
  let body: Uint8Array;
  try {
    body = readFileSync(FILE);
  } catch (error) {
    return absent(reason(error));
  }
  const fingerprint = fingerprintOf(body);
  if (fingerprint === null) return absent("not a JSON object with an address and a fingerprint");
  cached = { modified: stats.mtimeMs, size: stats.size, body };
  if (fingerprint !== state) {
    console.log(`beacon.json ${state ? "fingerprint changed" : "published"}: ${printable(fingerprint)}`);
    state = fingerprint;
  }
  return body;
}
