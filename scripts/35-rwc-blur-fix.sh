#!/usr/bin/env bash
# Correção de compatibilidade: Rounded Window Corners (yilozt, v11 / GNOME 42)
# + Blur my Shell com desfoque por aplicativo.
#
# Problema: no X11 o Rounded Window Corners aplica o efeito ao PRIMEIRO filho
# da janela, mas o Blur my Shell insere a camada de desfoque exatamente nessa
# posição. Resultado (dependendo da ordem de carga): cantos quadrados, ou
# janela maximizada com margem e barra de título cortada.
# Correção: usar o ÚLTIMO filho (a superfície real da janela, o mesmo critério
# que o Blur my Shell usa). Também impede cantos arredondados em tela cheia
# quando "manter em maximizadas" está ligado.
#
# É preciso reiniciar o GNOME Shell depois (o código das extensões fica em
# cache: desabilitar/habilitar não recarrega os arquivos).
source "$(dirname "$0")/lib.sh"

UUID=rounded-window-corners@yilozt
DIR="$EXT_DIR/$UUID"

log "Correção Rounded Window Corners + Blur my Shell"
if [[ ! -d $DIR ]]; then
  [[ $MODE == check ]] && fail "extensão $UUID ausente"
  [[ $MODE == check ]] || warn "$UUID não instalada; nada a corrigir"
  exit 0
fi

status=0
python3 -I - "$DIR" "$MODE" "$BACKUP_DIR/rwc-original" <<'PY' || status=$?
import os, shutil, sys
d, mode, bak = sys.argv[1:]
PATCHES = [
  ("manager/rounded_corners_manager.js",
   "return type == WindowClientType.X11 ? actor.get_first_child () : actor",
   "return type == WindowClientType.X11 ? actor.get_last_child () : actor"),
  ("utils/ui.js",
   "? actor.first_child.get_effect (name)",
   "? actor.get_last_child ().get_effect (name)"),
  ("utils/ui.js",
   "(maximized && cfg.keep_rounded_corners.maximized) ||",
   "(maximized && !fullscreen && cfg.keep_rounded_corners.maximized) ||"),
]
bad = changed = 0
for rel, old, new in PATCHES:
    p = os.path.join(d, rel)
    s = open(p).read()
    if new in s:
        print(f"    \033[32mok\033[0m  {rel}: já corrigido" if mode == "check" else f"    já corrigido: {rel}")
    elif s.count(old) == 1:
        if mode == "check":
            print(f"    \033[31mdif\033[0m {rel}: sem a correção"); bad += 1
        elif mode == "dry-run":
            print(f"    corrigiria {rel}: {old!r} -> {new!r}")
        else:
            os.makedirs(bak, exist_ok=True)
            b = os.path.join(bak, rel.replace("/", "_"))
            if not os.path.exists(b): shutil.copy2(p, b)
            open(p, "w").write(s.replace(old, new)); changed += 1
            print(f"    corrigido: {rel}")
    else:
        print(f"    \033[33m[aviso]\033[0m {rel}: trecho não encontrado (versão diferente da extensão?); não alterei")
        bad += 1 if mode == "check" else 0
sys.exit(1 if bad else 0)
PY
if [[ $MODE == check && $status != 0 ]]; then echo "rwc-blur-fix pendente" >> "$CHECK_FILE"; fi
exit 0
