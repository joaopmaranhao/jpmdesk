#!/usr/bin/env bash
# Fontes: Inter (interface) e Nerd Fonts JetBrainsMono e Mononoki (terminal).
source "$(dirname "$0")/lib.sh"

FONT_DIR="$HOME/.local/share/fonts"
INTER_VERSION="v4.1"
changed=0

# (sem grep -q: com pipefail ele fecharia o pipe cedo e daria falso negativo)
has_font() { fc-list : family | grep -iE "^$1(,|$)" >/dev/null; }

log "Fonte Inter"
if has_font "Inter"; then
  pass "fonte Inter"; [[ $MODE == check ]] || info "já instalada"
else
  [[ $MODE == check ]] && fail "fonte Inter ausente"
  fetch "https://github.com/rsms/inter/releases/download/$INTER_VERSION/Inter-${INTER_VERSION#v}.zip" \
        "$CACHE_DIR/inter.zip"
  run mkdir -p "$FONT_DIR/Inter"
  # Usa os TTF estáticos (melhor renderização no GTK que a fonte variável).
  run unzip -oqj "$CACHE_DIR/inter.zip" 'extras/ttf/Inter-*.ttf' -d "$FONT_DIR/Inter"
  changed=1
fi

for nf in JetBrainsMono Mononoki; do
  log "Nerd Font $nf"
  if has_font "$nf Nerd Font"; then
    pass "fonte $nf Nerd Font"; [[ $MODE == check ]] || info "já instalada"
  else
    [[ $MODE == check ]] && fail "fonte $nf Nerd Font ausente"
    fetch "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/$nf.zip" "$CACHE_DIR/$nf.zip"
    run mkdir -p "$FONT_DIR/$nf"
    run unzip -oq "$CACHE_DIR/$nf.zip" -d "$FONT_DIR/$nf"
    changed=1
  fi
done

if [[ $changed == 1 ]]; then run fc-cache -f "$FONT_DIR"; fi
