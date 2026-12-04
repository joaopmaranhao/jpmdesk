#!/usr/bin/env bash
# jpmdesk: recria o desktop de referência num Ubuntu com GNOME.
#
# Uso:
#   ./install.sh              aplica tudo
#   ./install.sh --dry-run    mostra o que seria feito, sem mudar nada
#   ./install.sh --check      compara o sistema atual com o desejado
#   ./install.sh --only 40,50 roda só esses módulos
#   ./install.sh --skip 00    pula módulos (ex.: sem sudo)
#   ACCENT=purple THEME_MODE=light ./install.sh   (veja jpmdesk.conf)
#   PRESET=macos ./install.sh                     (veja presets/)
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODE=apply ONLY="" SKIP=""

usage() { sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }
while [[ $# -gt 0 ]]; do
  case $1 in
    --dry-run) MODE=dry-run ;;
    --check)   MODE=check ;;
    --only)    ONLY=${2:?}; shift ;;
    --skip)    SKIP=${2:?}; shift ;;
    -h|--help) usage ;;
    *) echo "opção desconhecida: $1" >&2; usage 1 ;;
  esac
  shift
done

[[ $EUID -ne 0 ]] || { echo "Rode como seu usuário, não como root (o sudo é pedido quando preciso)." >&2; exit 1; }

# Preset (opcional) antes das opções padrão: ex. PRESET=macos ./install.sh
if [[ -n ${PRESET:-} ]]; then
  pfile="$REPO_DIR/presets/${PRESET%.conf}.conf"
  [[ -f $pfile ]] || { echo "preset não encontrado: $pfile" >&2; exit 1; }
  # shellcheck disable=SC1090
  source "$pfile"
fi
# shellcheck source=jpmdesk.conf
source "$REPO_DIR/jpmdesk.conf"
# shellcheck disable=SC1091
[[ -f $REPO_DIR/local.conf ]] && source "$REPO_DIR/local.conf"

# ---- nomes derivados das opções --------------------------------------------
case $ACCENT in blue|purple|pink|red|orange|yellow|green|grey) ;;
  *) echo "ACCENT inválido: $ACCENT" >&2; exit 1 ;; esac
case $THEME_MODE in
  dark)  suffix=-Dark;  COLOR_SCHEME="'prefer-dark'" ;;
  light) suffix=-Light; COLOR_SCHEME="'default'" ;;
  *) echo "THEME_MODE inválido: $THEME_MODE" >&2; exit 1 ;;
esac
if [[ $ACCENT == blue ]]; then GTK_THEME="Orchis$suffix"
else GTK_THEME="Orchis-${ACCENT^}$suffix"; fi
ICON_THEME="Tela-$ACCENT"; [[ $THEME_MODE == dark ]] && ICON_THEME+="-dark"

export MODE REPO_DIR COLOR_SCHEME GTK_THEME ICON_THEME
export ACCENT THEME_MODE CURSOR_THEME CURSOR_SIZE UI_FONT TITLEBAR_FONT MONO_FONT \
       BUTTON_LAYOUT WALLPAPER DOCK_POSITION DOCK_ICON_SIZE DOCK_COLOR DOCK_OPACITY \
       DOCK_AUTOHIDE PANEL_SIZE SHOW_ACTIVITIES_BUTTON CORNER_RADIUS ROUND_MAXIMIZED \
       BLUR_APPS KEEP_DESKTOP_ICONS TERM_BG TERM_OPACITY VSCODE_THEME NIGHT_LIGHT \
       NIGHT_FROM NIGHT_TO NIGHT_TEMP TERMINAL_CMD FILES_CMD BROWSER_CMD \
       KEYBOARD_LAYOUT NATURAL_SCROLL

CACHE_DIR="$HOME/.cache/jpmdesk"; mkdir -p "$CACHE_DIR"
export CHECK_FILE="$CACHE_DIR/check-failures"; : > "$CHECK_FILE"

printf '\033[1mjpmdesk\033[0m  modo: %s  |  tema: %s  ícones: %s  cursor: %s\n\n' \
  "$MODE" "$GTK_THEME" "$ICON_THEME" "$CURSOR_THEME"

# ---- backup do dconf antes de aplicar --------------------------------------
if [[ $MODE == apply ]]; then
  bdir="$HOME/.local/share/jpmdesk/backup"; mkdir -p "$bdir"
  bfile="$bdir/dconf-$(date +%Y%m%d-%H%M%S).ini"
  dconf dump / > "$bfile"
  echo "Backup das configurações: $bfile"
  echo "  (para voltar: dconf load / < $bfile)"
  echo
fi

# ---- módulos ---------------------------------------------------------------
selected() {
  local n=${1%%-*}
  [[ -n $ONLY && ",$ONLY," != *",$n,"* ]] && return 1
  [[ -n $SKIP && ",$SKIP," == *",$n,"* ]] && return 1
  return 0
}
for m in "$REPO_DIR"/scripts/[0-9][0-9]-*.sh; do
  name=$(basename "$m")
  selected "$name" || continue
  bash "$m" || { echo "módulo $name falhou" >&2; exit 1; }
  echo
done

# ---- resumo ----------------------------------------------------------------
case $MODE in
  check)
    if [[ -s $CHECK_FILE ]]; then
      printf '\033[31m%d diferença(s)\033[0m entre o sistema e o desejado:\n' "$(wc -l < "$CHECK_FILE")"
      sed 's/^/  - /' "$CHECK_FILE"; exit 2
    else
      printf '\033[32mTudo igual ao desejado.\033[0m\n'
    fi ;;
  apply)
    cat <<'EOF'
Pronto. Para carregar as extensões novas e a correção dos cantos:
  - sessão X11: Alt+F2, digite r e Enter (as janelas continuam abertas)
  - sessão Wayland: saia e entre na sessão
Depois, feche e abra o Kitty e o VS Code.
EOF
    ;;
esac
