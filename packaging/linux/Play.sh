#!/bin/sh
# Choose the native Linux build and pass through any Godot command-line flags.
set -eu
case "$(uname -m)" in
    aarch64|arm64) arch=arm64 ;;
    x86_64|amd64) arch=x86_64 ;;
    *) echo "Breakwater needs 64-bit ARM or x86 Linux." >&2; exit 1 ;;
esac
cd -- "$(dirname -- "$0")"
exec "./bin/Breakwater.$arch" "$@"
