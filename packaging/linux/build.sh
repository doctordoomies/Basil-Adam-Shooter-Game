#!/usr/bin/env bash
# Run after importing the project with Godot 4.8 and installing its templates.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
mkdir -p "${1:-$root/../build}"
out="$(cd "${1:-$root/../build}" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
base="$tmp/Breakwater"
mkdir -p "$base/bin"
install -m 755 "$root/packaging/linux/Play.sh" "$base/Play.sh"
install -m 644 "$root/THIRD_PARTY.txt" "$base/THIRD_PARTY.txt"
cd "$root"
godot --headless --export-release "Linux ARM64" "$base/bin/Breakwater.arm64"
godot --headless --export-release "Linux x86_64" "$base/bin/Breakwater.x86_64"
chmod 755 "$base/bin/"Breakwater.*
tar -C "$tmp" --owner=0 --group=0 -czf "$out/Breakwater-Linux.tar.gz" Breakwater
tar -tzf "$out/Breakwater-Linux.tar.gz"
