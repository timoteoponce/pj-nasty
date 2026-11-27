#!/usr/bin/env bash
# PJ-Nasty - one script to set up, run, test, export and install the game (Linux x86_64).
#   mise install && ./build.sh run
set -euo pipefail

cd "$(dirname "$0")"
ROOT="$(pwd)"
GODOT_VERSION="4.7.2"
BUILD_DIR="$ROOT/build"
APP="pj-nasty"

c_bold=$'\e[1m'; c_y=$'\e[33m'; c_g=$'\e[32m'; c_r=$'\e[31m'; c_0=$'\e[0m'
say()  { echo "${c_bold}${c_y}[$APP]${c_0} $*"; }
ok()   { echo "${c_bold}${c_g}[ok]${c_0} $*"; }
die()  { echo "${c_bold}${c_r}[error]${c_0} $*" >&2; exit 1; }

godot() {
  if command -v mise >/dev/null 2>&1; then
    mise exec -- godot "$@"
  elif command -v godot >/dev/null 2>&1; then
    command godot "$@"
  else
    die "Godot not found. Install mise (https://mise.jdx.dev) and run: mise install"
  fi
}

cmd_setup() {
  say "Installing tools with mise (Godot $GODOT_VERSION)..."
  command -v mise >/dev/null 2>&1 || die "mise is required: https://mise.jdx.dev"
  mise trust -q "$ROOT/mise.toml" 2>/dev/null || true
  mise install
  cmd_import
  ok "Setup complete. Run: ./build.sh run"
}

cmd_import() {
  say "Importing project..."
  godot --headless --path "$ROOT" --import >/dev/null 2>&1 || true
  ok "Imported"
}

cmd_run() {
  [ -d "$ROOT/.godot" ] || cmd_import
  say "Starting PJ-Nasty!  Press any key/button to join.  F11 fullscreen, Esc twice to quit, F5 skip level"
  godot --path "$ROOT" "$@"
}

cmd_editor() {
  godot --path "$ROOT" --editor "$@"
}

_run_check() {
  local name="$1"; shift
  local expect="$1"; shift
  local out
  out=$(timeout 900 godot --headless --path "$ROOT" --fixed-fps 60 "$@" 2>&1 || true)
  echo "== $name" >> "$CHECK_LOG"; echo "$out" >> "$CHECK_LOG"
  if echo "$out" | grep -q "SCRIPT ERROR\|^ERROR:"; then
    echo "$out" | grep -A4 "SCRIPT ERROR\|^ERROR:" | head -30
    die "$name: errors (full log: $CHECK_LOG)"
  fi
  if [ -n "$expect" ] && ! echo "$out" | grep -q "$expect"; then
    die "$name: did not complete (full log: $CHECK_LOG)"
  fi
  ok "$name"
}

# Smoke test: synthesizes all audio, plays every scenario with bots, and runs full rounds
# (with a joined keyboard player) to the winner screen. Fails on any script/runtime error.
cmd_check() {
  cmd_import
  mkdir -p "$BUILD_DIR"
  CHECK_LOG="$BUILD_DIR/check.log"
  : > "$CHECK_LOG"
  _run_check "audio synthesis" "audio ready" --script res://tools/audio_probe.gd
  _run_check "every scenario" "SCENARIOS OK" -- --scenario-test
  _run_check "3 full bot rounds + winner screens" "DEMO OK" -- --rounds 3 --fast
  _run_check "physics: nobody stuck in walls or falling through floors" "PHYSICS OK" -- --physics-test
  _run_check "player joins and plays a round" "JOIN kb1" -- --rounds 1 --fast --join kb1 --scenario 4
  ok "All checks passed"
}

