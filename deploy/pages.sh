# The twelve capability addresses, listed here rather than read from the build: a page the build
# forgets, or serves at the wrong address, must fail the check. Sourced by dist.sh, smoke.sh and
# verify.sh. Each entry is "<language>/<slug>"; the canonical address is "/<entry>/".
pages=(
  en/automations ru/automations es/automations
  en/software ru/software es/software
  en/documents ru/documents es/documents
  en/media ru/media es/media
)
