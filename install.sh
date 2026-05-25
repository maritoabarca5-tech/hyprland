#!/bin/bash
# ╔══════════════════════════════════════════════════════════════╗
# ║         Mrxto's Hyprland Dotfiles — Fedora Installer         ║
# ╚══════════════════════════════════════════════════════════════╝
# Base: KooL-Hyprland-Dots (jkoon) + custom modifications
# Includes: Hyprland · Waybar · Rofi · nwg-dock · Ghostty · Kitty
#           SDDM Astronaut Theme · Cava · Fastfetch · swaync · wlogout

set -e

# ── Colors ────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

info()    { echo -e "${CYAN}[→]${NC} $1"; }
success() { echo -e "${GREEN}[✓]${NC} $1"; }
warn()    { echo -e "${YELLOW}[!]${NC} $1"; }
error()   { echo -e "${RED}[✗]${NC} $1"; exit 1; }
ask()     { echo -ne "${YELLOW}[?]${NC} $1 "; }

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="$HOME/.config"
BACKUP_DIR="$HOME/.config-backup-$(date +%Y%m%d_%H%M%S)"

# ── Banner ────────────────────────────────────────────────────
banner() {
  echo -e "${CYAN}${BOLD}"
  cat << 'EOF'
  ███╗   ███╗██████╗ ██╗  ██╗████████╗ ██████╗
  ████╗ ████║██╔══██╗╚██╗██╔╝╚══██╔══╝██╔═══██╗
  ██╔████╔██║██████╔╝ ╚███╔╝    ██║   ██║   ██║
  ██║╚██╔╝██║██╔══██╗ ██╔██╗    ██║   ██║   ██║
  ██║ ╚═╝ ██║██║  ██║██╔╝ ██╗   ██║   ╚██████╔╝
  ╚═╝     ╚═╝╚═╝  ╚═╝╚═╝  ╚═╝   ╚═╝    ╚═════╝
EOF
  echo -e "${NC}"
  echo -e "  ${BOLD}Hyprland Dotfiles — Fedora KDE Edition${NC}"
  echo -e "  ${BLUE}Base: KooL-Hyprland-Dots + Custom Mods${NC}"
  echo -e "  ─────────────────────────────────────────\n"
}

# ── Packages ──────────────────────────────────────────────────
DNF_PACKAGES=(
  # Hyprland core
  hyprland hyprlock hypridle
  xdg-desktop-portal-hyprland

  # Bar & dock
  waybar nwg-dock-hyprland

  # Launcher & clipboard
  rofi-wayland cliphist wl-clipboard

  # Notifications
  dunst libnotify swaync

  # Wallpaper
  swww

  # Terminals
  ghostty kitty

  # Screenshot
  grim slurp swappy

  # Audio/media/brightness
  pamixer playerctl pavucontrol brightnessctl

  # Visualizer & system info
  cava fastfetch btop

  # Logout screen
  wlogout

  # Polkit
  polkit-gnome

  # Fonts
  noto-fonts-emoji fontawesome-fonts jetbrains-mono-fonts

  # GTK
  gnome-themes-extra gtk-murrine-engine

  # Tools
  jq curl wget git python3 python3-pip
  zsh starship bat eza ripgrep fzf
)

FLATPAK_PACKAGES=(
  com.spotify.Client
  com.brave.Browser
)

# ── All config dirs to copy ───────────────────────────────────
CONFIG_DIRS=(
  hypr
  waybar
  rofi
  nwg-dock-hyprland
  ghostty
  kitty
  cava
  fastfetch
  btop
  wallust
  swaync
  wlogout
  wezterm
)

