/** A sane polling interval in milliseconds, or `fallback` for anything else. */
export const interval = (value: string | undefined, fallback: number) => {
  const ms = Number(value);
  return ms >= 100 && ms <= 86_400_000 ? ms : fallback;
};

/** Runs `check` once at startup and then on `interval`; a check still running is skipped. */
export function poll(check: () => Promise<void>, every: number): void {
  let busy = false;
  const run = async () => {
    if (busy) return;
    busy = true;
    try {
      await check();
    } finally {
      busy = false;
    }
  };
  void run();
  setInterval(run, every);
}
