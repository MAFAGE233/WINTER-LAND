#!/usr/bin/env bash
set -euo pipefail
version=4.8-stable
base="https://github.com/godotengine/godot/releases/download/$version/Godot_v$version"
mkdir -p build "$RUNNER_TEMP/bin"
cd "$RUNNER_TEMP"
download() {
  curl -fsSL --retry 3 "${base}_$1" -o "$1"
  echo "$2  $1" | shasum -a 256 -c -
}
if [[ "$RUNNER_OS" == macOS ]]; then
  target="$HOME/Library/Application Support/Godot/export_templates"
  arch=$(uname -m)
  hash=dfeed8673bc0795672fd895cec7ec0b0a7fe11185b1bff75cfe9883af6f1868a
  if [[ "$arch" == x86_64 ]]; then hash=257f25b6b488a922db01ada7bb417284d77b8655cde27bb7f52a2835db39fdde; fi
  download "macos.$arch.zip" "$hash"
  unzip -qo "macos.$arch.zip"
  ln -s "$RUNNER_TEMP/Godot.app/Contents/MacOS/Godot" bin/godot
else
  target="$HOME/.local/share/godot/export_templates"
  download linux.x86_64.zip df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893
  unzip -qo linux.x86_64.zip
  mv Godot_v4.8-stable_linux.x86_64 bin/godot
fi
chmod +x bin/godot
echo "$RUNNER_TEMP/bin" >> "$GITHUB_PATH"
bin/godot --headless --version
if [[ "${1:-}" != import ]]; then
  download export_templates.tpz b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78
  mkdir -p "$target"
  unzip -qo export_templates.tpz
  mv templates "$target/4.8.stable"
fi

