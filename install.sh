#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
plugins_dir="${XDG_CONFIG_HOME:-$HOME/.config}/dms/plugins"
plugin="$plugins_dir/customSystemTray"

if [[ -e "$plugin" || -L "$plugin" ]]; then
    if [[ ! "$plugin" -ef "$repo_dir" ]]; then
        printf 'Another installation already exists at %s\n' "$plugin" >&2
        exit 1
    fi
fi

if command -v pacman >/dev/null; then
    packages=()
    for package in python papirus-icon-theme; do
        if ! pacman -Q "$package" >/dev/null 2>&1; then
            packages+=("$package")
        fi
    done
    if (( ${#packages[@]} )); then
        sudo pacman -S --needed "${packages[@]}"
    fi
fi

if ! command -v python3 >/dev/null; then
    printf 'Install Python 3 with your package manager and run this script again.\n' >&2
    exit 1
fi

mkdir -p -- "$plugins_dir"
if [[ ! "$plugin" -ef "$repo_dir" ]]; then
    ln -sT -- "$repo_dir" "$plugin"
fi
printf 'Custom System Tray is available at %s\n' "$plugin"
