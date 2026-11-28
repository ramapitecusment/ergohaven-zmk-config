# Shared by the Imperial44 installer and diagnostics.
karabiner_config_dir="${XDG_CONFIG_HOME:-${HOME}/.config}/karabiner"
karabiner_cli="/Applications/Karabiner-Elements.app/Contents/Helpers/karabiner_cli"
if [[ ! -x "${karabiner_cli}" ]]; then
  karabiner_cli="/Library/Application Support/org.pqrs/Karabiner-Elements/bin/karabiner_cli"
fi
