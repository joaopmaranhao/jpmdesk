#!/usr/bin/env bash
# Pacotes do sistema (única etapa que usa sudo).
source "$(dirname "$0")/lib.sh"

PACKAGES=(
  git curl wget unzip sassc libglib2.0-dev-bin python3-gi
  gnome-tweaks gnome-shell-extensions gnome-shell-extension-manager
  gnome-shell-extension-appindicator dconf-cli
  zsh kitty fontconfig xdotool
)

log "Pacotes do sistema"
missing=()
for p in "${PACKAGES[@]}"; do
  if [[ $(dpkg-query -W -f='${Status}' "$p" 2>/dev/null) == "install ok installed" ]]; then
    pass "pacote $p"
  else
    [[ $MODE == check ]] && fail "pacote $p não instalado"
    missing+=("$p")
  fi
done

if [[ ${#missing[@]} -eq 0 ]]; then
  [[ $MODE == check ]] || info "todos os pacotes já estão instalados"
else
  [[ $MODE == check ]] || info "faltam: ${missing[*]}"
  run sudo apt-get update
  run sudo apt-get install -y "${missing[@]}"
fi
