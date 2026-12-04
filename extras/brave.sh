#!/usr/bin/env bash
# Brave com o visual do jpmdesk: tema GTK (cores do Orchis), fontes do
# sistema, barra limpa, abas verticais recolhidas e nova aba sem patrocínio.
#
# Uso: extras/brave.sh [--dry-run|--restaurar]
#   O Brave precisa estar FECHADO (aberto, ele sobrescreve as preferências).
#   Antes de mudar, salva Preferences e Local State em
#   ~/.local/share/jpmdesk/backup/brave-<data>/ ; --restaurar volta o último.
#
# As chaves usadas foram conferidas no binário do Brave 1.96 (Chromium 154).
set -euo pipefail

PROFILE_DIR="${BRAVE_DIR:-$HOME/.config/BraveSoftware/Brave-Browser}"
BACKUPS="$HOME/.local/share/jpmdesk/backup"
UI_FONT_FAMILY="${UI_FONT_FAMILY:-Inter}"
MONO_FONT_FAMILY="${MONO_FONT_FAMILY:-JetBrainsMono Nerd Font}"
MODE=apply
case ${1:-} in --dry-run) MODE=dry-run ;; --restaurar) MODE=restore ;; "") ;; *) sed -n '2,10p' "$0"; exit 1 ;; esac

[[ -f $PROFILE_DIR/Default/Preferences ]] || { echo "perfil do Brave não encontrado em $PROFILE_DIR" >&2; exit 1; }
if [[ $MODE != dry-run ]] && pgrep -x brave >/dev/null; then
  echo "Feche o Brave antes (menu > Sair, ou Ctrl+Shift+Q) e rode de novo." >&2
  echo "Depois de reabrir, Ctrl+Shift+T recupera as abas." >&2
  exit 1
fi

if [[ $MODE == restore ]]; then
  last=$(ls -d "$BACKUPS"/brave-* 2>/dev/null | sort | tail -1)
  [[ -n $last ]] || { echo "nenhum backup do Brave em $BACKUPS" >&2; exit 1; }
  cp -a "$last/Preferences" "$PROFILE_DIR/Default/Preferences"
  cp -a "$last/Local State" "$PROFILE_DIR/Local State"
  echo "Restaurado: $last"; exit 0
fi

if [[ $MODE == apply ]]; then
  b="$BACKUPS/brave-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$b"
  cp -a "$PROFILE_DIR/Default/Preferences" "$PROFILE_DIR/Local State" "$b/"
  echo "Backup: $b  (para voltar: extras/brave.sh --restaurar)"
fi

python3 -I - "$PROFILE_DIR" "$MODE" "$UI_FONT_FAMILY" "$MONO_FONT_FAMILY" <<'PY'
import json, os, sys
d, mode, ui, mono = sys.argv[1:]

PREFS = {
    # Aparência: tema GTK = cores do tema do sistema (Orchis-Dark)
    "extensions.theme.system_theme": 1,           # 0 padrão, 1 GTK, 2 Qt
    "extensions.theme.id": "",
    # Fontes dos sites que não escolhem a própria
    "webkit.webprefs.fonts.standard.Zyyy": ui,
    "webkit.webprefs.fonts.sansserif.Zyyy": ui,
    "webkit.webprefs.fonts.fixed.Zyyy": mono,
    # Barra de ferramentas limpa
    "brave.rewards.show_brave_rewards_button_in_location_bar": False,
    "brave.wallet.show_wallet_icon_on_toolbar": False,
    "brave.ai_chat.show_toolbar_button": False,
    "brave.today.should_show_toolbar_button": False,
    # Favoritos só na nova aba
    "bookmark_bar.show_on_all_tabs": False,
    "brave.always_show_bookmark_bar_on_ntp": True,
    # Abas verticais recolhidas, abrem ao passar o mouse
    "brave.tabs.vertical_tabs_enabled": True,
    "brave.tabs.vertical_tabs_collapsed": True,
    "brave.tabs.vertical_tabs_floating_enabled": True,
    "brave.tabs.vertical_tabs_show_title_on_window": False,
    # Nova aba: sem patrocínio, notícias e cartões; relógio visível
    "brave.new_tab_page.show_branded_background_image": False,
    "brave.new_tab_page.show_sponsored_sites": False,
    "brave.new_tab_page.show_brave_news": False,
    "brave.new_tab_page.show_rewards": False,
    "brave.new_tab_page.show_brave_vpn": False,
    "brave.new_tab_page.show_together": False,
    "brave.new_tab_page.show_clock": True,
}
LOCAL_STATE = {
    "brave.dark_mode": 0,                          # 0 segue o sistema (escuro)
    "hardware_acceleration_mode.enabled": True,
    "performance_tuning.high_efficiency_mode.state": 2,   # Economia de memória ligada
}

def get(o, k):
    for p in k.split("."):
        if not isinstance(o, dict) or p not in o: return "(padrão)"
        o = o[p]
    return o

def put(o, k, v):
    *path, last = k.split(".")
    for p in path:
        o = o.setdefault(p, {})
    o[last] = v

for fname, wanted in (("Default/Preferences", PREFS), ("Local State", LOCAL_STATE)):
    path = os.path.join(d, fname)
    data = json.load(open(path))
    print(f"== {fname}")
    for k, v in wanted.items():
        cur = get(data, k)
        mark = "=" if cur == v else "→"
        print(f"   {mark} {k}: {json.dumps(cur, ensure_ascii=False)} {'' if cur == v else '-> ' + json.dumps(v, ensure_ascii=False)}")
        put(data, k, v)
    if mode == "apply":
        tmp = path + ".jpmdesk-tmp"
        json.dump(data, open(tmp, "w"), separators=(",", ":"), ensure_ascii=False)
        json.load(open(tmp))          # confere que o JSON gravado é válido
        os.replace(tmp, path)
print("dry-run: nada foi gravado" if mode == "dry-run" else "Pronto. Abra o Brave.")
PY
