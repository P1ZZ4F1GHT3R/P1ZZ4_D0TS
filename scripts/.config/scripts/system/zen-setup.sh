#!/usr/bin/env bash
# Wires the Zen Browser chrome files into the active profile.
#
# Zen generates a random salt for each profile directory
# (~/.config/zen/<salt>.Default (release) or ~/.zen/...), so the default
# profile is resolved from profiles.ini instead of being hardcoded. Three symlinks are created:
#
#   <profile>/user.js              -> repo zen/user.js
#   <profile>/chrome/userChrome.css -> repo zen/userChrome.css
#   <profile>/chrome/userContent.css -> repo zen/userContent.css
#   <profile>/chrome/wallust-colors.css -> ~/.cache/wallust/zen-colors.css
#
# The generated colors live only in ~/.cache, so wallust never dirties
# the dotfiles repository.

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/../../../.." && pwd)"

DOTFILES_ZEN="$REPO_ROOT/zen"
CACHE_DIR="$HOME/.cache/wallust"
CACHE_CSS="$CACHE_DIR/zen-colors.css"

# Zen keeps its profiles under ~/.config/zen (AUR build) or ~/.zen
# (upstream tarball/flatpak layout). Use whichever profiles.ini exists.
if [[ -n "${ZEN_CONFIG_DIR:-}" ]]; then
    ZEN_DIR="$ZEN_CONFIG_DIR"
elif [[ -f "$HOME/.config/zen/profiles.ini" ]]; then
    ZEN_DIR="$HOME/.config/zen"
else
    ZEN_DIR="$HOME/.zen"
fi

info()    { echo "  • $*"; }
success() { echo "  ✓ $*"; }
warn()    { echo "  ⚠ $*" >&2; }
error()   { echo "  ✗ $*" >&2; }

if [[ ! -f "$DOTFILES_ZEN/userChrome.css" || ! -f "$DOTFILES_ZEN/user.js" ]]; then
    error "Zen chrome files not found in $DOTFILES_ZEN"
    exit 1
fi

if [[ ! -f "$ZEN_DIR/profiles.ini" ]]; then
    error "No Zen profile found at $ZEN_DIR/profiles.ini"
    info "Launch Zen Browser once so it creates a profile, then run this script again."
    exit 1
fi

# Resolve the default profile path. Handles both the [ProfileN] sections
# (Default=1) and the [Install...] section Firefox/Zen writes with the
# default profile's path. Falls back to the last listed profile path.
PROFILE_REL="$(awk -F= '
    /^\[/ { section = $0 }
    section ~ /^\[Install/ && /^Default=/ && $2 != "" { install_default = $2 }
    /^\[Profile/ { in_profile = 1; path = ""; is_default = 0 }
    in_profile && /^Path=/ { path = $2 }
    in_profile && /^Default=1/ { is_default = 1 }
    in_profile && /^$/ && is_default && path != "" { profile_default = path }
    END {
        if (install_default != "") { print install_default }
        else if (profile_default != "") { print profile_default }
        else { print path }
    }
' "$ZEN_DIR/profiles.ini")"

if [[ -z "$PROFILE_REL" ]]; then
    error "Could not resolve a profile path from $ZEN_DIR/profiles.ini"
    exit 1
fi

PROFILE_DIR="$ZEN_DIR/$PROFILE_REL"
info "Using profile: $PROFILE_DIR"

mkdir -p "$CACHE_DIR"
touch "$CACHE_CSS"

mkdir -p "$PROFILE_DIR/chrome"

ln -sfn "$DOTFILES_ZEN/user.js" "$PROFILE_DIR/user.js"
ln -sfn "$DOTFILES_ZEN/userChrome.css" "$PROFILE_DIR/chrome/userChrome.css"
ln -sfn "$DOTFILES_ZEN/userContent.css" "$PROFILE_DIR/chrome/userContent.css"
ln -sfn "$CACHE_CSS" "$PROFILE_DIR/chrome/wallust-colors.css"

success "user.js, userChrome.css, and userContent.css linked from $DOTFILES_ZEN"
success "wallust colors linked from $CACHE_CSS"
info "Restart Zen Browser to apply the theme. Regenerate colors with: wallust run <wallpaper>"
