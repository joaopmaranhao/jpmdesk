#!/usr/bin/env bash
# VS Code: extensões de tema/ícones e chaves visuais do settings.json.
# Só mescla as chaves de config/vscode/settings.json; o resto do seu
# settings.json fica intacto.
source "$(dirname "$0")/lib.sh"

if ! need code; then
  warn "VS Code (comando 'code') não encontrado; pulando"
  exit 0
fi

log "Extensões do VS Code"
installed_ext=$(code --list-extensions 2>/dev/null | tr 'A-Z' 'a-z')
while read -r ext; do
  [[ -z $ext ]] && continue
  if grep -qx "$(echo "$ext" | tr 'A-Z' 'a-z')" <<<"$installed_ext"; then
    pass "extensão $ext"
  else
    [[ $MODE == check ]] && fail "extensão $ext não instalada"
    run code --install-extension "$ext" --force
  fi
done < "$REPO_DIR/config/vscode/extensions.txt"

log "settings.json (chaves visuais, tema: $VSCODE_THEME)"
SETTINGS="$HOME/.config/Code/User/settings.json"
[[ $MODE == apply ]] && backup_file "$SETTINGS"
python3 -I - "$REPO_DIR/config/vscode/settings.json" "$SETTINGS" "$MODE" "$VSCODE_THEME" "$CHECK_FILE" <<'PY'
import json, os, sys
frag_p, dst_p, mode, theme, check_file = sys.argv[1:]
frag = json.load(open(frag_p))
frag["workbench.colorTheme"] = theme
try:
    cur = json.load(open(dst_p))
except FileNotFoundError:
    cur = {}
except json.JSONDecodeError:
    # settings.json com comentários (JSONC): não arrisco reescrever.
    print("    \033[33m[aviso]\033[0m settings.json tem comentários; aplique as chaves de config/vscode/settings.json à mão")
    sys.exit(0)

def merge(base, add):
    for k, v in add.items():
        if isinstance(v, dict) and isinstance(base.get(k), dict):
            merge(base[k], v)
        else:
            base[k] = v
    return base

def contains(base, sub):
    return all(
        (contains(base.get(k, {}), v) if isinstance(v, dict) and isinstance(base.get(k), dict)
         else base.get(k) == v)
        for k, v in sub.items())

if mode == "check":
    for k, v in frag.items():
        ok = contains(cur, {k: v})
        print(f"    \033[32mok\033[0m  vscode {k}" if ok else f"    \033[31mdif\033[0m vscode {k}")
        if not ok:
            open(check_file, "a").write(f"vscode {k}\n")
elif mode == "dry-run":
    print(f"    mesclaria {len(frag)} chaves em {dst_p}")
else:
    os.makedirs(os.path.dirname(dst_p), exist_ok=True)
    json.dump(merge(cur, frag), open(dst_p, "w"), indent=4, ensure_ascii=False)
    print(f"    {len(frag)} chaves mescladas em {dst_p}")
PY
