#!/usr/bin/env bash
# Opcional: organiza a grade de aplicativos em pastas por categoria.
# Apps que não estiverem instalados são simplesmente ignorados pelo GNOME.
# Edite as listas abaixo à vontade. Aceita --dry-run e --check.
#
# Uso: extras/organizar-apps.sh [--dry-run|--check] [--reset-layout]
set -euo pipefail
MODE=apply RESET=0
for a in "$@"; do
  case $a in --dry-run) MODE=dry-run ;; --check) MODE=check ;; --reset-layout) RESET=1 ;;
    *) echo "opção desconhecida: $a" >&2; exit 1 ;; esac
done
export MODE
# shellcheck source=../scripts/lib.sh
source "$(dirname "$0")/../scripts/lib.sh"
: > "$CHECK_FILE"

F=org.gnome.desktop.app-folders
folder() { # id "Nome" app...
  local id=$1 name=$2; shift 2
  local apps; apps=$(python3 -I -c 'import sys; print(str([a + ".desktop" for a in sys.argv[1:]]))' "$@")
  gset "$F.folder:/org/gnome/desktop/app-folders/folders/$id/" name "'$name'"
  gset "$F.folder:/org/gnome/desktop/app-folders/folders/$id/" translate false
  gset "$F.folder:/org/gnome/desktop/app-folders/folders/$id/" apps "$apps"
}

log "Pastas da grade de aplicativos"
folder Dev 'Dev' kitty org.gnome.Terminal gvim vim org.gnome.gedit ranger pgadmin4 virtualbox
folder Midia 'Mídia' org.kde.krita huiontablet org.gnome.Totem rhythmbox spotify_spotify \
  org.gnome.Cheese shotwell photocraft_photocraft
folder Escritorio 'Escritório' libreoffice-startcenter libreoffice-writer libreoffice-calc \
  libreoffice-impress libreoffice-draw libreoffice-math org.gnome.Calendar org.gnome.Calculator \
  org.gnome.Todo simple-scan obsidian_obsidian
folder Internet 'Internet' firefox_firefox google-chrome \
  chrome-cmkncekebbebpfilplodngbpllndjkfo-Default anydesk org.remmina.Remmina transmission-gtk rustdesk
folder Jogos 'Jogos' steam sol org.gnome.Mahjongg org.gnome.Mines org.gnome.Sudoku
folder Sistema 'Sistema' gnome-control-center gnome-system-monitor org.gnome.PowerStats htop \
  software-properties-gtk software-properties-drivers update-manager gnome-session-properties \
  gnome-language-selector usb-creator-gtk snap-store_snap-store com.mattjakeman.ExtensionManager \
  org.gnome.Extensions topbar-tweaks info yelp
gset $F folder-children "['Utilities', 'Dev', 'Midia', 'Escritorio', 'Internet', 'Jogos', 'Sistema']"

# Reorganiza a grade em ordem alfabética (desfaz posições arrastadas à mão).
if [[ $RESET == 1 ]]; then run gsettings reset org.gnome.shell app-picker-layout; fi

if [[ $MODE == check ]]; then
  if [[ -s $CHECK_FILE ]]; then echo "diferenças:"; sed 's/^/  - /' "$CHECK_FILE"; exit 2
  else echo "Pastas iguais ao desejado."; fi
fi
