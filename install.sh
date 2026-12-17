#!/usr/bin/env bash

set -uo pipefail

RESET="\033[0m"
BOLD="\033[1m"
DIM="\033[2m"
RED="\033[1;31m"
GREEN="\033[1;32m"
YELLOW="\033[1;33m"
BLUE="\033[1;34m"
MAGENTA="\033[1;35m"
CYAN="\033[1;36m"
WHITE="\033[1;37m"

UI_TERMINAL=false
if [[ -t 0 && -t 1 ]]; then
    UI_TERMINAL=true
fi

info()    { echo -e "${CYAN}  •${RESET} $*"; }
success() { echo -e "${GREEN}  ✓${RESET} $*"; }
warn()    { echo -e "${YELLOW}  ⚠${RESET}  $*"; }
error()   { echo -e "${RED}  ✗${RESET} $*" >&2; }
step()    { echo -e "\n${BOLD}${BLUE}▶ $*${RESET}"; }
header() {
    echo -e "\n${BOLD}${MAGENTA}══════════════════════════════════════${RESET}"
    echo -e "${BOLD}${MAGENTA}  $*${RESET}"
    echo -e "${BOLD}${MAGENTA}══════════════════════════════════════${RESET}"
}

# stdout is later mirrored through tee for the log, which turns its file
# descriptor into a pipe.  Capture the original terminal state before that
# redirection so interactive menus remain available during installation.
ui_is_interactive() { [[ "$UI_TERMINAL" == true ]]; }

restore_terminal() {
    printf '\e[?25h' 2>/dev/null || true
    stty echo icanon 2>/dev/null || true
}

# Read one key and normalize terminal escape sequences.  This keeps the
# installer dependency-free while providing the same arrow-key interaction as
# a full-screen TUI.
read_key() {
    local key="" rest=""
    IFS= read -rsn1 key 2>/dev/null
    if [[ "$key" == $'\x1b' ]]; then
        read -rsn2 -t 0.05 rest 2>/dev/null || true
        case "$rest" in
            '[A'|OA) printf 'UP\n' ;;
            '[B'|OB) printf 'DOWN\n' ;;
            '[C'|OC) printf 'RIGHT\n' ;;
            '[D'|OD) printf 'LEFT\n' ;;
            *) printf 'ESC\n' ;;
        esac
    elif [[ -z "$key" || "$key" == $'\n' || "$key" == $'\r' ]]; then
        printf 'ENTER\n'
    elif [[ "$key" == ' ' ]]; then
        printf 'SPACE\n'
    else
        printf '%s\n' "$key"
    fi
}

# Sets MENU_INDEX (zero-based) when an item is chosen.  Number keys, arrows,
# j/k, Enter, and Space all work; Esc/q cancels with a non-zero return.
ui_menu() {
    local title="$1" description="$2"
    shift 2
    local -a items=("$@")
    local selected=0 key item_index

    ui_is_interactive || return 1
    printf '\e[?25l'
    while true; do
        clear
        printf '%b\n' "${BOLD}${MAGENTA}"
        cat << 'EOF'

██████╗  ██╗███████╗███████╗██╗  ██╗        ██████╗  ██████╗ ████████╗███████╗
██╔══██╗███║╚══███╔╝╚══███╔╝██║  ██║        ██╔══██╗██╔═████╗╚══██╔══╝██╔════╝
██████╔╝╚██║  ███╔╝   ███╔╝ ███████╗        ██║  ██║██║██╔██║   ██║   ███████╗
██╔═══╝  ██║ ███╔╝   ███╔╝  ╚════██║        ██║  ██║████╔╝██║   ██║   ╚════██║
██║      ██║███████╗███████╗     ██║███████╗██████╔╝╚██████╔╝   ██║   ███████║
╚═╝      ╚═╝╚══════╝╚══════╝     ╚═╝╚══════╝╚═════╝  ╚═════╝    ╚═╝   ╚══════╝

EOF
        printf '%b\n' "${RESET}${BOLD}${MAGENTA}  $title${RESET}"
        printf '%b\n\n' "${BOLD}${MAGENTA}══════════════════════════════════════════════════════════════${RESET}"
        [[ -n "$description" ]] && printf '%b\n\n' "${DIM}  $description${RESET}"
        printf '%b\n' "${DIM}  ↑/↓ or j/k to move • Enter/Space to select • q to go back${RESET}"
        printf '\n'
        for item_index in "${!items[@]}"; do
            if (( item_index == selected )); then
                printf '%b\n' "${BOLD}${CYAN}  ▸ ${items[$item_index]}${RESET}"
            else
                printf '    %s\n' "${items[$item_index]}"
            fi
        done

        key="$(read_key)"
        case "$key" in
            UP|k|K) selected=$(( (selected + ${#items[@]} - 1) % ${#items[@]} )) ;;
            DOWN|j|J) selected=$(( (selected + 1) % ${#items[@]} )) ;;
            [1-9])
                item_index=$((key - 1))
                if (( item_index < ${#items[@]} )); then
                    MENU_INDEX="$item_index"
                    restore_terminal
                    return 0
                fi
                ;;
            ENTER|SPACE)
                MENU_INDEX="$selected"
                restore_terminal
                return 0
                ;;
            ESC|q|Q)
                restore_terminal
                return 1
                ;;
        esac
    done
}

confirm() {
    local question="$1" default="${2:-n}" reply key selected=1
    [[ "$default" == y ]] && selected=0

    # Keep piped/non-interactive use compatible with the original y/n prompt.
    if ! ui_is_interactive; then
        local prompt
        [[ "$default" == y ]] && prompt="${BOLD}[Y/n]${RESET}" || prompt="${BOLD}[y/N]${RESET}"
        while true; do
            echo -en "\n${YELLOW}  ?${RESET}  $question $prompt: "
            read -r reply
            reply="${reply:-$default}"
            case "$reply" in
                y|Y|yes|YES) return 0 ;;
                n|N|no|NO) return 1 ;;
                *) echo -e "${RED}  Please answer y or n.${RESET}" ;;
            esac
        done
    fi

    printf '\n%b\n' "${YELLOW}  ?${RESET}  $question"
    printf '\e[?25l'
    while true; do
        if (( selected == 0 )); then
            printf '\r\033[K    %b  %b' "${BOLD}${GREEN}[ Yes ]${RESET}" "${DIM}  No ${RESET}"
        else
            printf '\r\033[K    %b  %b' "${DIM}  Yes ${RESET}" "${BOLD}${GREEN}[ No ]${RESET}"
        fi
        key="$(read_key)"
        case "$key" in
            LEFT|UP|h|H|k|K|y|Y) selected=0 ;;
            RIGHT|DOWN|l|L|j|J|n|N) selected=1 ;;
            ENTER|SPACE) restore_terminal; printf '\n'; (( selected == 0 )) && return 0 || return 1 ;;
            ESC|q|Q) restore_terminal; printf '\n'; return 1 ;;
        esac
    done
}

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$REPO_ROOT" || exit 1
INSTALL_USER="$(id -un)"
BACKUP_ROOT="$HOME/.dotfiles-backup"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
CONFIG_BACKUP="$BACKUP_ROOT/config-$TIMESTAMP"
INSTALL_LOG="$HOME/hyprland-install-$TIMESTAMP.log"

