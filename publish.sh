#!/usr/bin/env bash
# Copy MuTube IPA here and bump YouTube.json for ATVLoadly.
set -euo pipefail

cd "$(dirname "$0")"
MUTUBE="${MUTUBE:-../Apple TV Resources/myutube-personal/mutube}"
SOURCE_IPA="${1:-$MUTUBE/YouTube.ipa}"

[[ -f "$SOURCE_IPA" ]] || { echo "missing IPA: $SOURCE_IPA" >&2; exit 1; }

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
old_build = str(version_entry.get("buildVersion", ""))
match = re.fullmatch(r"$TODAY\.(\d+)", old_build)
build_number = int(match.group(1)) + 1 if match else 1
version_entry["buildVersion"] = f"$TODAY.{build_number}"
version_entry["date"] = "$DATE"
version_entry["size"] = $SIZE
json_path.write_text(json.dumps(source, indent=2) + "\n")
print(f'{version_entry["version"]} ({version_entry["buildVersion"]})  {version_entry["size"]} bytes')
PY
