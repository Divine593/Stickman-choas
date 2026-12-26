#!/usr/bin/env bash
set -euo pipefail

PLUGIN_VERSION="7.1"
ARCHIVE_URL="https://github.com/godot-mobile-plugins/godot-admob/releases/download/v${PLUGIN_VERSION}/AdmobPlugin-Android-v${PLUGIN_VERSION}.zip"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

echo "Installing pinned Godot AdMob Android plugin v${PLUGIN_VERSION}..."
curl --fail --location --silent --show-error --retry 3 "$ARCHIVE_URL" -o "$WORK_DIR/admob.zip"
unzip -q "$WORK_DIR/admob.zip" -d "$WORK_DIR/unpacked"

RESOURCE_DIR="$(find "$WORK_DIR/unpacked" -type d -path '*/res' -print -quit)"
if [[ -z "$RESOURCE_DIR" ]]; then
  echo "Could not find the plugin res directory in the release archive."
  exit 1
fi

cp -R "$RESOURCE_DIR/." .
test -f addons/AdmobPlugin/plugin.cfg
test -f addons/AdmobPlugin/Admob.gd
test -f addons/AdmobPlugin/bin/debug/AdmobPlugin-debug.aar
test -f addons/AdmobPlugin/bin/release/AdmobPlugin-release.aar

echo "AdMob plugin v${PLUGIN_VERSION} installed successfully."
