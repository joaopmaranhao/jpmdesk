#!/usr/bin/env bash
# Tela de login (GDM) com o visual do jpmdesk: o wallpaper de fundo, relógio
# com dia da semana e data, e a sua foto de usuário.
#
# Uso: extras/login.sh COMANDO
#   gerar          monta o tema e o fundo em ~/.cache/jpmdesk/login (sem sudo)
#   instalar       instala e ativa (pede sudo)
#   remover        volta exatamente ao padrão do Ubuntu (pede sudo)
#   foto IMAGEM    define a sua foto de usuário (sem sudo)
#   status         mostra o que está ativo
#
# Opções (variáveis): WALLPAPER (padrão: o wallpaper atual), LOGIN_DIM
# (escurece o fundo para dar leitura; 0 a 1, padrão 0.80 = 20% mais escuro).
#
# Como funciona: o GDM do Ubuntu lê a aparência do pacote de tema escolhido
# pelo update-alternatives (gdm-theme.gresource). O script copia o tema Yaru
# do sistema, acrescenta algumas linhas de CSS e registra a cópia como uma
# alternativa. "remover" volta a alternativa para o Yaru e apaga só o que foi
# criado (lista em /var/lib/jpmdesk/login.manifest).
#
# Se algo der errado e a tela de login não aparecer: Ctrl+Alt+F3, entre com
# seu usuário e rode  sudo update-alternatives --auto gdm-theme.gresource
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CACHE="$HOME/.cache/jpmdesk/login"
MANIFEST=/var/lib/jpmdesk/login.manifest
YARU=/usr/share/gnome-shell/theme/Yaru/gnome-shell-theme.gresource
THEME_DIR=/usr/share/gnome-shell/theme/jpmdesk
GRESOURCE=$THEME_DIR/gnome-shell-theme.gresource
BG_DIR=/usr/share/backgrounds/jpmdesk
BG=$BG_DIR/login.jpg
DCONF_FILE=/usr/share/gdm/dconf/95-jpmdesk-settings
GDM_MONITORS=/var/lib/gdm3/.config/monitors.xml
FONT_DIR=/usr/local/share/fonts/jpmdesk
LINK=/usr/share/gnome-shell/gdm-theme.gresource
LOGIN_DIM="${LOGIN_DIM:-0.80}"

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
info() { printf '    %s\n' "$*"; }
die()  { printf '\033[1;31m[erro]\033[0m %s\n' "$*" >&2; exit 1; }

manifest_add() { sudo mkdir -p "$(dirname $MANIFEST)"; sudo touch $MANIFEST
                 sudo grep -qxF "$1" $MANIFEST || echo "$1" | sudo tee -a $MANIFEST >/dev/null; }
in_manifest()  { [[ -f $MANIFEST ]] && grep -qxF "$1" $MANIFEST; }

