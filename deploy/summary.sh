#!/usr/bin/env bash
# Writes the deploy job summary from the step outcomes.
set -euo pipefail

{
  echo "## Deployment"
  echo
  case "${CONFIG_MODE:-}" in
    invalid)
      echo "**Failed.** ${CONFIG_REASON:-The deployment configuration is incomplete.}"
      ;;
    skip)
      echo "**Skipped:** no server is configured. Build and smoke checks passed; nothing was sent to a server."
      echo
      echo "Set the four deployment secrets and the \`SITE_DOMAIN\` variable to deploy."
      ;;
    deploy)
      if [ "${ORDER:-}" = "failure" ]; then
        echo "**Failed.** Could not confirm that this commit is the head of \`main\`; the run did not deploy."
      elif [ "${PROCEED:-}" != "true" ]; then
        echo "**Skipped:** \`main\` moved to a newer commit, so this run did not touch the server. The newer run deploys."
      elif [ "${INSTALL:-}" = "failure" ]; then
        echo "**Failed during install.** The install rolls back on its own failure: the previous artifact is restored or the one already serving is kept, and a first install is disabled."
      elif [ "${VERIFY:-}" = "success" ]; then
        echo "**Deployed** \`${COMMIT:-}\`."
        echo
        if [ "${TLS_MODE:-}" = "https" ]; then
          echo "- HTTPS with a certificate for \`${SITE_DOMAIN}\` and \`www.${SITE_DOMAIN}\`: <https://${SITE_DOMAIN}/>"
        else
          echo "- **TLS pending.** The certificate is not available yet, so the site is served over plain HTTP at <http://${SITE_DOMAIN}/>. The next run retries."
          if [ -n "${TLS_REASON:-}" ]; then
            echo "  - ${TLS_REASON}"
          fi
          if [ -n "${ACME_REASON:-}" ]; then
            echo "  - proxy log: ${ACME_REASON}"
          fi
        fi
      elif [ "${VERIFY:-}" = "failure" ]; then
        if [ "${ROLLBACK:-}" != "success" ]; then
          echo "**Failed verification, and the rollback did not complete.** The site may be down; check the droplet."
        elif [ "${ROLLBACK_MODE:-}" = "kept" ]; then
          echo "**Failed verification.** No distinct previous release existed, so the artifact that was already serving was left in place; the run is red."
        elif [ "${ROLLBACK_MODE:-}" = "torn-down" ]; then
          echo "**Failed verification.** There was no previous release, so the service was disabled and the proxy site removed; the run is red."
        else
          echo "**Failed verification.** The previous artifact was restored; the run is red."
        fi
      else
        echo "**Failed.** See the failed step for the reason."
      fi
      ;;
    *)
      echo "**Failed.** The deployment configuration step did not complete; see its log."
      ;;
  esac
} >> "${GITHUB_STEP_SUMMARY:?GITHUB_STEP_SUMMARY is not set}"
