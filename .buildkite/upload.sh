#!/usr/bin/env bash
# Bootstrap step: hand the real pipeline to Buildkite.
#
# A committed script rather than an inline `buildkite-agent pipeline upload`,
# because the self-hosted agents run with no-command-eval=true and refuse
# anything that is not a path in the checkout.
#
# pipeline.yml (CI: ruby -c + formula URL/sha256/archive checks) is uploaded
# on every build. It replaces .github/workflows/ci.yml, which is deleted.
# release.yml is uploaded only on a tag build. This tap does not publish
# from CI; the tag pipeline re-verifies the formula against that tag.
#
# The tag/no-tag decision lives here, in bash, and not as
# `if: build.tag != null` on steps inside a checked-in pipeline.yml, for
# the same reason tokito-api's upload.sh gives: that conditional's exact
# semantics were never verified, and on two real tag builds the gated
# steps silently failed to appear.
set -euo pipefail

buildkite-agent pipeline upload .buildkite/pipeline.yml

if [ -n "${BUILDKITE_TAG:-}" ]; then
  echo "--- :label: BUILDKITE_TAG=${BUILDKITE_TAG} — uploading release pipeline"
  buildkite-agent pipeline upload .buildkite/release.yml

  buildkite-agent annotate --style info --context "release-decision" <<EOF || true
**Tag build: \`${BUILDKITE_TAG}\`.** Release pipeline uploaded — this tap
does not publish from CI. The tag step re-runs the Linux formula checks
and requires the formula URL version to match this tag.
EOF
else
  echo "--- :label: no tag on this build — CI only"

  buildkite-agent annotate --style info --context "release-decision" <<EOF || true
No tag on this build (\`BUILDKITE_TAG\` unset). CI only — no release
pipeline was uploaded.
EOF
fi
