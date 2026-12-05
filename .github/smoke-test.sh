#!/usr/bin/env bash
# Smoke test for the hermes-agent image.
# Called by .github/workflows/docker.yml with the locally built image as $1.
# Checks the added system tools and that the extra Python packages can be
# imported from the Hermes venv as the hermes user.
set -euo pipefail

IMAGE="$1"


fail() { echo "FAIL: $*"; exit 1; }

echo "Checking system tools..."
docker run --rm --entrypoint ffmpeg "$IMAGE" -version >/dev/null || fail "ffmpeg"
docker run --rm --entrypoint git "$IMAGE" --version >/dev/null || fail "git"
docker run --rm --entrypoint curl "$IMAGE" --version >/dev/null || fail "curl"
langs="$(docker run --rm --entrypoint tesseract "$IMAGE" --list-langs 2>&1)" || fail "tesseract"
for l in eng deu fra; do
  grep -qx "$l" <<<"$langs" || fail "tesseract language '$l' missing"
done
echo "OK:   ffmpeg, git, curl, tesseract (eng/deu/fra)"

echo "Checking Python packages as user hermes..."
docker run --rm --user hermes --entrypoint /opt/hermes/.venv/bin/python "$IMAGE" -c '
import ddgs, fitz, pytesseract, ocrmypdf, pandas, numpy, matplotlib, yt_dlp, bs4, httpx
print("OK:   python packages import")
' || fail "python package import"

echo "Checking Python venv is writable by hermes..."
docker run --rm --user hermes --entrypoint sh "$IMAGE" -c 'test -w /opt/hermes/.venv' \
  || fail "venv not writable by hermes"
echo "OK:   venv owned by hermes"

echo "Smoke test passed."
