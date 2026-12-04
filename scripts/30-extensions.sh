#!/usr/bin/env bash
# Extensões do GNOME Shell: instala a versão compatível e habilita.
source "$(dirname "$0")/lib.sh"

SV="$(shell_major)"
[[ -n $SV ]] || die "não encontrei o gnome-shell"

# Baixadas do extensions.gnome.org (versão compatível com este GNOME).
EGO_EXTENSIONS=(
  dash-to-dock@micxgx.gmail.com
  blur-my-shell@aunetx
  rounded-window-corners@yilozt
  just-perfection-desktop@just-perfection
  compiz-alike-magic-lamp-effect@hermes83.github.com
)
# Vêm de pacotes do Ubuntu (00-packages.sh).
SYSTEM_EXTENSIONS=(
  user-theme@gnome-shell-extensions.gcampax.github.com
  ubuntu-appindicators@ubuntu.com
)
# A Ubuntu Dock conflita com o Dash to Dock (os dois usam o mesmo código).
CONFLICTING=(ubuntu-dock@ubuntu.com)
[[ $KEEP_DESKTOP_ICONS == 1 ]] || CONFLICTING+=(ding@rastersoft.com)

installed() { [[ -d $EXT_DIR/$1 || -d /usr/share/gnome-shell/extensions/$1 ]]; }

ext_install() {
  local uuid=$1 meta url
  if installed "$uuid"; then
    pass "extensão $uuid"; [[ $MODE == check ]] || info "já instalada: $uuid"; return 0
  fi
  if [[ $MODE == check ]]; then fail "extensão $uuid não instalada"; return 0; fi
  meta=$(curl -fsSL -m 30 "https://extensions.gnome.org/extension-info/?uuid=$uuid&shell_version=$SV") \
    || { warn "sem resposta do extensions.gnome.org para $uuid"; return 0; }
  url=$(python3 -I -c 'import sys,json; print(json.load(sys.stdin).get("download_url") or "")' <<<"$meta")
  if [[ -z $url ]]; then
    warn "$uuid não tem versão para o GNOME $SV; pulando (veja o README)"
    return 0
  fi
  fetch "https://extensions.gnome.org$url" "$CACHE_DIR/$uuid.zip"
  run gnome-extensions install --force "$CACHE_DIR/$uuid.zip"
  info "instalada: $uuid"
}

log "Extensões (GNOME $SV)"
for uuid in "${EGO_EXTENSIONS[@]}"; do ext_install "$uuid"; done
for uuid in "${SYSTEM_EXTENSIONS[@]}"; do
  if installed "$uuid"; then pass "extensão $uuid"
  else [[ $MODE == check ]] && fail "extensão $uuid ausente (pacote do Ubuntu)"
       [[ $MODE == check ]] || warn "$uuid ausente: rode o módulo de pacotes"; fi
done

log "Habilitando extensões"
# Atenção: a Ubuntu Dock (e a DING) são ligadas pelo modo de sessão do Ubuntu
# (/usr/share/gnome-shell/modes/ubuntu.json). Tirá-las de enabled-extensions
# não basta: só disabled-extensions tem prioridade sobre o modo de sessão.
# Sem isso, a Ubuntu Dock roda junto com o Dash to Dock e aparecem duas docks
# na visão geral e na grade de aplicativos.
current=$(gsettings get org.gnome.shell enabled-extensions)
current_off=$(gsettings get org.gnome.shell disabled-extensions)
want=()
for uuid in "${SYSTEM_EXTENSIONS[@]}" "${EGO_EXTENSIONS[@]}"; do
  # No apply, só habilita o que de fato foi instalado.
  if installed "$uuid" || [[ $MODE != apply ]]; then want+=("$uuid"); fi
done
[[ $KEEP_DESKTOP_ICONS == 1 ]] && want+=(ding@rastersoft.com)

if [[ $MODE == check ]]; then
  for uuid in "${want[@]}"; do
    if [[ $current == *"'$uuid'"* && $current_off != *"'$uuid'"* ]]; then pass "habilitada $uuid"
    else fail "não habilitada: $uuid"; fi
  done
  for uuid in "${CONFLICTING[@]}"; do
    if [[ $current_off == *"'$uuid'"* && $current != *"'$uuid'"* ]]; then pass "desabilitada $uuid"
    else fail "deveria estar em disabled-extensions: $uuid"; fi
  done
else
  lists=$(python3 -I - "$current" "$current_off" "${CONFLICTING[*]}" "${want[@]}" <<'PY'
import sys, ast
parse = lambda v: ast.literal_eval(v.replace('@as ', ''))
on, off = parse(sys.argv[1]), parse(sys.argv[2])
drop, want = sys.argv[3].split(), sys.argv[4:]
on = [u for u in on if u not in drop]
on += [u for u in want if u not in on]
off = [u for u in off if u not in want]
off += [u for u in drop if u not in off]
print(str(on)); print(str(off))
PY
)
  gset org.gnome.shell enabled-extensions "$(sed -n 1p <<<"$lists")"
  gset org.gnome.shell disabled-extensions "$(sed -n 2p <<<"$lists")"
  # Extensões novas só carregam após reiniciar o Shell (X11: Alt+F2 → r;
  # Wayland: sair e entrar na sessão).
fi
