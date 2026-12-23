#!/usr/bin/env bash
# Buildkite port of .github/workflows/ci.yml's `verify-artifact` job:
#   ruby -c Formula/tokito.rb
#   python3 scripts/verify_formula.py
#
# The macOS `brew-test` job (brew style / audit --strict --online /
# install / test) is not ported: there is no macOS Buildkite agent, and
# this formula ships a macOS universal binary. Those checks run manually
# on a Mac (Joel's laptop) before a formula PR is merged — see README.md.
#
# Buildkite agents have Docker, so CI runs the checks in digest-pinned
# official images. The org's tokito-ci-linux image has python3 and no
# ruby, so it cannot run `ruby -c`. A local run without Docker falls
# back to host ruby and python3.
set -euo pipefail

cd "$(dirname "$0")/../.." || exit 1

# Digest-pinned manifest lists, resolved 2026-12-23 from Docker Hub.
# ruby:3.3-slim-bookworm / python:3.12-slim-bookworm. Slim is enough:
# `ruby -c` needs the interpreter, and verify_formula.py is stdlib-only.
RUBY_IMAGE="ruby:3.3-slim-bookworm@sha256:744c94e7385039298982293fbca6c837213440f3e9e684bd7449c37feafbfa82"
PYTHON_IMAGE="python:3.12-slim-bookworm@sha256:632b142d1919e68b62ff253ce73cec78dc0ea7ae7809f096f50e36311ac3d0b2"

# --user 0:0 is load-bearing under ROOTLESS Docker. Rootless Docker maps
# container uid 0 to the host user running the daemon (bkagent), so files
# written into a bind-mounted checkout stay owned by bkagent. These two
# checks do not write into the checkout; the flag still matches every
# other Tokito pipeline.
docker_run() {
  local image="$1"
  shift
  docker run --rm --user 0:0 \
    --volume "$PWD:/work:ro" \
    --workdir /work \
    "$image" \
    "$@"
}

run_checks_in_docker() {
  echo "--- :whale: pulling ${RUBY_IMAGE}"
  docker pull "$RUBY_IMAGE"
  echo "--- :ruby: ruby -c Formula/tokito.rb"
  docker_run "$RUBY_IMAGE" ruby -c Formula/tokito.rb

  echo "--- :whale: pulling ${PYTHON_IMAGE}"
  docker pull "$PYTHON_IMAGE"
  echo "--- :python: python3 scripts/verify_formula.py"
  docker_run "$PYTHON_IMAGE" python3 scripts/verify_formula.py
}

run_checks_on_host() {
  command -v ruby >/dev/null || {
    echo "ruby is required when Docker is unavailable" >&2
    exit 1
  }
  command -v python3 >/dev/null || {
    echo "python3 is required when Docker is unavailable" >&2
    exit 1
  }
  echo "--- :ruby: ruby -c Formula/tokito.rb (host; Docker not available)"
  ruby -c Formula/tokito.rb
  echo "--- :python: python3 scripts/verify_formula.py (host; Docker not available)"
  python3 scripts/verify_formula.py
}

if command -v docker >/dev/null; then
  run_checks_in_docker
elif [ -n "${BUILDKITE:-}" ]; then
  echo "Docker is required on Buildkite agents for the pinned Ruby/Python images" >&2
  exit 1
else
  run_checks_on_host
fi
