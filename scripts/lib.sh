#!/usr/bin/env bash
# Funções comuns aos módulos. Não execute diretamente: use ../install.sh.
#
# Modos (variável MODE):
#   apply    aplica as mudanças (padrão)
#   dry-run  só mostra o que seria feito
#   check    compara o estado desejado com o sistema atual, sem mudar nada

set -euo pipefail

MODE="${MODE:-apply}"
REPO_DIR="${REPO_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
CACHE_DIR="${CACHE_DIR:-$HOME/.cache/jpmdesk}"
BACKUP_DIR="${BACKUP_DIR:-$HOME/.local/share/jpmdesk/backup}"
EXT_DIR="$HOME/.local/share/gnome-shell/extensions"
CHECK_FILE="${CHECK_FILE:-$CACHE_DIR/check-failures}"

mkdir -p "$CACHE_DIR"

# ---------------------------------------------------------------- mensagens
log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
info() { printf '    %s\n' "$*"; }
warn() { printf '\033[1;33m[aviso]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[erro]\033[0m %s\n' "$*" >&2; exit 1; }
pass() { [[ $MODE == check ]] && printf '    \033[32mok\033[0m  %s\n' "$*"; return 0; }
fail() {
  printf '    \033[31mdif\033[0m %s\n' "$*"
  echo "$*" >> "$CHECK_FILE"
}

# ---------------------------------------------------------------- execução
# run CMD...  executa no modo apply, mostra no dry-run, ignora no check.
run() {
  case $MODE in
    apply)   "$@" ;;
    dry-run) printf '    $ %s\n' "$*" ;;
    check)   : ;;
  esac
}

need() { command -v "$1" >/dev/null 2>&1; }

# ---------------------------------------------------------------- gsettings
# Compara dois valores GVariant em texto (tolerante a float e espaços).
variant_eq() {
  python3 -I - "$1" "$2" <<'PY'
import sys
from gi.repository import GLib
cur = GLib.Variant.parse(None, sys.argv[1], None, None)
try:
    want = GLib.Variant.parse(cur.get_type(), sys.argv[2], None, None)
except Exception:
    want = GLib.Variant.parse(None, sys.argv[2], None, None)
def norm(x):
    if isinstance(x, float): return round(x, 6)
    if isinstance(x, (list, tuple)): return [norm(i) for i in x]
    if isinstance(x, dict): return {k: norm(v) for k, v in x.items()}
    return x
sys.exit(0 if norm(cur.unpack()) == norm(want.unpack()) else 1)
PY
}

# Diretório de schemas de uma extensão (vazio se ela usa schema global).
ext_schema_dir() {
  local d
  for d in "$EXT_DIR/$1/schemas" "/usr/share/gnome-shell/extensions/$1/schemas"; do
    [[ -f $d/gschemas.compiled ]] && { echo "$d"; return 0; }
  done
  return 0   # sem diretório próprio: usa o schema global
}

# gset [--ext=UUID] SCHEMA[:PATH] KEY VALOR
# VALOR em texto GVariant: strings entre aspas simples, ex.: "'Orchis-Dark'".
gset() {
  local dir=""
  if [[ $1 == --ext=* ]]; then dir="$(ext_schema_dir "${1#--ext=}")"; shift; fi
  local schema=$1 key=$2 val=$3
  local -a env=()
  [[ -n $dir ]] && env=(env "GSETTINGS_SCHEMA_DIR=$dir")
  case $MODE in
    apply)
      "${env[@]}" gsettings set "$schema" "$key" "$val" \
        || warn "não consegui gravar $schema $key (extensão instalada?)" ;;
    dry-run)
      printf '    gsettings set %s %s %s\n' "$schema" "$key" "$val" ;;
    check)
      local cur
      if ! cur=$("${env[@]}" gsettings get "$schema" "$key" 2>/dev/null); then
        fail "$schema $key: schema/chave indisponível"; return 0
      fi
      if variant_eq "$cur" "$val"; then pass "$schema $key"
      else fail "$schema $key = $cur (esperado $val)"; fi ;;
  esac
}

# ---------------------------------------------------------------- arquivos
# backup_file ARQ  copia ARQ para o diretório de backup com data.
backup_file() {
  [[ -e $1 ]] || return 0
  local dest
  dest="$BACKUP_DIR/$(date +%Y%m%d-%H%M%S)$(echo "$1" | sed "s|$HOME||; s|/|_|g")"
  run mkdir -p "$BACKUP_DIR"
  run cp -a "$1" "$dest"
  [[ $MODE == apply ]] && info "backup: $dest"
  return 0
}

# install_file ORIGEM DESTINO  copia (com backup) ou compara no check.
install_file() {
  local src=$1 dst=$2
  case $MODE in
    check)
      if [[ -f $dst ]] && cmp -s "$src" "$dst"; then pass "$dst"
      else fail "$dst difere de ${src#"$REPO_DIR"/}"; fi ;;
    *)
      if [[ -f $dst ]] && cmp -s "$src" "$dst"; then info "já igual: $dst"; return 0; fi
      backup_file "$dst"
      run mkdir -p "$(dirname "$dst")"
      run cp "$src" "$dst" ;;
  esac
}

# check_path CAMINHO DESCRIÇÃO  (só no modo check)
check_path() {
  [[ $MODE == check ]] || return 0
  if [[ -e $1 ]]; then pass "$2"; else fail "$2 ausente ($1)"; fi
}

# fetch URL DESTINO  baixa para o cache (não baixa de novo se já existe).
fetch() {
  [[ -s $2 ]] && return 0
  run curl -fsSL --retry 2 -m 300 -o "$2" "$1"
}

# Versão principal do GNOME Shell, ex.: 42
shell_major() { gnome-shell --version 2>/dev/null | grep -oE '[0-9]+' | head -1; }