# ─────────────────────────────────────────────────────────────
install_packages() {
  info "Enabling RPM Fusion repos..."
  sudo dnf install -y \
    "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm" \
    "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm" \
    2>/dev/null || warn "RPM Fusion may already be enabled."

  info "Installing DNF packages..."
  sudo dnf install -y "${DNF_PACKAGES[@]}" || warn "Some packages may have failed."

  # nwg-dock via COPR fallback
  if ! command -v nwg-dock-hyprland &>/dev/null; then
    info "Trying nwg-dock via COPR..."
    sudo dnf copr enable -y atim/nwg-shell 2>/dev/null && \
      sudo dnf install -y nwg-dock-hyprland || \
      warn "nwg-dock-hyprland not found. Install manually."
  fi

  info "Setting up Flatpak (Flathub)..."
  flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
  for pkg in "${FLATPAK_PACKAGES[@]}"; do
    flatpak install -y flathub "$pkg" || warn "Could not install $pkg"
  done
  success "Packages installed."
}

# ─────────────────────────────────────────────────────────────
backup_configs() {
  info "Backing up existing configs to $BACKUP_DIR ..."
  mkdir -p "$BACKUP_DIR"
  for d in "${CONFIG_DIRS[@]}"; do
    [ -d "$CONFIG_DIR/$d" ] && cp -r "$CONFIG_DIR/$d" "$BACKUP_DIR/" && \
      info "  Backed up: ~/.config/$d"
  done
  success "Backup saved → $BACKUP_DIR"
}

# ─────────────────────────────────────────────────────────────
copy_configs() {
  info "Copying configs to ~/.config/ ..."
  for d in "${CONFIG_DIRS[@]}"; do
    if [ -d "$DOTFILES_DIR/config/$d" ]; then
      cp -r "$DOTFILES_DIR/config/$d" "$CONFIG_DIR/"
      success "  ✓ $d"
    else
      warn "  – $d (not in dotfiles, skipping)"
    fi
  done

  # Make all scripts executable
  find "$CONFIG_DIR/hypr" -name "*.sh" -exec chmod +x {} \; 2>/dev/null || true
  find "$CONFIG_DIR/hypr" -name "*.py" -exec chmod +x {} \; 2>/dev/null || true
  success "Scripts made executable."
}

# ─────────────────────────────────────────────────────────────
copy_themes() {
  info "Copying icons and GTK themes..."
  [ -d "$DOTFILES_DIR/.icons" ]  && cp -r "$DOTFILES_DIR/.icons"  "$HOME/" && success "  .icons"
  [ -d "$DOTFILES_DIR/.themes" ] && cp -r "$DOTFILES_DIR/.themes" "$HOME/" && success "  .themes"
  [ -d "$DOTFILES_DIR/local-share" ] && \
    cp -r "$DOTFILES_DIR/local-share/." "$HOME/.local/share/" && success "  ~/.local/share"
}

# ─────────────────────────────────────────────────────────────
copy_wallpapers() {
  if [ -d "$DOTFILES_DIR/wallpapers" ] && [ "$(ls -A "$DOTFILES_DIR/wallpapers" 2>/dev/null)" ]; then
    info "Copying wallpapers to ~/wallpapers/ ..."
    mkdir -p "$HOME/wallpapers"
    cp -r "$DOTFILES_DIR/wallpapers/." "$HOME/wallpapers/"
    success "Wallpapers copied."
  else
    warn "No wallpapers in dotfiles/wallpapers/ — skipping."
  fi
}

# ─────────────────────────────────────────────────────────────
install_sddm_theme() {
  info "Installing sddm-astronaut-theme..."

  if [ -d "$DOTFILES_DIR/sddm-themes/sddm-astronaut-theme" ]; then
    sudo cp -r "$DOTFILES_DIR/sddm-themes/sddm-astronaut-theme" /usr/share/sddm/themes/
    success "  Theme copied to /usr/share/sddm/themes/"
  else
    warn "  sddm-astronaut-theme not found in dotfiles."
  fi

  info "Applying SDDM config..."
  sudo mkdir -p /etc/sddm.conf.d/

  # Copy your sddm.conf.d files if they exist
  if [ -d "$DOTFILES_DIR/sddm-config/sddm.conf.d" ]; then
    sudo cp "$DOTFILES_DIR/sddm-config/sddm.conf.d/"* /etc/sddm.conf.d/
    success "  sddm.conf.d applied."
  else
    # Fallback: write minimal config
    sudo tee /etc/sddm.conf.d/theme.conf > /dev/null << 'EOF'
[Theme]
Current=sddm-astronaut-theme

[General]
InputMethod=
EOF
    success "  SDDM theme config written."
  fi
}

