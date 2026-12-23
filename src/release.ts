import { REPOSITORY_SLUG } from "./content";
import { interval, poll } from "./poll";

/** The newest published release, as the page shows it: the tag itself, and its page on GitHub. */
export type Release = { version: string; url: string };

/** GitHub's newest-release endpoint skips drafts and prereleases: exactly what the site names. */
const API =
  process.env.RELEASE_API || `https://api.github.com/repos/${REPOSITORY_SLUG}/releases/latest`;

const INTERVAL = interval(process.env.RELEASE_INTERVAL_MS, 5 * 60_000);

/** The newest release GitHub names; a throw says why it could not. */
async function latest(): Promise<Release> {
  const response = await fetch(API, {
    headers: { Accept: "application/vnd.github+json", "User-Agent": "mahbot-landing" },
    // A hung request must not hold the next check back for good.
    signal: AbortSignal.timeout(10_000),
  });
  if (!response.ok) throw new Error(`GitHub answered ${response.status}`);
  const { tag_name: version, html_url: url } = await response.json();

  // A tag is a short token: a title used as one would put a sentence on every page.
  if (typeof version !== "string" || !version || version.length > 24) {
    throw new Error(`the release's tag is unusable: ${version}`);
  }
  const releases = `https://github.com/${REPOSITORY_SLUG}/releases/`;
  if (typeof url !== "string" || !url.startsWith(releases)) {
    throw new Error(`the release names no page on GitHub: ${url}`);
  }
  return { version, url };
}

/**
 * Follows the newest release for as long as the site runs. `onChange` runs only when the tag
 * changes, so nothing is rebuilt and no validator churns while the release stands still.
 */
export function watchRelease(onChange: (release: Release) => void): void {
  let seen = "";
  poll(async () => {
    try {
      const release = await latest();
      if (release.version === seen) return;
      // The version is remembered once the site has taken it, so a rebuild that throws is retried.
      onChange(release);
      seen = release.version;
      console.log(`release ${release.version}`);
    } catch (error) {
      console.error(`release check failed: ${error instanceof Error ? error.message : error}`);
    }
  }, INTERVAL);
}