SCRIPTS_DIR="$REPO_ROOT/scripts/.config/scripts"
STOWALL="$SCRIPTS_DIR/system/stowall.sh"
STOWALLINSTALL="$SCRIPTS_DIR/system/stowall-install.sh"
QUICKSHELL_PAM_SOURCE="$REPO_ROOT/quickshell_pam"
AUTOLOGIN_SOURCE="$REPO_ROOT/autologin.conf"

FAILED_PACKAGES=()
FAILED_STEPS=()
TEMP_DIRS=()

# Defined once so the installer dashboard can show the exact plan before any
# system change is made.  The installation flow below uses these same arrays.
BASE_PACKAGES=(
    git base-devel stow rsync curl wget tar ripgrep pacman-contrib
    sassc gtk-engine-murrine gnome-themes-extra
)
PACMAN_PACKAGES=(
    bash zsh thunar fastfetch yazi btop ghostty awww vscodium
    sddm python python-pip quickshell qt6ct noto-fonts
    imagemagick hyprland hyprlock hypridle hyprpicker nwg-displays nwg-look
    brightnessctl power-profiles-daemon ttf-dejavu-nerd fzf pkgfile
    xdg-desktop-portal-hyprland jq playerctl pamixer wl-clipboard
    grim slurp cliphist ffmpeg cava rofi starship thefuck
    pipewire pipewire-pulse wireplumber networkmanager bluez bluez-utils
    udiskie easyeffects gnome-keyring
)
AUR_PACKAGES=(
    wallust sunsetr ttf-material-symbols-variable-git
    waybound pipes-rs papirus-icon-theme fd
    polkit-gnome vicinae
    zen-browser-bin python-pywalfox
)

cleanup_temp_dirs() {
    local temp_dir
    for temp_dir in "${TEMP_DIRS[@]}"; do
        [[ -d "$temp_dir" ]] && rm -rf -- "$temp_dir"
    done
    restore_terminal
}
trap cleanup_temp_dirs EXIT

record_step_failure() {
    FAILED_STEPS+=("$1 (exit code $2)")
}

run_step() {
    local label="$1"
    shift
    local status
    step "$label"
    "$@"
    status=$?
    if (( status == 0 )); then
        success "$label"
        return 0
    fi
    error "$label failed (exit code $status)."
    record_step_failure "$label" "$status"
    return "$status"
}

install_pacman_packages() {
    local package current=0 total=$#
    for package in "$@"; do
        ((current += 1))
        step "[$current/$total] pacman • $package"
        if sudo pacman -S --needed --noconfirm "$package"; then
            success "$package installed or already present"
        else
            error "pacman could not install: $package"
            FAILED_PACKAGES+=("pacman: $package")
        fi
    done
}

install_yay_packages() {
    local package current=0 total=$#
    for package in "$@"; do
        ((current += 1))
        step "[$current/$total] AUR • $package"
        if yay -S --needed --noconfirm "$package"; then
            success "$package installed or already present"
        else
            error "yay could not install: $package"
            FAILED_PACKAGES+=("yay: $package")
        fi
    done
}

run_hyprpm_step() {
    local label="$1"
    shift
    run_step "$label" hyprpm "$@"
}

