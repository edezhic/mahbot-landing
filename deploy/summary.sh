#!/usr/bin/env bash
# Writes the job summary from what the steps actually reported.
# Usage: summary.sh build|deploy
set -euo pipefail

mode=${1:?usage: summary.sh build|deploy}
site=${SITE_DOMAIN:-the site}

build_summary() {
  echo "## Build"
  echo
  case ${DIST:-} in
    success) echo "- The static site built, and its pages and icons answered from plain files." ;;
    failure) echo "- **The static-site check failed.** See the step log." ;;
    *) echo "- Static site: not checked." ;;
  esac
  case ${COMPILE:-} in
    success) echo "- Compiled \`server.ts\` into a Linux x86-64 baseline binary${BYTES:+ ($BYTES bytes)}." ;;
    failure) echo "- **Compilation failed.** See the step log." ;;
    *) echo "- Compilation: not run." ;;
  esac
  case ${SMOKE:-} in
    success) echo "- Smoke passed: ${SMOKE_RESULT:-the compiled artifact served the site}." ;;
    failure) echo "- **Smoke failed:** ${SMOKE_RESULT:-the compiled artifact did not serve the site}. See the step log." ;;
    *) echo "- Smoke: not run." ;;
  esac
  case ${UPLOAD:-} in
    success) echo "- Artifact \`mahbot-landing-linux-x64\` uploaded, kept 7 days." ;;
    failure) echo "- **The artifact upload failed**, so there is nothing to deploy." ;;
    *) echo "- Artifact: not uploaded." ;;
  esac
  if [ "${BUILD_ONLY:-}" = true ]; then
    echo "- Manual build-only run: the server was not touched."
  fi
}

# What the rollback left behind. Says nothing about whether the site answers: only the public
# check proves that.
outcome() { # <rollback> <current>
  case ${1:-} in
    failed) echo "**The rollback failed too: the site may be down.** The release that was serving before the run was \`${INSTALL_LIVE:-unknown}\`; what is current now is \`${2:-unknown}\`. Check the droplet." ;;
    restored) echo "\`${2:-unknown}\`, the release that was serving before the run, is back in place." ;;
    kept) echo "\`${2:-${INSTALL_LIVE:-unknown}}\` was already serving and was left in place." ;;
    torn-down) echo "Nothing was serving before the run: the release was removed, and the service was disabled and stopped on a best-effort basis, so it may still be running. Its unit file and the proxy configuration stay." ;;
    *) return 1 ;;
  esac
}

# The install stopped without reporting a rollback: say what is known and nothing more.
install_stopped() {
  if [ "${INSTALL_SWITCHED:-}" = 1 ]; then
    echo "**The install switched the release and the run lost contact with the server before a rollback was reported: the outcome is unknown, and the site may be running the new release.**"
    return
  fi
  case ${INSTALL_LIVE:-} in
    "") echo "The install never reported which release was serving; the site was not touched unless the connection dropped mid-run." ;;
    none) echo "The run saw no switch, and nothing was serving before the run." ;;
    *) echo "The run saw no switch, so \`$INSTALL_LIVE\` should still be serving." ;;
  esac
}

install_failed() {
  if [ "${INSTALL_TLS:-}" = missing ]; then
    echo "**Failed during install: a valid certificate is missing for \`$site\` or \`www.$site\`.** The site is never served over plain HTTP and every request redirects to HTTPS, so a name without a valid certificate cannot serve the site at all."
    echo
    echo "The proxy keeps its configuration and its certificate storage, so the next run re-attempts issuance."
    if [ -n "${ACME_REASON:-}" ]; then
      echo
      echo "Proxy log: ${ACME_REASON}"
    fi
    echo
    outcome "${INSTALL_ROLLBACK:-}" "${INSTALL_CURRENT:-}" || install_stopped
    echo
    echo "**Until the proxy holds a valid certificate for \`$site\` and for \`www.$site\`, the site is not fully serving.**"
  else
    echo "**Failed during install.**"
    echo
    outcome "${INSTALL_ROLLBACK:-}" "${INSTALL_CURRENT:-}" || install_stopped
  fi
}

verify_failed() {
  if [ "${ROLLBACK:-}" != success ]; then
    echo "**Failed verification, and the rollback did not complete. The site may be down.**"
    echo
    echo "Check the droplet. The release that was serving before the run was \`${INSTALL_LIVE:-unknown}\`."
    return
  fi
  echo "**Failed verification.** The public check did not pass."
  echo
  outcome "${ROLLBACK_MODE:-}" "${ROLLBACK_CURRENT:-}" ||
    echo "The rollback reported no outcome; check the droplet."
}

deployed() {
  echo "**Deployed** \`${COMMIT:-}\`."
  echo
  echo "- <https://$site/> serves the page. The proxy holds one certificate per hostname, for \`$site\` and \`www.$site\`."
  echo "- HTTP redirects permanently to HTTPS with the path and query intact, and \`www\` redirects to the apex. Nothing is served over plain HTTP."
}

deploy_summary() {
  echo "## Deployment"
  echo
  case ${CONFIG_MODE:-} in
    invalid)
      echo "**Failed.** ${CONFIG_REASON:-The deployment configuration is incomplete.}"
      return
      ;;
    skip)
      echo "**Skipped:** no server is configured. The static-site check, build and smoke passed; nothing was sent to a server."
      echo
      echo "Set the four deployment secrets and the \`SITE_DOMAIN\` variable to deploy."
      return
      ;;
    deploy) ;;
    *)
      echo "**Failed.** The deployment configuration step did not complete; see its log."
      return
      ;;
  esac

  if [ "${ORDER:-}" = failure ]; then
    echo "**Failed.** Could not confirm that this commit is the head of \`main\`; the run did not deploy."
  elif [ "${ORDER:-}" != success ]; then
    echo "**The run stopped before it could decide whether to deploy; the site was not touched.**"
  elif [ "${PROCEED:-}" != true ]; then
    echo "**Skipped:** \`main\` moved to a newer commit, so this run did not touch the server. The newer run deploys."
  elif [ "${INSTALL:-}" = skipped ]; then
    echo "**Failed before the install ran:** nothing was installed and the site was not touched."
  elif [ "${INSTALL:-}" = cancelled ]; then
    echo "**The run was cancelled while the install was running, so its outcome never came back: the site may be running the new release.**"
  elif [ "${INSTALL:-}" = failure ]; then
    install_failed
  elif [ "${VERIFY:-}" = success ]; then
    deployed
  elif [ "${VERIFY:-}" = failure ]; then
    verify_failed
  elif [ "${VERIFY:-}" = cancelled ]; then
    echo "**The run was cancelled while the public check was running: the new release is installed but not verified.**"
  else
    echo "**Failed.** See the failed step for the reason."
  fi
}

{
  case $mode in
    build) build_summary ;;
    deploy) deploy_summary ;;
    *)
      echo "summary: unknown mode '$mode'" >&2
      exit 2
      ;;
  esac
} >> "${GITHUB_STEP_SUMMARY:?GITHUB_STEP_SUMMARY is not set}"

