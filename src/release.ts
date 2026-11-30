import { REPOSITORY_SLUG } from "./content";

/** The newest published release, as the footer shows it: the tag itself, and its page on GitHub. */
export type Release = { version: string; url: string };

/** GitHub's newest-release endpoint skips drafts and prereleases: exactly what the footer names. */
const API =
  process.env.RELEASE_API || `https://api.github.com/repos/${REPOSITORY_SLUG}/releases/latest`;

/**
 * A handful of requests an hour whatever the traffic. Anything that is not a sane interval falls
 * back to five minutes; the smoke test shortens it to watch a change arrive.
 */
const configuredInterval = Number(process.env.RELEASE_INTERVAL_MS);
const INTERVAL =
  configuredInterval >= 100 && configuredInterval <= 86_400_000
    ? configuredInterval
    : 5 * 60_000;

/** The newest release GitHub names; a throw says why it could not. */
async function latest(): Promise<Release> {
  const response = await fetch(API, {
    headers: { Accept: "application/vnd.github+json", "User-Agent": "mahbot-landing" },
    // A hung request must not hold the next check back for good.
    signal: AbortSignal.timeout(10_000),
  });
  if (!response.ok) throw new Error(`GitHub answered ${response.status}`);
  const { tag_name: version, html_url: url } = await response.json();

  // Only a tag and a page of the product's releases are shown, and a tag is a short token: a title
  // used as one would put a sentence in every footer and eat the page's byte budget.
  if (typeof version !== "string" || !version || version.length > 24) {
    throw new Error(`the release carries no tag: ${version}`);
  }
  const releases = `https://github.com/${REPOSITORY_SLUG}/releases/`;
  if (typeof url !== "string" || !url.startsWith(releases)) {
    throw new Error(`the release names no page on GitHub: ${url}`);
  }
  return { version, url };
}

/**
 * Follows the newest release for as long as the site runs: once soon after it starts serving, then
 * every five minutes. `onChange` runs only when the tag changes, so nothing is rebuilt and no
 * validator churns while the release stands still. A failed check keeps the last version the site
 * saw and leaves a line in the service log.
 */
export function watchRelease(onChange: (release: Release) => void): void {
  let seen = "";
  let busy = false;
  const check = async () => {
    if (busy) return;
    busy = true;
    try {
      const release = await latest();
      if (release.version === seen) return;
      // The version is remembered once the site has taken it, so a rebuild that throws is retried.
      onChange(release);
      seen = release.version;
      console.log(`release ${release.version}`);
    } catch (error) {
      console.error(`release check failed: ${error instanceof Error ? error.message : error}`);
    } finally {
      busy = false;
    }
  };
  void check();
  setInterval(check, INTERVAL);
}