# ─────────────────────────────────────────────────────────────
setup_shell() {
  info "Setting up ZSH + Starship..."
  if command -v zsh &>/dev/null && [ "$SHELL" != "$(which zsh)" ]; then
    chsh -s "$(which zsh)" "$USER"
    success "Default shell → ZSH"
  fi
  if ! command -v starship &>/dev/null; then
    curl -sS https://starship.rs/install.sh | sh -s -- -y || warn "Starship install failed."
  else
    success "Starship already installed."
  fi
}

# ─────────────────────────────────────────────────────────────
enable_services() {
  info "Enabling SDDM..."
  sudo systemctl enable sddm 2>/dev/null || warn "SDDM already enabled."
  success "SDDM enabled."
}

# ─────────────────────────────────────────────────────────────
main() {
  banner

  echo -e "${BOLD}What do you want to install?${NC}"
  echo -e "  ${CYAN}1)${NC} Everything ${BLUE}(fresh install — recommended)${NC}"
  echo -e "  ${CYAN}2)${NC} Only configs ${BLUE}(skip packages)${NC}"
  echo -e "  ${CYAN}3)${NC} Only SDDM theme"
  echo -e "  ${CYAN}4)${NC} Only packages"
  echo -e "  ${CYAN}5)${NC} Custom ${BLUE}(choose each step)${NC}"
  echo ""
  read -rp "$(echo -e "${YELLOW}Option [1-5]: ${NC}")" choice

  case "$choice" in
    1)
      install_packages
      backup_configs
      copy_configs
      copy_themes
      copy_wallpapers
      install_sddm_theme
      setup_shell
      enable_services
      ;;
    2)
      backup_configs
      copy_configs
      copy_themes
      copy_wallpapers
      ;;
    3) install_sddm_theme ;;
    4) install_packages ;;
    5)
      ask "Install DNF/Flatpak packages? (y/N)"; read -r r; [[ "$r" =~ ^[Yy]$ ]] && install_packages
      ask "Backup existing configs? (y/N)";      read -r r; [[ "$r" =~ ^[Yy]$ ]] && backup_configs
      ask "Copy dotfiles configs? (y/N)";        read -r r; [[ "$r" =~ ^[Yy]$ ]] && copy_configs
      ask "Copy icons and themes? (y/N)";        read -r r; [[ "$r" =~ ^[Yy]$ ]] && copy_themes
      ask "Copy wallpapers? (y/N)";              read -r r; [[ "$r" =~ ^[Yy]$ ]] && copy_wallpapers
      ask "Install SDDM astronaut theme? (y/N)"; read -r r; [[ "$r" =~ ^[Yy]$ ]] && install_sddm_theme
      ask "Set up ZSH + Starship? (y/N)";        read -r r; [[ "$r" =~ ^[Yy]$ ]] && setup_shell
      ask "Enable SDDM service? (y/N)";          read -r r; [[ "$r" =~ ^[Yy]$ ]] && enable_services
      ;;
    *) error "Invalid option." ;;
  esac

  echo ""
  echo -e "${GREEN}${BOLD}╔═══════════════════════════════════════╗${NC}"
  echo -e "${GREEN}${BOLD}║   ✓  Installation complete! Reboot.   ║${NC}"
  echo -e "${GREEN}${BOLD}╚═══════════════════════════════════════╝${NC}"
  echo ""
  echo -e "  ${CYAN}→${NC} Select ${BOLD}Hyprland${NC} in SDDM on login"
  echo -e "  ${CYAN}→${NC} Configs backup: ${YELLOW}$BACKUP_DIR${NC}"
  echo ""
}

main "$@"
