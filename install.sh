#!/bin/bash
# ============================================================
#  SHEDLABS LAB TOOLKIT — installer
#  A guided terminal toolkit that makes Kali Linux easy.
#  made by ShedLabs — @thesecurityshed
#  Works on any fresh Kali Linux install (and Debian/Ubuntu).
#
#  Usage:
#    ./install.sh                  full install (interactive)
#    ./install.sh --dry-run        show what would happen
#    ./install.sh --uninstall      remove everything the lab added
# ============================================================

set -u
# run from wherever we are — resolve the package dir first
cd "$(dirname "$0")" || exit 1
DRY=0
MODE="install"
BIN_DIR="$HOME/bin"
BACKUP_DIR="$HOME/.lab-backup-$(date +%Y%m%d-%H%M%S)"

for arg in "$@"; do
  case "$arg" in
    --dry-run)  DRY=1 ;;
    --uninstall) MODE="uninstall" ;;
  esac
done

say()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
run()  { if [ "$DRY" = 1 ]; then echo "    (dry) $*"; else "$@"; fi; }

# ------------------------------------------------------------
# 1. uninstall mode
# ------------------------------------------------------------
if [ "$MODE" = "uninstall" ]; then
  echo "ShedLabs Lab Toolkit — uninstall"
  for f in lab lab-menu lab-lock lab-chat lab-logo lab-mcp ops-ensure ops_run; do
    rm -f "$BIN_DIR/$f" && say "removed ~/bin/$f"
  done
  for f in .tmux.conf .Xresources .dialogrc .lab_config; do
    rm -f "$HOME/$f" && say "removed ~/$f"
  done
  rm -f "$HOME/Desktop/LAB.desktop" "$HOME/Desktop/HERMES-CHAT.desktop"
  warn "done. your other configs were left untouched."
  exit 0
fi

# ------------------------------------------------------------
# 2. banner
# ------------------------------------------------------------
echo ""
echo "  ╔══════════════════════════════════════════════════╗"
echo "  ║   SHEDLABS — LAB TOOLKIT INSTALLER               ║"
echo "  ║   makes Kali easy. made by @thesecurityshed      ║"
echo "  ╚══════════════════════════════════════════════════╝"
echo ""

# ------------------------------------------------------------
# 3. OS check + dependencies
# ------------------------------------------------------------
if [ -f /etc/os-release ]; then
  . /etc/os-release
  say "detected: $PRETTY_NAME"
else
  warn "could not detect the OS — continuing anyway (Kali/Debian assumed)"
fi

DEPS="dialog figlet xclip tmux xterm curl"
MISSING=""
for d in $DEPS; do
  command -v "$d" >/dev/null 2>&1 || MISSING="$MISSING $d"
done
if [ -n "$MISSING" ]; then
  say "installing missing packages:$MISSING"
  run sudo apt-get update -qq
  run sudo apt-get install -y -qq $MISSING
else
  say "all dependencies present"
fi

# ------------------------------------------------------------
# 4. install the bin scripts
# ------------------------------------------------------------
mkdir -p "$BIN_DIR"
say "installing lab scripts -> ~/bin (mcp server needs: pip install mcp on the agent host)" (backup at $BACKUP_DIR)"
[ -d "$HOME/bin" ] && run mkdir -p "$BACKUP_DIR"
for f in lab lab-menu lab-lock lab-chat lab-logo lab-mcp ops-ensure ops_run; do
  if [ -f "bin/$f" ]; then
    [ -f "$BIN_DIR/$f" ] && run cp "$BIN_DIR/$f" "$BACKUP_DIR/$f"
    run cp "bin/$f" "$BIN_DIR/$f"
    run chmod +x "$BIN_DIR/$f"
    say "  installed $f"
  fi
done

# ------------------------------------------------------------
# 5. dotfiles (.tmux.conf / .Xresources / .dialogrc)
# ------------------------------------------------------------
for pair in "dot_tmux.conf:.tmux.conf" "dot_Xresources:.Xresources" "dot_dialogrc:.dialogrc"; do
  src="${pair%%:*}"; dst="${pair##*:}"
  if [ -f "$src" ]; then
    [ -f "$HOME/$dst" ] && run cp "$HOME/$dst" "$BACKUP_DIR/$dst"
    run cp "$src" "$HOME/$dst"
    say "  installed ~/$dst"
  fi
done

# apply them (only if a display is up)
if [ -n "${DISPLAY:-}" ]; then
  run xrdb -merge "$HOME/.Xresources" 2>/dev/null || warn "xrdb skipped"
  run tmux source-file "$HOME/.tmux.conf" 2>/dev/null || warn "tmux conf will apply on next start"
else
  warn "no display detected — dotfiles applied on next login"
fi

# ------------------------------------------------------------
# 6. config-once (only if no config yet)
# ------------------------------------------------------------
if [ ! -f "$HOME/.lab_config" ]; then
  say "first run — a few defaults (change later in the menu: 12 CONFIG):"
  printf '  default client interface [wlan0]: '; read -r IFACE
  printf '  default monitor interface [wlan1]: '; read -r MON
  printf '  default target (IP or hostname) [127.0.0.1]: '; read -r TGT
  : "${IFACE:=wlan0}"; : "${MON:=wlan1}"; : "${TGT:=127.0.0.1}"
  printf 'IFACE=%s\nMON=%s\nTARGET=%s\n' "$IFACE" "$MON" "$TGT" > "$HOME/.lab_config"
  say "saved defaults to ~/.lab_config"
else
  say "config already present (~/.lab_config) — keeping it"
fi

# ------------------------------------------------------------
# 7. desktop launchers (if a desktop is present)
# ------------------------------------------------------------
if [ -d "$HOME/Desktop" ]; then
  cat > "$HOME/Desktop/LAB.desktop" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=LAB MENU
Comment=ShedLabs guided menu
Exec=$BIN_DIR/lab menu
Terminal=true
Icon=utilities-terminal
EOF
  chmod +x "$HOME/Desktop/LAB.desktop"
  say "desktop launcher: LAB MENU"
fi

# ------------------------------------------------------------
# 8. done
# ------------------------------------------------------------
echo ""
echo "  ──────────────────────────────────────────────"
say "ShedLabs Lab Toolkit installed."
if [ "$DRY" = 1 ]; then
  echo "  (dry run — nothing was changed)"
else
  say "run it with:   lab menu"
  say "right-click any terminal for the quick menu (needs tmux mouse mode: tmux source-file ~/.tmux.conf)"
  echo "  ──────────────────────────────────────────────"
  echo "  defence first: the lab is for your own machines,"
  echo "  practice targets, and the lab network. stay smart."
fi
echo ""