wallpaper() {
  if [[ -n ${WALLPAPER:-} ]]; then echo "$WALLPAPER"; return; fi
  local uri; uri=$(gsettings get org.gnome.desktop.background picture-uri-dark | tr -d "'")
  [[ $uri == file://* ]] || uri=$(gsettings get org.gnome.desktop.background picture-uri | tr -d "'")
  python3 -I -c 'import sys, urllib.parse; print(urllib.parse.unquote(sys.argv[1][7:]))' "$uri"
}

# ------------------------------------------------------------------- gerar
gerar() {
  local wp; wp=$(wallpaper)
  [[ -f $wp ]] || die "wallpaper não encontrado: $wp"
  log "Fundo a partir de $(basename "$wp")"
  rm -rf "$CACHE"; mkdir -p "$CACHE/res"
  # Um fundo do tamanho da área de todos os monitores, com o wallpaper
  # recortado em cada um (o fundo do GDM se estende por todas as telas).
  xrandr --listmonitors | python3 -I -c '
import re, sys
from PIL import Image, ImageEnhance, ImageOps
wp, out, dim = sys.argv[1], sys.argv[2], float(sys.argv[3])
mons = [tuple(map(int, m)) for m in re.findall(r"(\d+)/\d+x(\d+)/\d+\+(\d+)\+(\d+)", sys.stdin.read())]
W = max(w + x for w, h, x, y in mons); H = max(h + y for w, h, x, y in mons)
src = ImageEnhance.Brightness(Image.open(wp).convert("RGB")).enhance(dim)
canvas = Image.new("RGB", (W, H), (10, 13, 18))
for w, h, x, y in mons:
    canvas.paste(ImageOps.fit(src, (w, h), Image.LANCZOS), (x, y))
canvas.save(out, quality=92)
print(f"    {len(mons)} monitor(es), {W}x{H}")
' "$wp" "$CACHE/login.jpg" "$LOGIN_DIM"

  log "Tema: Yaru do sistema + ajustes do jpmdesk"
  local r
  for r in $(gresource list $YARU); do
    mkdir -p "$CACHE/res$(dirname "$r")"
    gresource extract $YARU "$r" > "$CACHE/res$r"
  done
  cat "$REPO_DIR/config/gdm/jpmdesk.css" >> "$CACHE/res/org/gnome/shell/theme/gdm.css"
  {
    echo '<?xml version="1.0" encoding="UTF-8"?>'
    echo '<gresources><gresource prefix="/">'
    gresource list $YARU | sed 's|^/\(.*\)|  <file>\1</file>|'
    echo '</gresource></gresources>'
  } > "$CACHE/res/gnome-shell-theme.gresource.xml"
  glib-compile-resources --sourcedir="$CACHE/res" --target="$CACHE/gnome-shell-theme.gresource" \
    "$CACHE/res/gnome-shell-theme.gresource.xml"
  # Conferência: mesmos arquivos do Yaru, e o CSS novo está dentro.
  diff <(gresource list $YARU | sort) <(gresource list "$CACHE/gnome-shell-theme.gresource" | sort) >/dev/null \
    || die "o tema gerado não tem os mesmos arquivos do Yaru"
  gresource extract "$CACHE/gnome-shell-theme.gresource" /org/gnome/shell/theme/gdm.css | grep -q 'jpmdesk' \
    || die "o CSS do jpmdesk não entrou no tema"
  info "ok: $CACHE/gnome-shell-theme.gresource"
}

# ---------------------------------------------------------------- instalar
instalar() {
  [[ -f $CACHE/gnome-shell-theme.gresource && -f $CACHE/login.jpg ]] || gerar
  log "Instalando (pede sua senha do sudo)"
  sudo install -D -m 644 "$CACHE/login.jpg" $BG;                manifest_add $BG_DIR
  sudo install -D -m 644 "$CACHE/gnome-shell-theme.gresource" $GRESOURCE; manifest_add $THEME_DIR
  sudo update-alternatives --install $LINK gdm-theme.gresource $GRESOURCE 0 >/dev/null
  sudo update-alternatives --set gdm-theme.gresource $GRESOURCE
  info "tema de login: jpmdesk"

  # Fonte Inter para o sistema (o GDM roda como outro usuário).
  if [[ -d $HOME/.local/share/fonts/Inter ]]; then
    sudo install -d $FONT_DIR
    sudo cp "$HOME"/.local/share/fonts/Inter/Inter-{Regular,Medium,SemiBold,Bold}.ttf $FONT_DIR/ 2>/dev/null || true
    sudo fc-cache -f $FONT_DIR >/dev/null; manifest_add $FONT_DIR
  fi

  sudo install -D -m 644 "$REPO_DIR/config/gdm/95-jpmdesk-settings" $DCONF_FILE; manifest_add $DCONF_FILE
  sudo /usr/share/gdm/generate-config
  info "relógio: dia da semana, data e 24 h"

  # Mesmo arranjo de monitores do seu usuário: o login abre no monitor
  # principal e o fundo se encaixa nas telas.
  if [[ -f $HOME/.config/monitors.xml ]]; then
    if sudo test -f $GDM_MONITORS && ! in_manifest $GDM_MONITORS; then
      sudo cp -a $GDM_MONITORS $GDM_MONITORS.antes-jpmdesk; manifest_add $GDM_MONITORS.antes-jpmdesk
    fi
    sudo install -o gdm -g gdm -m 644 "$HOME/.config/monitors.xml" $GDM_MONITORS
    manifest_add $GDM_MONITORS
    info "monitores: mesmo arranjo do seu usuário"
  fi
  echo
  info "Pronto. Para ver: menu de energia > Trocar de usuário (sua sessão continua aberta)."
  info "Para desfazer: extras/login.sh remover"
}

# ----------------------------------------------------------------- remover
remover() {
  log "Voltando a tela de login ao padrão do Ubuntu (pede sua senha do sudo)"
  if update-alternatives --list gdm-theme.gresource 2>/dev/null | grep -qxF $GRESOURCE; then
    sudo update-alternatives --remove gdm-theme.gresource $GRESOURCE
    sudo update-alternatives --auto gdm-theme.gresource
  fi
  if [[ -f $MANIFEST ]]; then
    local p
    while read -r p; do
      [[ $p == *.antes-jpmdesk ]] && continue
      sudo rm -rf "$p"; info "removido: $p"
    done < <(sudo cat $MANIFEST)
    if sudo grep -qxF "$GDM_MONITORS.antes-jpmdesk" $MANIFEST; then
      sudo mv $GDM_MONITORS.antes-jpmdesk $GDM_MONITORS; info "restaurado: $GDM_MONITORS"
    fi
    sudo rm -f $MANIFEST
  fi
  sudo fc-cache -f >/dev/null
  sudo /usr/share/gdm/generate-config
  info "tema de login: $(readlink -f $LINK)"
}

# -------------------------------------------------------------------- foto
foto() {
  local img=${1:-}; [[ -f $img ]] || die "uso: extras/login.sh foto CAMINHO_DA_IMAGEM"
  local out="$CACHE/avatar.png"; mkdir -p "$CACHE"
  # Quadrada, centralizada, 512 px (o AccountsService recusa arquivos > 1 MB).
  python3 -I -c '
import sys
from PIL import Image, ImageOps
ImageOps.fit(ImageOps.exif_transpose(Image.open(sys.argv[1])).convert("RGB"), (512, 512), Image.LANCZOS).save(sys.argv[2])
' "$img" "$out"
  busctl call org.freedesktop.Accounts "/org/freedesktop/Accounts/User$(id -u)" \
    org.freedesktop.Accounts.User SetIconFile s "$out"
  log "Foto de usuário definida"
  info "$(busctl get-property org.freedesktop.Accounts "/org/freedesktop/Accounts/User$(id -u)" org.freedesktop.Accounts.User IconFile)"
}

status() {
  log "Status"
  info "tema de login: $(readlink -f $LINK)"
  info "configurações: $( [[ -f $DCONF_FILE ]] && echo jpmdesk || echo 'padrão do Ubuntu')"
  info "foto: $(busctl get-property org.freedesktop.Accounts "/org/freedesktop/Accounts/User$(id -u)" org.freedesktop.Accounts.User IconFile)"
}

case ${1:-} in
  gerar) gerar ;; instalar) instalar ;; remover) remover ;; status) status ;;
  foto) shift; foto "${1:-}" ;;
  *) sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