show_failure_summary() {
    header "Installation summary"
    if (( ${#FAILED_PACKAGES[@]} == 0 )); then
        success "No package installation failures were detected."
    else
        error "The following packages failed to install:"
        printf '  %s\n' "${FAILED_PACKAGES[@]}"
    fi
    if (( ${#FAILED_STEPS[@]} > 0 )); then
        warn "The following non-package steps failed or were incomplete:"
        printf '  %s\n' "${FAILED_STEPS[@]}"
    fi
}

draw_install_dashboard() {
    local os_name cpu_name gpu_name
    os_name="$(. /etc/os-release 2>/dev/null && printf '%s' "${PRETTY_NAME:-Unknown Linux}")"
    cpu_name="$(grep -m1 'model name' /proc/cpuinfo 2>/dev/null | cut -d: -f2 | xargs || true)"
    gpu_name="$(lspci 2>/dev/null | sed -nE '/VGA|3D|Display/{s/.*: //;p;q}' || true)"
    [[ -n "$cpu_name" ]] || cpu_name="Unknown CPU"
    [[ -n "$gpu_name" ]] || gpu_name="Unknown GPU"

    clear
    printf '%b\n' "${BOLD}${CYAN}╔══════════════════════════════════════════════════════════════════════════════════╗${RESET}"
    printf '%b\n' "${BOLD}${CYAN}║                                                                                  ║${RESET}"
    printf '%b\n' "${BOLD}${CYAN}║  ██████╗  ██╗███████╗███████╗██╗  ██╗        ██████╗  ██████╗ ████████╗███████╗  ║${RESET}"
    printf '%b\n' "${BOLD}${CYAN}║  ██╔══██╗███║╚══███╔╝╚══███╔╝██║  ██║        ██╔══██╗██╔═████╗╚══██╔══╝██╔════╝  ║${RESET}"
    printf '%b\n' "${BOLD}${CYAN}║  ██████╔╝╚██║  ███╔╝   ███╔╝ ███████║        ██║  ██║██║██╔██║   ██║   ███████╗  ║${RESET}"
    printf '%b\n' "${BOLD}${CYAN}║  ██╔═══╝  ██║ ███╔╝   ███╔╝  ╚════██║        ██║  ██║████╔╝██║   ██║   ╚════██║  ║${RESET}"
    printf '%b\n' "${BOLD}${CYAN}║  ██║      ██║███████╗███████╗     ██║███████╗██████╔╝╚██████╔╝   ██║   ███████║  ║${RESET}"
    printf '%b\n' "${BOLD}${CYAN}║  ╚═╝      ╚═╝╚══════╝╚══════╝     ╚═╝╚══════╝╚═════╝  ╚═════╝    ╚═╝   ╚══════╝  ║${RESET}"
    printf '%b\n' "${BOLD}${CYAN}║                            Hyprland dotfiles installer                           ║${RESET}"
    printf '%b\n' "${BOLD}${CYAN}╚══════════════════════════════════════════════════════════════════════════════════╝${RESET}"
    printf '\n'
    printf '  %b %-25s %b %s\n' "${BOLD}User:${RESET}" "$INSTALL_USER" "${BOLD}OS:${RESET}" "$os_name"
    printf '  %b %-25s %b %s\n' "${BOLD}CPU:${RESET}" "$cpu_name" "${BOLD}GPU:${RESET}" "$gpu_name"
    printf '  %b %s\n\n' "${BOLD}Install log:${RESET}" "$INSTALL_LOG"
}

show_package_group() {
    local group_name="$1"
    shift
    local package installed_mark
    printf '%b\n' "${BOLD}${BLUE}  $group_name${RESET}"
    for package in "$@"; do
        if pacman -Q "$package" >/dev/null 2>&1; then
            installed_mark="${GREEN}✓${RESET}"
        else
            installed_mark="${DIM}○${RESET}"
        fi
        printf '    %b %s\n' "$installed_mark" "$package"
    done
    printf '\n'
}

show_package_plan() {
    draw_install_dashboard
    printf '%b\n' "${BOLD}${MAGENTA}  Package plan${RESET}"
    printf '%b\n\n' "${DIM}  ✓ installed already • ○ will be installed when available${RESET}"
    show_package_group "Base tools (${#BASE_PACKAGES[@]})" "${BASE_PACKAGES[@]}"
    show_package_group "Official packages (${#PACMAN_PACKAGES[@]})" "${PACMAN_PACKAGES[@]}"
    show_package_group "AUR packages (${#AUR_PACKAGES[@]})" "${AUR_PACKAGES[@]}"
    printf '%b\n' "${BOLD}${BLUE}  Additional actions${RESET}"
    printf '%s\n' \
        '    • Oh My Zsh and zsh-autosuggestions' \
        '    • VSCodium Wallust extension and Hyprland plugins' \
        '    • Colloid GTK themes, Vimix cursor, PAM/SDDM setup' \
        '    • ~/.config backup, username patching, and dotfile stowing'
    printf '\n%b' "${DIM}  No changes have been made. Press any key to return.${RESET}"
    if ui_is_interactive; then
        read_key >/dev/null
    else
        read -r _ || true
    fi
}

run_install_wizard() {
    # Preserve the original prompt-driven flow for piped sessions and other
    # terminals that cannot provide single-key input.
    if ! ui_is_interactive; then
        header "Installation plan"
        info "Base tools: ${#BASE_PACKAGES[@]} • official packages: ${#PACMAN_PACKAGES[@]} • AUR packages: ${#AUR_PACKAGES[@]}"
        info "Run from an interactive terminal to browse the full package dashboard."
        confirm "Ready to begin?" y
        return $?
    fi

    while true; do
        if ! ui_menu \
            "P1ZZ4_D0TS installation" \
            "Review exactly what will run before the installer changes your system." \
            "Review package plan" \
            "Begin installation" \
            "Cancel and return"; then
            return 1
        fi
        case "$MENU_INDEX" in
            0) show_package_plan ;;
            1) return 0 ;;
            2) return 1 ;;
        esac
    done
}

install_dotfiles() {
exec > >(tee -a "$INSTALL_LOG") 2>&1

clear
echo -e "${BOLD}${MAGENTA}"
cat << 'EOF'

██████╗  ██╗███████╗███████╗██╗  ██╗        ██████╗  ██████╗ ████████╗███████╗
██╔══██╗███║╚══███╔╝╚══███╔╝██║  ██║        ██╔══██╗██╔═████╗╚══██╔══╝██╔════╝
██████╔╝╚██║  ███╔╝   ███╔╝ ███████║        ██║  ██║██║██╔██║   ██║   ███████╗
██╔═══╝  ██║ ███╔╝   ███╔╝  ╚════██║        ██║  ██║████╔╝██║   ██║   ╚════██║
██║      ██║███████╗███████╗     ██║███████╗██████╔╝╚██████╔╝   ██║   ███████║
╚═╝      ╚═╝╚══════╝╚══════╝     ╚═╝╚══════╝╚═════╝  ╚═════╝    ╚═╝   ╚══════╝

EOF
echo -e "${RESET}"
echo -e "${DIM}  dotfiles installer  •  $(date '+%Y-%m-%d %H:%M:%S')${RESET}"
echo -e "${DIM}  log: $INSTALL_LOG${RESET}"

header "Pre-flight checks"
step "Verifying environment..."

if ! command -v pacman >/dev/null 2>&1; then
    error "Not running on Arch Linux (pacman not found). Exiting."
    exit 1
fi
success "Arch Linux detected"

if ! command -v sudo >/dev/null 2>&1; then
    error "sudo was not found. Install sudo and run this script again."
    exit 1
fi
success "sudo found"

if [[ ! -f "$STOWALL" ]]; then
    error "stowall.sh not found at: $STOWALL"
    info "Make sure you're running this script from the repository root."
    exit 1
fi
success "stowall.sh found"

if [[ ! -f "$STOWALLINSTALL" ]]; then
    error "stowall-install.sh not found at: $STOWALLINSTALL"
    exit 1
fi
success "stowall-install.sh found"

if [[ "$EUID" -eq 0 ]]; then
    error "Don't run this script as root or with sudo."
    exit 1
fi
success "Running as regular user: ${WHITE}${INSTALL_USER}${RESET}"

if ! run_install_wizard; then
    info "Aborted. Nothing was changed."
    return 0
fi

draw_install_dashboard
header "Installation starting"
info "Plan approved. Actions and package progress are shown below."

header "System update"
if confirm "Update the system now? (recommended)" y; then
    run_step "Updating official packages with pacman" sudo pacman -Syu --noconfirm || true
    if command -v yay >/dev/null 2>&1; then
        run_step "Updating AUR packages with yay" yay -Syu --noconfirm || true
    else
        info "yay is not installed yet; its update will be available after installation."
    fi
    if command -v hyprpm >/dev/null 2>&1; then
        run_step "Updating Hyprland plugin headers with hyprpm" hyprpm update || true
    else
        info "hyprpm is not installed yet; plugin headers will be updated later."
    fi
else
    warn "Skipping system update. Packages may be stale."
fi

header "Standard user directories"
STANDARD_DIRECTORIES=(
    "$HOME/Desktop"
    "$HOME/Documents"
    "$HOME/Downloads"
    "$HOME/Music"
    "$HOME/Pictures"
    "$HOME/Pictures/Wallpapers"
    "$HOME/Pictures/Screenshots"
    "$HOME/Videos"
    "$HOME/Images"
    "$HOME/Images/Wallpapers"
    "$HOME/Images/Screenshots"
    "$HOME/.cache"
    "$HOME/.cache/wallpaper_picker/thumbs"
)

if mkdir -p "${STANDARD_DIRECTORIES[@]}"; then
    success "Created standard user directories"
else
    error "Could not create one or more standard user directories."
    record_step_failure "Creating standard user directories" 1
fi

header "Base tools"
step "The following base tools will be installed:"
printf '    %s\n' "${BASE_PACKAGES[@]}"
install_pacman_packages "${BASE_PACKAGES[@]}"

header "AUR helper — yay"
if command -v yay >/dev/null 2>&1; then
    success "yay is already installed ($(yay --version | head -1))"
else
    warn "yay is not installed."
    if confirm "Install yay from the AUR?" y; then
        YAY_TMP="$(mktemp -d -t p1zz4-dots-yay.XXXXXX)"
        TEMP_DIRS+=("$YAY_TMP")
        if git clone --depth 1 https://aur.archlinux.org/yay.git "$YAY_TMP/yay"; then
            if (cd "$YAY_TMP/yay" && makepkg -si --noconfirm); then
                success "yay installed"
            else
                error "yay could not be built or installed."
                record_step_failure "Installing yay" 1
            fi
        else
            error "Could not clone the yay AUR repository."
            record_step_failure "Cloning yay" 1
        fi
    else
        warn "Skipping yay. AUR packages will not be installed."
    fi
fi

header "Official packages (pacman)"
step "The following official packages will be installed:"
printf '    %s\n' "${PACMAN_PACKAGES[@]}"
install_pacman_packages "${PACMAN_PACKAGES[@]}"

header "VSCodium theme"
if command -v codium >/dev/null 2>&1; then
    run_step "Installing the Wallust theme extension for VSCodium" \
        codium --install-extension saatvik333.wallust-theme || true
else
    error "codium was not found; could not install the Wallust VSCodium extension."
    record_step_failure "Installing the Wallust VSCodium extension" 1
fi

header "Default shell"
ZSH_PATH="$(command -v zsh || true)"
if [[ -z "$ZSH_PATH" ]]; then
    error "zsh was not found; the default shell was not changed."
    record_step_failure "Setting zsh as the default shell" 1
elif ! command -v chsh >/dev/null 2>&1; then
    error "chsh was not found; the default shell was not changed."
    record_step_failure "Setting zsh as the default shell" 1
else
    CURRENT_LOGIN_SHELL="$(getent passwd "$INSTALL_USER" 2>/dev/null | cut -d: -f7)"
    if [[ "$CURRENT_LOGIN_SHELL" == "$ZSH_PATH" ]]; then
        success "zsh is already the default shell for $INSTALL_USER"
    elif chsh -s "$ZSH_PATH" "$INSTALL_USER"; then
        success "Set zsh as the default shell for $INSTALL_USER"
    else
        error "Could not set zsh as the default shell for $INSTALL_USER."
        record_step_failure "Setting zsh as the default shell" 1
    fi
fi

header "Oh My Zsh"
if [[ -f "$HOME/.oh-my-zsh/oh-my-zsh.sh" ]]; then
    success "Oh My Zsh is already installed"
else
    OH_MY_ZSH_INSTALLER="$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
    if [[ -n "$OH_MY_ZSH_INSTALLER" ]] &&
        RUNZSH=no CHSH=no sh -c "$OH_MY_ZSH_INSTALLER"; then
        success "Installed Oh My Zsh"
    else
        error "Could not install Oh My Zsh."
        record_step_failure "Installing Oh My Zsh" 1
    fi
fi

header "Zsh autosuggestions"
ZSH_CUSTOM_DIR="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
ZSH_AUTOSUGGESTIONS_DIR="$ZSH_CUSTOM_DIR/plugins/zsh-autosuggestions"
if [[ -d "$ZSH_AUTOSUGGESTIONS_DIR" ]]; then
    success "zsh-autosuggestions is already installed"
elif mkdir -p "$(dirname "$ZSH_AUTOSUGGESTIONS_DIR")" &&
    sudo git clone https://github.com/zsh-users/zsh-autosuggestions "$ZSH_AUTOSUGGESTIONS_DIR" &&
    sudo chown -R "$INSTALL_USER:$(id -gn "$INSTALL_USER")" "$ZSH_AUTOSUGGESTIONS_DIR"; then
    success "Installed zsh-autosuggestions"
else
    error "Could not install zsh-autosuggestions."
    record_step_failure "Installing zsh-autosuggestions" 1
fi

header "AUR packages (yay)"
if command -v yay >/dev/null 2>&1; then
    step "The following AUR packages will be installed:"
    printf '    %s\n' "${AUR_PACKAGES[@]}"
    install_yay_packages "${AUR_PACKAGES[@]}"
else
    warn "yay is not available — skipping AUR packages."
fi

header "Hyprland plugins"
if command -v hyprpm >/dev/null 2>&1; then
    run_hyprpm_step "Updating Hyprpm headers" update || true
    run_hyprpm_step "Adding dynamic-cursors plugin" add https://github.com/virtcode/hypr-dynamic-cursors || true
    run_hyprpm_step "Enabling dynamic-cursors plugin" enable dynamic-cursors || true
    run_hyprpm_step "Adding scrolloverview plugin" add https://github.com/yayuuu/hyprland-scroll-overview || true
    run_hyprpm_step "Enabling scrolloverview plugin" enable scrolloverview || true
    run_hyprpm_step "Adding hyprglass plugin" add https://github.com/hyprnux/hyprglass || true
    run_hyprpm_step "Enabling hyprglass plugin" enable hyprglass || true
else
    warn "hyprpm is not installed; skipping Hyprland plugin setup."
fi

header "GTK themes — regular Colloid Light and Dark"
COLLOID_INSTALLED=0
if confirm "Build and install regular Colloid Light and Dark themes?" y; then
    COLLOID_TMP="$(mktemp -d -t p1zz4-dots-colloid.XXXXXX)"
    TEMP_DIRS+=("$COLLOID_TMP")
    if git clone --depth 1 https://github.com/vinceliuice/Colloid-gtk-theme.git "$COLLOID_TMP/Colloid-gtk-theme"; then
        if (
            cd "$COLLOID_TMP/Colloid-gtk-theme" || exit 1
            ./install.sh -t default -c light
            ./install.sh -t default -c dark
        ); then
            success "Regular Colloid Light and Dark themes installed"
            COLLOID_INSTALLED=1
        else
            error "Colloid Light/Dark theme installation failed."
            record_step_failure "Installing Colloid Light/Dark themes" 1
        fi
    else
        error "Could not clone the Colloid GTK theme repository."
        record_step_failure "Cloning Colloid GTK theme" 1
    fi
else
    warn "Skipping Colloid themes."
fi

header "Default GTK theme"
set_default_colloid_theme() {
    gsettings set org.gnome.desktop.interface gtk-theme "Colloid-Dark" &&
        gsettings set org.gnome.desktop.interface color-scheme "prefer-dark"
}

if (( COLLOID_INSTALLED == 1 )) && command -v gsettings >/dev/null 2>&1; then
    run_step "Setting Colloid-Dark as the default GTK theme" set_default_colloid_theme || true
elif (( COLLOID_INSTALLED == 1 )); then
    warn "gsettings was not found; Colloid-Dark could not be selected automatically."
    record_step_failure "Setting Colloid-Dark as the default GTK theme" 1
else
    info "Colloid was skipped, so the default GTK theme was not changed."
fi

header "Hyprcursor — Vimix"
CURSOR_URL="https://github.com/ericbrand97/vimix-cursors/releases/download/hyprcursors-v0.1/vimix-hyprcursors-v0.1.tar.gz"
if confirm "Install the Vimix hyprcursor theme?" y; then
    CURSOR_TMP="$(mktemp -d -t p1zz4-dots-vimix.XXXXXX)"
    TEMP_DIRS+=("$CURSOR_TMP")
    CURSOR_ARCHIVE="$CURSOR_TMP/vimix-hyprcursors-v0.1.tar.gz"
    CURSOR_SOURCE="$CURSOR_TMP/Vimix Hyprcursors - Dark"
    CURSOR_USER_DIR="$HOME/.local/share/icons/Vimix"
    CURSOR_SYSTEM_DIR="/usr/share/icons/Vimix"
    if curl -fL "$CURSOR_URL" -o "$CURSOR_ARCHIVE" &&
        tar -xzf "$CURSOR_ARCHIVE" -C "$CURSOR_TMP"; then
        if [[ -d "$CURSOR_SOURCE" ]] &&
            mkdir -p "$CURSOR_USER_DIR" &&
            cp -a "$CURSOR_SOURCE"/. "$CURSOR_USER_DIR/" &&
            sudo install -d "$CURSOR_SYSTEM_DIR" &&
            sudo cp -r "$CURSOR_SOURCE"/. "$CURSOR_SYSTEM_DIR/" &&
            sudo chmod -R a+rX "$CURSOR_SYSTEM_DIR"; then
            success "Vimix installed in $HOME/.local/share/icons/Vimix and /usr/share/icons/Vimix"
        else
            error "Vimix was downloaded but could not be installed in the icon directories."
            record_step_failure "Installing Vimix hyprcursor theme" 1
        fi
    else
        error "Could not download or unpack the Vimix hyprcursor theme."
        record_step_failure "Downloading Vimix hyprcursor theme" 1
    fi
else
    warn "Skipping Vimix hyprcursor theme."
fi

header "System authentication files"
if [[ -f "$QUICKSHELL_PAM_SOURCE" ]]; then
    step "Installing quickshell_pam to /etc/pam.d/quickshell_pam"
    if sudo install -Dm644 "$QUICKSHELL_PAM_SOURCE" /etc/pam.d/quickshell_pam; then
        success "quickshell_pam installed"
    else
        error "Could not install quickshell_pam."
        record_step_failure "Installing quickshell_pam" 1
    fi
else
    error "quickshell_pam was not found at $QUICKSHELL_PAM_SOURCE"
    record_step_failure "Installing quickshell_pam" 1
fi

if [[ -f "$AUTOLOGIN_SOURCE" ]]; then
    if confirm "Enable SDDM autologin for $INSTALL_USER?" n; then
        AUTOLOGIN_TMP="$(mktemp -t p1zz4-dots-autologin.XXXXXX)"
        TEMP_DIRS+=("$AUTOLOGIN_TMP")
        if sed -e "s/^User=.*/User=$INSTALL_USER/" \
            -e "s/p1zz4fighter/$INSTALL_USER/g" \
            -e "s/p1zz4f1ght3r/$INSTALL_USER/g" \
            "$AUTOLOGIN_SOURCE" > "$AUTOLOGIN_TMP" &&
            sudo install -Dm644 "$AUTOLOGIN_TMP" /etc/sddm.conf.d/autologin.conf; then
            success "SDDM autologin enabled for $INSTALL_USER"
        else
            error "Could not install the SDDM autologin configuration."
            record_step_failure "Installing SDDM autologin configuration" 1
        fi
    else
        info "SDDM autologin skipped."
    fi
else
    warn "autologin.conf was not found; skipping SDDM autologin."
fi

header "Backing up ~/.config"
if [[ -d "$HOME/.config" ]]; then
    step "Saving the current ~/.config to $CONFIG_BACKUP"
    if mkdir -p "$BACKUP_ROOT" && cp -a "$HOME/.config" "$CONFIG_BACKUP"; then
        success "Backup saved at: $CONFIG_BACKUP"
        info "To restore later: ${DIM}rm -rf ~/.config && mv $CONFIG_BACKUP ~/.config${RESET}"
    else
        error "Could not back up ~/.config. Stowing will not run."
        record_step_failure "Backing up ~/.config" 1
        show_failure_summary
        exit 1
    fi
else
    info "~/.config does not exist yet; creating it."
    mkdir -p "$HOME/.config"
fi

header "Patching local username paths"
step "Replacing old P1ZZ4_D0TS usernames with $INSTALL_USER"
PATCHED_FILES=()
while IFS= read -r target_file; do
    [[ -z "$target_file" ]] && continue
    if sed -i \
        -e "s/p1zz4f1ght3r/$INSTALL_USER/g" \
        -e "s/p1zz4fighter/$INSTALL_USER/g" \
        "$target_file"; then
        PATCHED_FILES+=("${target_file#"$REPO_ROOT/"}")
    else
        warn "Could not patch $target_file"
    fi
done < <(
    if command -v rg >/dev/null 2>&1; then
        rg -l --hidden --no-messages \
            -e 'p1zz4f1ght3r' \
            -e 'p1zz4fighter' \
            "$REPO_ROOT" \
            --glob '!.git/**' \
            --glob '!install.sh' \
            --glob '!autologin.conf' || true
    else
        grep -IlRE \
            --exclude=install.sh \
            --exclude=autologin.conf \
            --exclude-dir=.git \
            'p1zz4f1ght3r|p1zz4fighter' "$REPO_ROOT" || true
    fi
)
if (( ${#PATCHED_FILES[@]} > 0 )); then
    printf '  %s\n' "${PATCHED_FILES[@]}"
    success "Patched local username paths"
else
    info "No repository files needed username patching."
fi

header "Script permissions"
if [[ -d "$SCRIPTS_DIR" ]]; then
    while IFS= read -r -d '' script_file; do
        if [[ "$(head -n 1 "$script_file")" == '#!'* ]]; then
            chmod +x "$script_file"
        fi
    done < <(find "$SCRIPTS_DIR" -type f -print0)
    success "Scripts in $SCRIPTS_DIR marked executable"
else
    warn "Scripts directory not found at $SCRIPTS_DIR"
fi
if chmod +x "$REPO_ROOT/install.sh"; then
    success "install.sh marked executable"
else
    warn "Could not mark install.sh executable"
fi

header "Stowing dotfiles"
step "Running stowall-install.sh — this will copy and symlink the dotfiles"
info "The pre-stow backup is at: ${WHITE}$CONFIG_BACKUP${RESET}"
if "$STOWALLINSTALL"; then
    success "Dotfiles stowed successfully"
else
    error "Stowing failed."
    record_step_failure "Stowing dotfiles" 1
    info "Restore with: ${DIM}rm -rf ~/.config && mv $CONFIG_BACKUP ~/.config${RESET}"
fi

# stowall-install.sh synchronizes ~/.config and may remove untracked runtime
# directories, so create the wallpaper cache directory after stowing.
if mkdir -p "$HOME/.config/wallpaper"; then
    success "Created ~/.config/wallpaper"
else
    error "Could not create ~/.config/wallpaper."
    record_step_failure "Creating ~/.config/wallpaper" 1
fi

header "Zen Browser styling"
if command -v zen-browser >/dev/null 2>&1; then
    run_step "Linking Zen chrome files into the default profile" \
        "$SCRIPTS_DIR/system/zen-setup.sh" || true
else
    info "zen-browser is not installed; skipping Zen styling setup."
fi

# Pywalfox needs its native messaging host registered inside Zen's config
# directory (not ~/.mozilla) so the browser extension can talk to the daemon.
if command -v pywalfox >/dev/null 2>&1 && command -v zen-browser >/dev/null 2>&1; then
    run_step "Registering the Pywalfox native messaging host for Zen" \
        pywalfox install --manifest-path "$HOME/.config/zen/native-messaging-hosts" || true
else
    info "pywalfox or zen-browser missing; skipping native messaging host registration."
fi

show_failure_summary
header "Installation complete"
if (( ${#FAILED_PACKAGES[@]} == 0 && ${#FAILED_STEPS[@]} == 0 )); then
    success "Everything is set up."
else
    warn "Installation finished with warnings. Review the summary above."
fi
echo -e "${DIM}  Full log saved to: $INSTALL_LOG${RESET}"

# Record the result before offering a reboot; a successful reboot request may
# not return to this shell.
write_install_state

echo
if confirm "Everything is done. Reboot now to apply all changes?" n; then
    echo -e "\n${YELLOW}  Rebooting in 3 seconds... (Ctrl+C to cancel)${RESET}"
    sleep 3
    sudo systemctl reboot
else
    info "Reboot skipped."
    echo -e "${DIM}  When you're ready: ${WHITE}sudo systemctl reboot${RESET}"
fi
}

# ============================================================================
# Unified installer and manager
#
# The functions below replace the separate manager.sh entry point.  They keep
# the installer above intact and expose its lifecycle alongside safe update,
# backup, restore, removal, and status actions from one script.
# ============================================================================
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/p1zz4-d0ts"
STATE_FILE="$STATE_DIR/install-state"
UPDATE_CHECK="$SCRIPTS_DIR/system/package-updates.sh"
UPDATE_SERVICE="$SCRIPTS_DIR/system/update-service"
MANAGER_LOG="$HOME/hyprland-manager-$TIMESTAMP.log"

# Keep this list aligned with scripts/.config/scripts/system/stowall.sh.  It is
# deliberately allow-listed so removal can never walk arbitrary files in $HOME.
PACKAGES=(
    "hypr" "wallust" "bash" "btop" "chrome-flags.conf" "code-flags.conf"
    "fastfetch" "ghostty" "quickshell" "scripts" "shell.env" "Thunar"
    "vicinae" "yazi" ".zshenv" ".zshrc" "waybound" "cava" "qt6ct"
)

write_install_state() {
    local commit="not-a-git-clone" result="completed-with-warnings"
    if [[ -d "$REPO_ROOT/.git" ]]; then
        commit="$(git -C "$REPO_ROOT" rev-parse --short HEAD 2>/dev/null || echo unknown)"
    fi
    if (( ${#FAILED_PACKAGES[@]} == 0 && ${#FAILED_STEPS[@]} == 0 )); then
        result="completed"
    fi

    if mkdir -p "$STATE_DIR"; then
        cat > "$STATE_FILE" <<EOF
P1ZZ4_D0TS_COMMIT="$commit"
INSTALLED_AT="$(date --iso-8601=seconds)"
RESULT="$result"
EOF
        success "Saved installation state to $STATE_FILE"
    else
        warn "Could not save installation state to $STATE_FILE"
    fi
}

read_install_state() {
    if [[ -r "$STATE_FILE" ]]; then
        # This file is written by write_install_state above and contains only
        # key/value metadata; display it without evaluating its contents.
        sed -nE 's/^(P1ZZ4_D0TS_COMMIT|INSTALLED_AT|RESULT)="(.*)"$/\1: \2/p' "$STATE_FILE"
    else
        printf 'No completed installation state recorded.\n'
    fi
}

list_backups() {
    BACKUPS=()
    shopt -s nullglob
    local backup
    for backup in "$BACKUP_ROOT"/config-*; do
        [[ -d "$backup" ]] && BACKUPS+=("$backup")
    done
    shopt -u nullglob
}

restore_backup() {
    header "Restore a configuration backup"
    list_backups
    if (( ${#BACKUPS[@]} == 0 )); then
        warn "No config-* backups were found in $BACKUP_ROOT"
        return 0
    fi

    local selected
    echo -e "${DIM}  Available backups:${RESET}"
    select selected in "${BACKUPS[@]##*/}" "Cancel"; do
        if [[ "$selected" == "Cancel" ]]; then
            info "Restore cancelled."
            return 0
        elif [[ -z "$selected" ]]; then
            warn "Please choose a listed backup."
            continue
        fi
        selected="$BACKUP_ROOT/$selected"
        break
    done

    if ! confirm "Restore $selected into ~/.config? Existing files with the same names will be replaced." n; then
        info "Restore cancelled."
        return 0
    fi

    mkdir -p "$HOME/.config"
    cp -a "$selected/." "$HOME/.config/"
    success "Your pre-install configuration has been restored"
}

delete_dotfiles() {
    header "Delete stowed dotfiles"
    warn "This removes only symlinks that point from your home directory into this repository."
    warn "The repository and normal files are left untouched."
    if ! confirm "Remove the managed dotfile symlinks now?" n; then
        info "Deletion cancelled."
        return 0
    fi

    local package source target source_real target_real removed=0
    for package in "${PACKAGES[@]}"; do
        [[ -d "$REPO_ROOT/$package" ]] || continue
        while IFS= read -r -d '' source; do
            target="$HOME/${source#"$REPO_ROOT/$package/"}"
            [[ -L "$target" ]] || continue
            source_real="$(readlink -f -- "$source")"
            target_real="$(readlink -f -- "$target" 2>/dev/null || true)"
            if [[ "$target_real" == "$source_real" ]]; then
                rm -- "$target"
                ((removed += 1))
            fi
        done < <(find "$REPO_ROOT/$package" -type f -print0)
    done

    success "Removed $removed managed symlink(s)"
    if confirm "Restore one of your saved ~/.config backups now?" y; then
        restore_backup
    else
        info "Your backups remain in $BACKUP_ROOT"
    fi
}

check_system_updates() {
    header "Checking for package updates"
    if [[ ! -x "$UPDATE_CHECK" ]]; then
        warn "package-updates.sh is not executable; skipping the package check."
        return 0
    fi

    local update_output update_count
    if ! update_output="$("$UPDATE_CHECK" 2>&1)"; then
        warn "Package update check could not finish. You can still update with pacman."
        info "$update_output"
        return 0
    fi

    update_count="$(sed -nE 's/.*"text"[[:space:]]*:[[:space:]]*"([0-9]+)".*/\1/p' <<< "$update_output" | tail -n 1)"
    if [[ -z "$update_count" ]]; then
        warn "Could not read the package update count."
        return 0
    fi

    if (( update_count > 0 )); then
        info "$update_count package update(s) available."
        if confirm "Update the system before checking the dotfiles repository?" y; then
            if "$UPDATE_SERVICE"; then
                success "System updated"
            else
                warn "One or more update steps failed. Review update-service output above."
            fi
        else
            warn "System update skipped."
        fi
    else
        success "System is up to date"
    fi
}

update_dotfiles() {
    check_system_updates

    header "Checking P1ZZ4_D0TS"
    if [[ ! -d "$REPO_ROOT/.git" ]]; then
        error "Updates require a Git clone of the dotfiles repository."
        return 1
    fi
    if [[ -n "$(git -C "$REPO_ROOT" status --porcelain)" ]]; then
        warn "Local changes were found; refusing to pull so none of your work is overwritten."
        info "Commit, stash, or discard those changes, then run the manager again."
        return 0
    fi

    step "Checking the remote for changes"
    if ! git -C "$REPO_ROOT" fetch --quiet origin; then
        error "Could not contact the remote repository. Check your connection and Git remote."
        return 1
    fi

    local branch local_commit remote_commit
    branch="$(git -C "$REPO_ROOT" symbolic-ref --quiet --short HEAD || true)"
    if [[ -z "$branch" ]]; then
        warn "Detached HEAD detected; skipping repository update."
        return 0
    fi
    local_commit="$(git -C "$REPO_ROOT" rev-parse HEAD)"
    remote_commit="$(git -C "$REPO_ROOT" rev-parse "origin/$branch" 2>/dev/null || true)"
    if [[ -z "$remote_commit" ]]; then
        warn "No origin/$branch branch was found; skipping repository update."
        return 0
    fi
    if [[ "$local_commit" == "$remote_commit" ]]; then
        success "Dotfiles are already up to date"
        return 0
    fi

    info "Updates are available on origin/$branch."
    if ! confirm "Pull and re-stow the updated dotfiles?" y; then
        info "Repository update skipped."
        return 0
    fi
    if ! git -C "$REPO_ROOT" pull --ff-only origin "$branch"; then
        error "The fast-forward update failed. Your working tree was left unchanged."
        return 1
    fi
    success "Repository updated"

    step "Re-stowing dotfiles"
    if "$STOWALL"; then
        success "Updated dotfiles are active"
    else
        error "The repository updated, but re-stowing failed."
        return 1
    fi
}

show_status() {
    [[ "${1:-}" == "--no-clear" ]] || clear
    header "P1ZZ4_D0TS system overview"
    local os_name compositor commit backup_count
    os_name="$(. /etc/os-release 2>/dev/null && printf '%s' "${PRETTY_NAME:-Unknown Linux}")"
    compositor="${XDG_CURRENT_DESKTOP:-${DESKTOP_SESSION:-not detected}}"
    commit="$(git -C "$REPO_ROOT" rev-parse --short HEAD 2>/dev/null || echo not-a-git-clone)"
    list_backups
    backup_count="${#BACKUPS[@]}"
    printf '  User:        %s\n' "$(id -un)"
    printf '  OS:          %s\n' "$os_name"
    printf '  Session:     %s\n' "$compositor"
    printf '  Repository:  %s\n' "$commit"
    printf '  Backups:     %s in %s\n' "$backup_count" "$BACKUP_ROOT"
    printf '\n  Installation state:\n'
    read_install_state | sed 's/^/    /'
    printf '\n'
}

manager_preflight() {
    if ! command -v pacman >/dev/null 2>&1; then
        error "Not running on Arch Linux (pacman not found)."
        return 1
    fi
    if [[ ! -x "$STOWALL" ]]; then
        error "stowall.sh not found or not executable at: $STOWALL"
        return 1
    fi
    if [[ "$EUID" -eq 0 ]]; then
        error "Don't run this script as root or with sudo."
        return 1
    fi
}

run_manager_menu() {
    manager_preflight || return 1
    while true; do
        if ui_is_interactive; then
            if ! ui_menu \
                "P1ZZ4_D0TS manager" \
                "Update the clone, restore a saved configuration, or safely remove managed links." \
                "Update dotfiles" \
                "Restore a backup" \
                "Delete dotfiles" \
                "Show status" \
                "Back"; then
                return 0
            fi
            case "$MENU_INDEX" in
                0) update_dotfiles ;;
                1) restore_backup ;;
                2) delete_dotfiles ;;
                3) show_status ;;
                4) return 0 ;;
            esac
            continue
        fi
        echo
        info "What would you like to manage?"
        select option in "Update dotfiles" "Restore a backup" "Delete dotfiles" "Show status" "Back"; do
            case "$option" in
                "Update dotfiles") update_dotfiles; break ;;
                "Restore a backup") restore_backup; break ;;
                "Delete dotfiles") delete_dotfiles; break ;;
                "Show status") show_status; break ;;
                "Back") return 0 ;;
                *) warn "Please enter a number between 1 and 5." ;;
            esac
        done
    done
}

draw_main_banner() {
    clear
    echo -e "${BOLD}${MAGENTA}"
    cat << 'EOF'

██████╗  ██╗███████╗███████╗██╗  ██╗        ██████╗  ██████╗ ████████╗███████╗
██╔══██╗███║╚══███╔╝╚══███╔╝██║  ██║        ██╔══██╗██╔═████╗╚══██╔══╝██╔════╝
██████╔╝╚██║  ███╔╝   ███╔╝ ███████╗        ██║  ██║██║██╔██║   ██║   ███████╗
██╔═══╝  ██║ ███╔╝   ███╔╝  ╚════██║        ██║  ██║████╔╝██║   ██║   ╚════██║
██║      ██║███████╗███████╗     ██║███████╗██████╔╝╚██████╔╝   ██║   ███████║
╚═╝      ╚═╝╚══════╝╚══════╝     ╚═╝╚══════╝╚═════╝  ╚═════╝    ╚═╝    ╚═════╝

EOF
    echo -e "${RESET}${DIM}  unified installer & manager  •  $(date '+%Y-%m-%d %H:%M:%S')${RESET}"
}

run_main_menu() {
    local menu_state="No completed installation state recorded."
    while true; do
        if ui_is_interactive; then
            if [[ -r "$STATE_FILE" ]]; then
                menu_state="$(sed -nE 's/^RESULT="(.*)"$/Last installation: \1/p' "$STATE_FILE")"
            fi
            if ! ui_menu \
                "P1ZZ4_D0TS" \
                "$menu_state  •  Use arrow keys or j/k, then press Enter." \
                "Install or reinstall dotfiles" \
                "Manage existing installation" \
                "Show status" \
                "Exit"; then
                info "Goodbye."
                return 0
            fi
            case "$MENU_INDEX" in
                0) install_dotfiles; return $? ;;
                1) run_manager_menu ;;
                2) show_status; read -rsn1 -p "Press any key to return..." ;;
                3) info "Goodbye."; return 0 ;;
            esac
            continue
        fi
        draw_main_banner
        show_status --no-clear
        info "Choose an action:"
        select option in "Install or reinstall dotfiles" "Manage existing installation" "Show status" "Exit"; do
            case "$option" in
                "Install or reinstall dotfiles") install_dotfiles; return $? ;;
                "Manage existing installation") run_manager_menu; break ;;
                "Show status") show_status; read -r -p "Press Enter to return to the menu..."; break ;;
                "Exit") info "Goodbye."; return 0 ;;
                *) warn "Please enter a number between 1 and 4." ;;
            esac
        done
    done
}

