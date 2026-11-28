#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/karabiner-paths.sh"
config="${karabiner_config_dir}/karabiner.json"

section() {
  printf '\n== %s ==\n' "$1"
}

section "Homebrew"
if command -v brew >/dev/null 2>&1; then
  brew --version | head -1
elif [[ -x /opt/homebrew/bin/brew ]]; then
  /opt/homebrew/bin/brew --version | head -1
elif [[ -x /usr/local/bin/brew ]]; then
  /usr/local/bin/brew --version | head -1
else
  echo "missing"
fi

section "Karabiner"
if [[ -x "${karabiner_cli}" ]]; then
  version="$("${karabiner_cli}" --version)"
  echo "${version}"
  "${karabiner_cli}" --show-current-profile-name || true
  if guidance="$("${karabiner_cli}" --show-settings-window-guidance)"; then
    printf '%s\n' "${guidance}"
    python3 - "${version}" "${guidance}" <<'PYTHON'
import json
import sys

context = json.loads(sys.argv[2]).get("guidance_context", {})
if context.get("core_agents_running") is True and context.get("core_daemons_running") is False:
    label = "Karabiner-Elements Privileged Daemons"
    if sys.argv[1].startswith("17."):
        label += " v3"
    print(f"Check {label} in System Settings > General > Login Items & Extensions > Background Activity.")
PYTHON
  fi
else
  echo "karabiner_cli missing"
fi

section "Connected Devices"
if [[ -x "${karabiner_cli}" ]]; then
  if ! "${karabiner_cli}" --list-connected-devices | python3 -m json.tool; then
    echo "Connected devices unavailable."
  fi
fi

section "Config Summary"
if [[ -f "${config}" ]]; then
  python3 - "${config}" <<'PY'
import json
import plistlib
import sys
from pathlib import Path

config = json.loads(Path(sys.argv[1]).read_text())
profiles = config.get("profiles", [])
profile = next((p for p in profiles if p.get("selected")), profiles[0] if profiles else {})
print("profile:", profile.get("name"))
print("rules:")
for rule in profile.get("complex_modifications", {}).get("rules", []):
    print("  -", rule.get("description"), f"({len(rule.get('manipulators', []))} manipulators)")
    for manipulator in rule.get("manipulators", []):
        for field in ("to", "to_if_alone"):
            for event in manipulator.get(field, []):
                if event.get("key_code") == "spacebar" and event.get("modifiers") == ["left_control"]:
                    print("    WARNING: emits Ctrl+Space; may conflict with app/global shortcuts")
print("devices:")
for device in profile.get("devices", []):
    identifiers = device.get("identifiers", {})
    if identifiers.get("vendor_id") == 7504 and identifiers.get("product_id") == 24926:
        print("  - EH Imperial44:", "Modify events enabled" if device.get("ignore") is False else "Modify events disabled")
    if (
        identifiers.get("vendor_id") == 7511
        and identifiers.get("product_id") == 64096
        and identifiers.get("is_pointing_device") is True
    ):
        print("  - 2.4G mouse:", "Modify events enabled" if device.get("ignore") is False else "Modify events disabled")
preferences = Path.home() / "Library/Preferences/com.apple.HIToolbox.plist"
if preferences.exists():
    with preferences.open("rb") as stream:
        sources = plistlib.load(stream)
    names = [source.get("KeyboardLayout Name", source.get("Input Mode", ""))
             for source in sources.get("AppleEnabledInputSources", [])]
    print("input sources:", ", ".join(filter(None, names)))
    for required in ("ABC", "RussianWin"):
        if required not in names:
            print("  WARNING: native language switching requires", required)
    print("last saved layout:", sources.get("AppleCurrentKeyboardLayoutInputSourceID", "unknown"))
PY
else
  echo "missing: ${config}"
fi

section "Expected Manual Checks"
cat <<'EOF'
In Karabiner-Elements:
  Devices -> EH Imperial44 -> Modify events must be enabled.
  Devices -> 2.4G Wireless Device (mouse) -> Modify events must be enabled.

In a normal text field:
  Ctrl+A should select all.
  Ctrl+D should behave like Command+D.
  Ctrl+Shift+F should open project-wide search in an IDE.
  Alt+Tab should switch apps.
  Alt+Esc should switch windows of the current app.
  Alt+Shift+Esc should switch those windows in reverse.
  Alt+Shift should toggle ABC/Russian - PC once when the second key is pressed.
  Hold both keys for two seconds and verify that releasing them keeps the new layout.
  Test both press orders: Alt then Shift, and Shift then Alt.
  Win+Space should toggle the same two layouts without opening the Codex pet.
  Starting Alt+Shift+Tab or Alt+Shift+Esc should also change the input source.
EOF
