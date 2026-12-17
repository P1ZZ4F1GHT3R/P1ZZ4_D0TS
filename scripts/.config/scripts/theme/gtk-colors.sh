#!/bin/bash

#===============================================================================
# GTK Theme Update
# ~/.config/scripts/theme/gtk-colors.sh
# Description: Updates GTK themes based on current wallpaper folder structure & mode
# Author: saatvik333
# Version: 2.1
# Dependencies: gsettings, sed
#===============================================================================

set -euo pipefail

# Source common utilities
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

# --- Configuration ---
readonly CONFIG_DIR="$HOME/.config"
readonly CACHE_DIR="$HOME/.cache"
readonly WALLPAPER_FILE="$CONFIG_DIR/wallpaper/wallpaper.txt"
readonly GTK_VERSIONS=("3.0" "4.0")

# Grab the mode exported by the master script (default to dark if not set)
readonly MODE="${THEME_MODE:-dark}"

# Capitalize the first letter (light -> Light, dark -> Dark)
readonly MODE_CAP="$(tr '[:lower:]' '[:upper:]' <<< ${MODE:0:1})${MODE:1}" 
readonly COLOR_SCHEME="prefer-$MODE"
readonly PREFER_DARK_VAL=$([[ "$MODE" == "dark" ]] && echo "1" || echo "0")

# Map the folder names to their Colloid suffix
declare -rA THEME_MAP=(
    ["Catppuccin"]="-Catppuccin"
    ["Everforest"]="-Everforest"
    ["Gruvbox"]="-Gruvbox"
    ["Nord"]="-Nord"
    ["Onedark"]="-Dracula"
    ["Black"]=""
    ["Animated"]=""
)

# --- Functions ---
get_wallpaper_folder() {
    validate_file "$WALLPAPER_FILE"
    
    local wallpaper_path
    wallpaper_path=$(<"$WALLPAPER_FILE") || die "Failed to read wallpaper file"
    
    if [[ "$wallpaper_path" =~ Wallpapers/([^/]+) ]]; then
        echo "${BASH_REMATCH[1]}"
    else
        die "Invalid wallpaper path pattern: $wallpaper_path"
    fi
}

resolve_theme_name() {
    local -r folder="${1:-}"
    local suffix=""
    
    # If the folder exists in our map, grab its specific suffix
    if [[ -n "$folder" ]] && [[ -v "THEME_MAP[$folder]" ]]; then
        suffix="${THEME_MAP[$folder]}"
    fi
    
    # Combine Base + Mode + Suffix (e.g., Colloid + Light + -Catppuccin)
    echo "Colloid-${MODE_CAP}${suffix}"
}

verify_theme_installation() {
    local -r theme="${1:?Theme name required}"
    local -ra theme_paths=(
        "$HOME/.themes/$theme"
        "$HOME/.local/share/themes/$theme"
        "/usr/share/themes/$theme"
    )
    
    for path in "${theme_paths[@]}"; do
        [[ -d "$path" ]] && return 0
    done
    
    die "Theme not installed: '$theme'"
}

update_gtk_settings() {
    local -r theme="$1"
    
    gsettings set org.gnome.desktop.interface gtk-theme "$theme" || die "Failed to set GTK theme"
    gsettings set org.gnome.desktop.interface color-scheme "$COLOR_SCHEME" || die "Failed to set color scheme"
}

set_ini_value() {
    local -r file="$1"
    local -r section="$2"
    local -r key="$3"
    local -r value="$4"
    
    [[ -f "$file" ]] || touch "$file"
    
    if grep -q "^\[$section\]" "$file"; then
        if grep -q "^$key=" "$file"; then
            sed -i "/^\[$section\]/,/^\[/ s/^$key=.*/$key=$value/" "$file"
        else
            sed -i "/^\[$section\]/a $key=$value" "$file"
        fi
    else
        printf '\n[%s]\n%s=%s\n' "$section" "$key" "$value" >>"$file"
    fi
}

manage_gtk_config() {
    local -r version="$1"
    local -r theme="$2"
    local -r config_file="$CONFIG_DIR/gtk-$version/settings.ini"
    
    ensure_directory "$(dirname "$config_file")"
    
    set_ini_value "$config_file" "Settings" "gtk-theme-name" "$theme"
    
    # Set the prefer-dark-theme flag based on our calculated value (1 or 0)
    set_ini_value "$config_file" "Settings" "gtk-application-prefer-dark-theme" "$PREFER_DARK_VAL"
}

manage_symlinks() {
    local -r theme="$1"
    local target_dir=""
    local -r gtk4_dir="$CONFIG_DIR/gtk-4.0"
    
    declare -A links=(
        ["$gtk4_dir/gtk.css"]="gtk-4.0/gtk.css"
        ["$gtk4_dir/gtk-dark.css"]="gtk-4.0/gtk-dark.css"
        ["$gtk4_dir/assets"]="gtk-4.0/assets"
        ["$CONFIG_DIR/assets"]="assets"
    )
    
    # Find theme directory
    local -ra theme_paths=(
        "$HOME/.themes/$theme"
        "$HOME/.local/share/themes/$theme"
        "/usr/share/themes/$theme"
    )
    
    for path in "${theme_paths[@]}"; do
        if [[ -d "$path" ]]; then
            target_dir="$path"
            break
        fi
    done
    
    [[ -n "$target_dir" ]] || die "Theme assets not found: $theme"
    
    # Create symlinks
    for link in "${!links[@]}"; do
        local target="$target_dir/${links[$link]}"
        [[ -e "$target" ]] || continue
        
        ensure_directory "$(dirname "$link")"
        ln -sfn "$target" "$link" && log_info "Created symlink: ${link##*/}"
    done
}