show_usage() {
    cat <<'EOF'
Usage: ./install.sh [command]

Commands:
  install   Run the full dotfiles installation (the original installer flow).
  manage    Open update, backup restore, removal, and status actions.
  update    Check system/repository updates and re-stow when updated.
  restore   Restore one saved ~/.config backup.
  remove    Remove only managed dotfile symlinks.
  status    Display installation, repository, and backup status.
  menu      Open the unified interactive menu (default).
  help      Show this help text.
EOF
}

main() {
    case "${1:-menu}" in
        install) install_dotfiles ;;
        manage)
            exec > >(tee -a "$MANAGER_LOG") 2>&1
            info "Manager log: $MANAGER_LOG"
            run_manager_menu
            ;;
        update)
            exec > >(tee -a "$MANAGER_LOG") 2>&1
            manager_preflight && update_dotfiles
            ;;
        restore)
            exec > >(tee -a "$MANAGER_LOG") 2>&1
            manager_preflight && restore_backup
            ;;
        remove)
            exec > >(tee -a "$MANAGER_LOG") 2>&1
            manager_preflight && delete_dotfiles
            ;;
        status) show_status ;;
        menu)
            exec > >(tee -a "$MANAGER_LOG") 2>&1
            info "Session log: $MANAGER_LOG"
            run_main_menu
            ;;
        help|-h|--help) show_usage ;;
        *)
            error "Unknown command: $1"
            show_usage
            return 2
            ;;
    esac
}

main "$@"
