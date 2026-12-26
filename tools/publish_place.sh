#!/usr/bin/env bash
set -euo pipefail
FILE="$1"
MAX_ATTEMPTS=10
DELAY=60
CODE=000
for attempt in $(seq 1 $MAX_ATTEMPTS); do
  CODE=$(curl -sS -o resp.json -w '%{http_code}' -X POST \
    "https://apis.roblox.com/universes/v1/$UNIVERSE_ID/places/$PLACE_ID/versions?versionType=$VERSION_TYPE" \
    -H "x-api-key: $ROBLOX_API_KEY" \
    -H "Content-Type: application/octet-stream" \
    --data-binary @"$FILE") || CODE=000
  echo "Attempt $attempt/$MAX_ATTEMPTS: HTTP $CODE"
  cat resp.json 2>/dev/null; echo
  case "$CODE" in
    200) break ;;
    409|429|000|5??) sleep $DELAY ;;
    *) break ;;
  esac
done
if [ "$CODE" != "200" ]; then
  echo "::error::Publish failed with HTTP $CODE (401/403 means the key needs universe-places:write)"
  exit 1
fi
echo "Published ($VERSION_TYPE): $(cat resp.json)" >> "$GITHUB_STEP_SUMMARY"
echo "version=$(jq -r '.versionNumber' resp.json)" >> "$GITHUB_OUTPUT"