cmd_export() {
  [ -d "$ROOT/.godot" ] || cmd_import
  local tdir="$HOME/.local/share/godot/export_templates/${GODOT_VERSION}.stable"
  if [ ! -f "$tdir/linux_release.x86_64" ]; then
    say "Downloading Godot $GODOT_VERSION export templates (~1 GB, one time)..."
    local tmp; tmp="$(mktemp -d)"
    curl -L --fail -o "$tmp/templates.tpz" \
      "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_export_templates.tpz"
    mkdir -p "$tdir"
    unzip -q -o "$tmp/templates.tpz" -d "$tmp"
    cp -r "$tmp/templates/." "$tdir/"
    rm -rf "${tmp:?}"
  fi
  mkdir -p "$BUILD_DIR"
  say "Exporting Linux build..."
  godot --headless --path "$ROOT" --export-release "Linux" "$BUILD_DIR/$APP.x86_64"
  [ -f "$BUILD_DIR/$APP.x86_64" ] || die "Export failed"
  ok "Built $BUILD_DIR/$APP.x86_64"
}

# Installs for the current user only (no sudo): binary, launcher on PATH, app-menu entry, icon.
APP_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/$APP"
BIN_LINK="$HOME/.local/bin/$APP"
DESKTOP_FILE="${XDG_DATA_HOME:-$HOME/.local/share}/applications/$APP.desktop"
ICON_FILE="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/scalable/apps/$APP.svg"

cmd_install() {
  cmd_export
  say "Installing for $USER into ~/.local ..."
  mkdir -p "$APP_DIR" "$(dirname "$BIN_LINK")" "$(dirname "$DESKTOP_FILE")" "$(dirname "$ICON_FILE")"
  install -m 755 "$BUILD_DIR/$APP.x86_64" "$APP_DIR/$APP.x86_64"
  install -m 644 "$ROOT/icon.svg" "$ICON_FILE"
  ln -sf "$APP_DIR/$APP.x86_64" "$BIN_LINK"
  cat > "$DESKTOP_FILE" <<DESKTOP
[Desktop Entry]
Type=Application
Name=PJ-Nasty
GenericName=Wobbly Party Brawler
Comment=Silly blobs slap, barf, fart and scream at each other
Exec=$APP_DIR/$APP.x86_64
Icon=$APP
Terminal=false
Categories=Game;ArcadeGame;
Keywords=party;kids;brawler;
DESKTOP
  command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database -q "$(dirname "$DESKTOP_FILE")" || true
  command -v gtk-update-icon-cache >/dev/null 2>&1 && gtk-update-icon-cache -q -t "${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor" 2>/dev/null || true
  ok "Installed! Start it from your app menu (PJ-Nasty) or run: $APP"
  case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) say "Note: ~/.local/bin is not on your PATH; use the app menu or $APP_DIR/$APP.x86_64" ;; esac
}

cmd_uninstall() {
  rm -f "$BIN_LINK" "$DESKTOP_FILE" "$ICON_FILE" "$APP_DIR/$APP.x86_64"
  rmdir "$APP_DIR" 2>/dev/null || true
  ok "Uninstalled"
}

cmd_pads() {
  say "Connected game controllers:"
  godot --headless --path "$ROOT" --script res://tools/list_pads.gd 2>/dev/null | grep -v "^Godot Engine" || true
}

cmd_clean() {
  rm -rf "$ROOT/.godot" "$BUILD_DIR"
  ok "Cleaned"
}

usage() {
  cat <<USAGE
${c_bold}PJ-Nasty build script${c_0}

  ./build.sh run          Play (default). Extra args go to Godot, e.g. ./build.sh run -- --scenario 7 --windowed
  ./build.sh setup        Install Godot via mise and import the project
  ./build.sh editor       Open the Godot editor
  ./build.sh check        Headless smoke test: audio, every scenario, full rounds, player join
  ./build.sh export       Build a standalone Linux executable into build/
  ./build.sh install      Export and install for this user (~/.local: app menu + '$APP' command)
  ./build.sh uninstall    Remove the user install
  ./build.sh pads         List detected game controllers
  ./build.sh clean        Remove caches and build output
USAGE
}

case "${1:-run}" in
  setup) cmd_setup ;;
  run) shift || true; cmd_run "$@" ;;
  editor) shift; cmd_editor "$@" ;;
  check) cmd_check ;;
  export) cmd_export ;;
  install) cmd_install ;;
  uninstall) cmd_uninstall ;;
  pads) cmd_pads ;;
  clean) cmd_clean ;;
  import) cmd_import ;;
  -h|--help|help) usage ;;
  *) usage; exit 1 ;;
esac
