#!/usr/bin/env bash
# Copy MuTube IPA here and bump YouTube.json for ATVLoadly.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
SOURCE_IPA="${1:?usage: publish.sh <ipa>}"
[[ "$SOURCE_IPA" = /* ]] || SOURCE_IPA="$PWD/$SOURCE_IPA"
[[ -f "$SOURCE_IPA" ]] || { echo "missing IPA: $SOURCE_IPA" >&2; exit 1; }

FILENAME="$(basename "$SOURCE_IPA")"
[[ "$FILENAME" =~ ([0-9]+(\.[0-9]+)+) ]] || {
  echo "cannot parse version from: $FILENAME" >&2
  exit 1
}
BASE_VERSION="${BASH_REMATCH[1]}"

cd "$ROOT"
cp -f "$SOURCE_IPA" YouTube.ipa
SIZE=$(stat -f%z YouTube.ipa)
DATE=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
TODAY=$(date -u +"%Y%m%d")

python3 - <<PY
import json, re
from pathlib import Path

json_path = Path("YouTube.json")
source = json.loads(json_path.read_text())
version_entry = source["apps"][0]["versions"][0]
old_version = str(version_entry.get("version", ""))
match = re.fullmatch(r"$BASE_VERSION-$TODAY\.(\d+)", old_version)
build_number = int(match.group(1)) + 1 if match else 1
version = f"$BASE_VERSION-$TODAY.{build_number}"
version_entry["version"] = version
version_entry["buildVersion"] = version
version_entry["date"] = "$DATE"
version_entry["size"] = $SIZE
json_path.write_text(json.dumps(source, indent=2) + "\n")
print(f"{version}  {version_entry['size']} bytes")
PY
