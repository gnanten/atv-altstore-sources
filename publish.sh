#!/usr/bin/env bash
# Copy an IPA into this AltStore source and bump its metadata JSON for ATVLoadly.
set -euo pipefail

SOURCE_IPA=""
SOURCE_METADATA=""

usage() {
  echo "usage: publish.sh --ipa-file <ipa> --source-metadata <json>" >&2
  exit 1
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --ipa-file)
      [[ $# -ge 2 ]] || usage
      SOURCE_IPA="$2"
      shift 2
      ;;
    --source-metadata)
      [[ $# -ge 2 ]] || usage
      SOURCE_METADATA="$2"
      shift 2
      ;;
    *)
      usage
      ;;
  esac
done

[[ -n "$SOURCE_IPA" && -n "$SOURCE_METADATA" ]] || usage
[[ "$SOURCE_IPA" = /* ]] || SOURCE_IPA="$PWD/$SOURCE_IPA"
[[ "$SOURCE_METADATA" = /* ]] || SOURCE_METADATA="$PWD/$SOURCE_METADATA"
[[ -f "$SOURCE_IPA" ]] || { echo "missing IPA: $SOURCE_IPA" >&2; exit 1; }
[[ -f "$SOURCE_METADATA" ]] || { echo "missing metadata: $SOURCE_METADATA" >&2; exit 1; }

FILENAME="$(basename "$SOURCE_IPA")"
[[ "$FILENAME" =~ ([0-9]+(\.[0-9]+)+) ]] || {
  echo "cannot parse version from: $FILENAME" >&2
  exit 1
}
BASE_VERSION="${BASH_REMATCH[1]}"

# YouTube.json -> YouTube.ipa (dest lives next to the metadata file)
DEST_IPA="${SOURCE_METADATA%.*}.ipa"

cp -f "$SOURCE_IPA" "$DEST_IPA"
SIZE=$(stat -f%z "$DEST_IPA")
DATE=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
TODAY=$(date -u +"%Y%m%d")

python3 - <<PY
import json, re
from pathlib import Path

json_path = Path("$SOURCE_METADATA")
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
print(f"{json_path.name}: {version}  {version_entry['size']} bytes")
PY
