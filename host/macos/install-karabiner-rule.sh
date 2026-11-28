#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${repo_root}/host/macos/karabiner-paths.sh"
src="${repo_root}/host/karabiner/imperial44-windows-shortcuts.json"
dst_dir="${karabiner_config_dir}/assets/complex_modifications"
dst="${dst_dir}/imperial44-windows-shortcuts.json"
config="${karabiner_config_dir}/karabiner.json"

if [[ ! -f "${src}" ]]; then
  echo "Missing Karabiner rule: ${src}" >&2
  exit 1
fi

if [[ -x "${karabiner_cli}" ]]; then
  "${karabiner_cli}" --lint-complex-modifications "${src}"
else
  echo "Karabiner-Elements is required; run ./host/macos/bootstrap.sh first." >&2
  exit 1
fi

mkdir -p "${dst_dir}"
tmp_rule="$(mktemp "${dst}.tmp.XXXXXX")"
trap 'rm -f "${tmp_rule}"' EXIT
cp "${src}" "${tmp_rule}"
chmod 0644 "${tmp_rule}"
mv "${tmp_rule}" "${dst}"
trap - EXIT

python3 - "${dst}" "${config}" <<'PY'
import json
import sys
import tempfile
from pathlib import Path

rule_path = Path(sys.argv[1])
config_path = Path(sys.argv[2])
rule_payload = json.loads(rule_path.read_text())
new_rules = rule_payload["rules"]

if config_path.exists():
    original_config = config_path.read_bytes()
    config = json.loads(original_config)
    with tempfile.NamedTemporaryFile(
        prefix="karabiner.json.backup-", dir=config_path.parent, delete=False
    ) as backup:
        backup.write(original_config)
        print("Config backup:", backup.name)
else:
    config = {"profiles": [{"name": "Default profile", "selected": True}]}

profiles = config.setdefault("profiles", [])
if not profiles:
    profiles.append({"name": "Default profile", "selected": True})

profile = next((item for item in profiles if item.get("selected")), profiles[0])
profile.setdefault("selected", True)
devices = profile.setdefault("devices", [])
imperial_identifiers = {
    "vendor_id": 7504,
    "product_id": 24926,
    "is_keyboard": True,
    "is_pointing_device": True,
}
mouse_identifiers = {
    "vendor_id": 7511,
    "product_id": 64096,
    "is_pointing_device": True,
}
for required_identifiers in (imperial_identifiers, mouse_identifiers):
    for device in devices:
        identifiers = device.get("identifiers", {})
        if all(identifiers.get(key) == value for key, value in required_identifiers.items()):
            device["ignore"] = False
            break
    else:
        devices.append({
            "identifiers": required_identifiers,
            "ignore": False,
        })

complex_modifications = profile.setdefault("complex_modifications", {})
rules = complex_modifications.setdefault("rules", [])

legacy_descriptions = {
    "Imperial44 RuEn input-source switching",
    "Ctrl+Shift+1 selects ABC; Ctrl+Shift+2 selects Russian",
    "Imperial44 Windows-style shortcuts",
    "Windows-style shortcuts on macOS",
}
# Replace each group in place so unrelated shortcuts retain their priority.
# Insert a missing group before its successor in the distributed rule list.
insert_at = len(rules)
for new_rule in reversed(new_rules):
    description = new_rule["description"]
    names = {description}
    if description == "Imperial44 Windows-style shortcuts on macOS":
        names.update(legacy_descriptions)
    positions = [i for i, rule in enumerate(rules) if rule.get("description") in names]
    if positions:
        insert_at = positions[0]
        for i in reversed(positions):
            del rules[i]
    rules.insert(insert_at, new_rule)

config_path.parent.mkdir(parents=True, exist_ok=True)
with tempfile.NamedTemporaryFile(mode="w", dir=config_path.parent, delete=False) as temporary:
    json.dump(config, temporary, indent=4)
    temporary.write("\n")
Path(temporary.name).replace(config_path)
PY

cat <<EOF
Installed:
  ${dst}

Enabled in:
  ${config}

The installer also enables "Modify events" for EH Imperial44 and the configured 2.4G mouse.

Open /Applications/Karabiner-Elements.app if macOS permissions are not approved yet.
EOF
