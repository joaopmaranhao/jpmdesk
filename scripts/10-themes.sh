#!/usr/bin/env bash
# Tema GTK/Shell (Orchis), ícones (Tela) e cursor (Bibata).
source "$(dirname "$0")/lib.sh"

SRC="$CACHE_DIR/src"
BIBATA_VERSION="v2.0.7"

clone_or_update() { # URL DIR
  if [[ -d $2/.git ]]; then run git -C "$2" pull --ff-only -q
  else run git clone --depth 1 -q "$1" "$2"; fi
}

# ---- Orchis ------------------------------------------------------------------
log "Tema Orchis ($GTK_THEME)"
if [[ -d $HOME/.themes/$GTK_THEME ]]; then
  check_path "$HOME/.themes/$GTK_THEME" "tema $GTK_THEME"
  [[ $MODE == check ]] || info "já instalado"
else
  check_path "$HOME/.themes/$GTK_THEME" "tema $GTK_THEME"
  run mkdir -p "$SRC"
  clone_or_update https://github.com/vinceliuice/Orchis-theme.git "$SRC/Orchis-theme"
  orchis_variant=$([[ $ACCENT == blue ]] && echo default || echo "$ACCENT")
  run bash -c "cd '$SRC/Orchis-theme' && ./install.sh -t $orchis_variant -c $THEME_MODE"
fi

# ---- Tela --------------------------------------------------------------------
log "Ícones Tela ($ICON_THEME)"
if [[ -d $HOME/.local/share/icons/$ICON_THEME ]]; then
  check_path "$HOME/.local/share/icons/$ICON_THEME" "ícones $ICON_THEME"
  [[ $MODE == check ]] || info "já instalado"
else
  check_path "$HOME/.local/share/icons/$ICON_THEME" "ícones $ICON_THEME"
  run mkdir -p "$SRC"
  clone_or_update https://github.com/vinceliuice/Tela-icon-theme.git "$SRC/Tela-icon-theme"
  # Instala só a cor escolhida (gera as variantes normal, -dark e -light).
  run bash -c "cd '$SRC/Tela-icon-theme' && ./install.sh $ACCENT"
fi

# ---- Bibata ------------------------------------------------------------------
log "Cursor $CURSOR_THEME"
if [[ -d $HOME/.icons/$CURSOR_THEME ]]; then
  check_path "$HOME/.icons/$CURSOR_THEME" "cursor $CURSOR_THEME"
  [[ $MODE == check ]] || info "já instalado"
else
  check_path "$HOME/.icons/$CURSOR_THEME" "cursor $CURSOR_THEME"
  fetch "https://github.com/ful1e5/Bibata_Cursor/releases/download/$BIBATA_VERSION/$CURSOR_THEME.tar.xz" \
        "$CACHE_DIR/$CURSOR_THEME.tar.xz"
  run mkdir -p "$HOME/.icons"
  run tar -xJf "$CACHE_DIR/$CURSOR_THEME.tar.xz" -C "$HOME/.icons"
fi