update_xsettingsd() {
    local -r theme="$1"
    local -r config_file="$CONFIG_DIR/xsettingsd/xsettingsd.conf"
    
    [[ -f "$config_file" ]] || return 0
    
    sed -i "s/Net\/ThemeName \".*\"/Net\/ThemeName \"$theme\"/" "$config_file" || \
        log_warn "Failed to update xsettingsd config"
}

# Rebuild the Colloid themes from the wallust-generated palette
# (~/.local/share/colloid-src/src/sass/_color-palette-wallust.scss, rendered
# by wallust before this script runs). Colloid bakes palette colors into its
# compiled CSS, so without a rebuild GTK apps like Thunar keep showing the
# colors of whatever wallpaper was active at the last build. Hash-gated so
# unchanged palettes cost nothing.
rebuild_colloid_theme() {
    local -r colloid_src="$HOME/.local/share/colloid-src"
    local -r palette_file="$colloid_src/src/sass/_color-palette-wallust.scss"
    local -r hash_file="$HOME/.cache/colloid-wallust.hash"
    
    [[ -d "$colloid_src" && -f "$palette_file" ]] || return 0
    command -v sassc >/dev/null 2>&1 || { log_warn "sassc not found; skipping Colloid rebuild"; return 1; }
    
    local new_hash old_hash build_log
    build_log="$CACHE_DIR/colloid-build.log"
    new_hash=$(sha256sum "$palette_file" | awk '{print $1}')
    old_hash=""
    [[ -f "$hash_file" ]] && old_hash="$(<"$hash_file")"
    [[ "$new_hash" == "$old_hash" ]] && return 0
    
    log_info "Wallust palette changed; rebuilding Colloid GTK themes"
    if (
        cd "$colloid_src" || exit 1
        ./build.sh >"$build_log" 2>&1 &&
        ./install.sh -t default -c light >>"$build_log" 2>&1 &&
        ./install.sh -t default -c dark >>"$build_log" 2>&1
    ); then
        echo "$new_hash" >"$hash_file"
        log_success "Colloid themes rebuilt with the wallust palette"
        live_reload_gtk || restart_thunar
    else
        log_warn "Colloid rebuild failed; keeping the previously installed themes"
        log_warn "Build output saved to $build_log"
        return 1
    fi
}

# Running GTK apps restyle live when org.gnome.desktop.interface gtk-theme
# changes: on Wayland GTK reads that key through xdg-desktop-portal, which
# broadcasts SettingChanged to every client — no xsettings daemon needed.
# A Colloid rebuild keeps the same theme name, so briefly toggle the theme to
# force the portal to emit a change and make running apps reload the new CSS.
live_reload_gtk() {
    command -v gsettings >/dev/null 2>&1 || return 1
    pgrep -x xdg-desktop-portal-gtk >/dev/null 2>&1 || return 1

    local -r current_theme="$(gsettings get org.gnome.desktop.interface gtk-theme | tr -d "'")"
    [[ -n "$current_theme" ]] || return 1

    log_info "Nudging GTK theme to live-reload running apps"
    gsettings set org.gnome.desktop.interface gtk-theme "default" || return 1
    gsettings set org.gnome.desktop.interface gtk-theme "$current_theme" || {
        restart_thunar
        return 1
    }
}

main() {
    local current_theme target_theme wallpaper_folder
    
    # Get current state
    current_theme=$(gsettings get org.gnome.desktop.interface gtk-theme | tr -d "'") || \
        die "Failed to get current GTK theme"
    
    wallpaper_folder=$(get_wallpaper_folder)
    target_theme=$(resolve_theme_name "$wallpaper_folder")
    
    [[ -n "$target_theme" ]] || die "Failed to resolve theme name"
    
    # Pick up new palette colors before the possibly-identical theme name
    # would trigger the early exit below.
    if ! rebuild_colloid_theme; then
        log_warn "Continuing with the previously built Colloid themes"
    fi
    
    # Skip if already using target theme
    if [[ "$current_theme" == "$target_theme" ]]; then
        log_info "Already using theme: $target_theme"
        exit 0
    fi
    
    # Apply theme changes
    verify_theme_installation "$target_theme"
    update_gtk_settings "$target_theme"
    
    for version in "${GTK_VERSIONS[@]}"; do
        manage_gtk_config "$version" "$target_theme"
    done
    
    manage_symlinks "$target_theme"
    update_xsettingsd "$target_theme"
    
    # Verify changes
    local new_theme
    new_theme=$(gsettings get org.gnome.desktop.interface gtk-theme | tr -d "'") || \
        die "Failed to verify theme change"
    
    [[ "$new_theme" == "$target_theme" ]] || die "Theme verification failed"
      
    log_success "Theme successfully updated to $target_theme ($MODE mode)"
}

# --- Script Entry Point ---
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi