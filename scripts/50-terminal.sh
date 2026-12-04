#!/usr/bin/env bash
# Terminal: zsh + Oh My Zsh + Starship, Kitty (divisões, abas, paleta Nord).
source "$(dirname "$0")/lib.sh"

log "zsh e Oh My Zsh"
if [[ -d $HOME/.oh-my-zsh ]]; then
  pass "Oh My Zsh"; [[ $MODE == check ]] || info "Oh My Zsh já instalado"
else
  [[ $MODE == check ]] && fail "Oh My Zsh ausente"
  fetch https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh "$CACHE_DIR/omz-install.sh"
  # ZSH explícito: um $ZSH herdado do shell atual faria o instalador abortar.
  run env ZSH="$HOME/.oh-my-zsh" RUNZSH=no CHSH=no sh "$CACHE_DIR/omz-install.sh" --unattended
fi

login_shell=$(getent passwd "$USER" | cut -d: -f7)
if [[ $login_shell == */zsh ]]; then
  pass "shell de login é zsh"
else
  [[ $MODE == check ]] && fail "shell de login é $login_shell (esperado zsh)"
  [[ $MODE == check ]] || info "trocando o shell de login para zsh (pede a sua senha)"
  run chsh -s "$(command -v zsh)"
fi

log "Starship"
if need starship; then
  pass "starship"; [[ $MODE == check ]] || info "starship já instalado"
else
  [[ $MODE == check ]] && fail "starship ausente"
  fetch https://starship.rs/install.sh "$CACHE_DIR/starship-install.sh"
  run mkdir -p "$HOME/.local/bin"
  run sh "$CACHE_DIR/starship-install.sh" -y -b "$HOME/.local/bin"
fi
INIT='eval "$(starship init zsh)"'
if grep -qF "$INIT" "$HOME/.zshrc" 2>/dev/null; then
  pass ".zshrc inicializa o starship"
else
  [[ $MODE == check ]] && fail ".zshrc não inicializa o starship"
  backup_file "$HOME/.zshrc"
  run bash -c "printf '\n%s\n' '$INIT' >> '$HOME/.zshrc'"
fi
install_file "$REPO_DIR/config/starship.toml" "$HOME/.config/starship.toml"

log "Kitty"
# Gera o kitty.conf com o fundo e a opacidade do jpmdesk.conf.
rendered="$CACHE_DIR/kitty.conf"
sed -e "s/^background_opacity .*/background_opacity $TERM_OPACITY/" \
    -e "s/^background #.*/background $TERM_BG/" \
    "$REPO_DIR/config/kitty/kitty.conf" > "$rendered"
install_file "$rendered" "$HOME/.config/kitty/kitty.conf"
# Recarrega as janelas abertas do Kitty.
if [[ $MODE == apply ]] && pgrep -x kitty >/dev/null; then pkill -USR1 -x kitty || true; fi
