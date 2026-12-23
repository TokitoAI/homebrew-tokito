#!/usr/bin/env bash
# Tag-build check for homebrew-tokito. This repository does not publish
# from CI: promotion lives with the private product source, which mirrors
# the macOS archive here and opens a formula PR.
#
# A tag build re-runs the Linux formula checks, then requires the formula
# URL version to match BUILDKITE_TAG (vMAJOR.MINOR.PATCH).
set -euo pipefail

cd "$(dirname "$0")/../.." || exit 1

: "${BUILDKITE_TAG:?this step only runs on a tag build}"

case "$BUILDKITE_TAG" in
  v[0-9]*.[0-9]*.[0-9]*) ;;
  *)
    echo "refusing a tag that is not vMAJOR.MINOR.PATCH: $BUILDKITE_TAG" >&2
    exit 1
    ;;
esac

echo "--- :ruby: re-running Linux formula checks"
"$(dirname "$0")/ci.sh"

formula_url="$(python3 - <<'PY'
from pathlib import Path
import re
source = Path("Formula/tokito.rb").read_text(encoding="utf-8")
matches = re.findall(r'^\s*url\s+"([^"]+)"\s*$', source, re.MULTILINE)
if len(matches) != 1:
    raise SystemExit("formula must contain exactly one url")
print(matches[0])
PY
)"

expected="https://github.com/TokitoAI/homebrew-tokito/releases/download/${BUILDKITE_TAG}/tokito-${BUILDKITE_TAG}-macos-universal.tar.gz"
if [ "$formula_url" != "$expected" ]; then
  echo "formula url does not match tag ${BUILDKITE_TAG}:" >&2
  echo "  formula: ${formula_url}" >&2
  echo "  expected: ${expected}" >&2
  exit 1
fi

echo "formula url matches tag ${BUILDKITE_TAG}"
