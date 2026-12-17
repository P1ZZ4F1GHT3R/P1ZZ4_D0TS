#!/bin/bash

#===============================================================================
# Volume, Brightness & Media Control
# Description: Controls system volume, brightness, and media playback
# Dependencies: pactl, brightnessctl, playerctl
#===============================================================================

set -euo pipefail

# Source common utilities (keep this if you still have the lib file)
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

# --- Configuration ---
readonly VOLUME_STEP=5
readonly BRIGHTNESS_STEP=5
readonly MAX_VOLUME=100

# --- Volume Functions ---
get_volume() {
    pactl get-sink-volume @DEFAULT_SINK@ | grep -Po '[0-9]{1,3}(?=%)' | head -1
}

# --- Control Functions ---
volume_up() {
    pactl set-sink-mute @DEFAULT_SINK@ 0
    local current_volume
    current_volume=$(get_volume)
    
    if (( current_volume + VOLUME_STEP > MAX_VOLUME )); then
        pactl set-sink-volume @DEFAULT_SINK@ "${MAX_VOLUME}%"
    else
        pactl set-sink-volume @DEFAULT_SINK@ "+${VOLUME_STEP}%"
    fi
}

volume_down() {
    pactl set-sink-volume @DEFAULT_SINK@ "-${VOLUME_STEP}%"
}

volume_mute() {
    pactl set-sink-mute @DEFAULT_SINK@ toggle
}

mic_mute() {
    pactl set-source-mute @DEFAULT_SOURCE@ toggle
}

brightness_up() {
    brightnessctl set "${BRIGHTNESS_STEP}%+"
}

brightness_down() {
    brightnessctl set "${BRIGHTNESS_STEP}%-"
}

# --- Media Control ---
# Mirrors Variables.pickActivePlayer in the quickshell config so the media
# keys always act on the player shown in the notch widget:
#   1. Spotify, if it is currently playing
#   2. the first player that is currently playing
#   3. Spotify
#   4. the first player
pick_active_player() {
    local players player
    players=$(playerctl -l 2>/dev/null) || return 1
    [ -z "$players" ] && return 1

    while IFS= read -r player; do
        case "$player" in
            spotify*)
                [ "$(playerctl -p "$player" status 2>/dev/null)" = "Playing" ] && { echo "$player"; return 0; }
                ;;
        esac
    done <<< "$players"

    while IFS= read -r player; do
        [ "$(playerctl -p "$player" status 2>/dev/null)" = "Playing" ] && { echo "$player"; return 0; }
    done <<< "$players"

    while IFS= read -r player; do
        case "$player" in
            spotify*) echo "$player"; return 0 ;;
        esac
    done <<< "$players"

    echo "$players" | head -1
}

media_action() {
    local player
    player=$(pick_active_player) || return 0
    playerctl -p "$player" "$1"
}

next_track() {
    media_action next
}

prev_track() {
    media_action previous
}

play_pause() {
    media_action play-pause
}

main() {
    local -r action="${1:-}"
    
    case "$action" in
        volume_up) volume_up ;;
        volume_down) volume_down ;;
        volume_mute) volume_mute ;;
        mic_mute) mic_mute ;;
        brightness_up) brightness_up ;;
        brightness_down) brightness_down ;;
        next_track) next_track ;;
        prev_track) prev_track ;;
        play_pause) play_pause ;;
        *)
            echo "Usage: $0 {volume_up|volume_down|volume_mute|mic_mute|brightness_up|brightness_down|next_track|prev_track|play_pause}"
            exit 1
            ;;
    esac
}

# --- Script Entry Point ---
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi