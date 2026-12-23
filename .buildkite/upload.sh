#!/usr/bin/env bash
# Bootstrap step: hand the real pipeline to Buildkite.
#
# A committed script rather than an inline `buildkite-agent pipeline upload`,
# because the self-hosted agents run with no-command-eval=true and refuse
# anything that is not a path in the checkout.
#
# pipeline.yml (CI: ruby -c + formula URL/sha256/archive checks) is uploaded
# on every build. It replaces .github/workflows/ci.yml, which is deleted.
# This tap does not publish from CI, and it has no tag pipeline: promotion
# creates the GitHub Release and tag first, then opens the formula PR, so a
# tag build would still see the previous formula URL. verify_formula.py
# already ties the formula URL to the archive hash.
set -euo pipefail

buildkite-agent pipeline upload .buildkite/pipeline.yml
