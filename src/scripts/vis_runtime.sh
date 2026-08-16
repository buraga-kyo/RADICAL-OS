#!/usr/bin/env bash
# Constrói a VIS somente quando sua fonte muda e executa o artefacto em disco.
set -euo pipefail

raiz_airi="${1:-$HOME/Documentos/airi}"
raiz_cache="${XDG_CACHE_HOME:-$HOME/.cache}/awesome/vis-runtime"
selo="$raiz_cache/fonte.sha256"
executavel_principal="$raiz_airi/apps/stage-tamagotchi/out/main/index.js"
executavel_interface="$raiz_airi/apps/stage-tamagotchi/out/renderer/index.html"
electron_bin="$raiz_airi/apps/stage-tamagotchi/node_modules/.bin/electron"
pnpm_bin="${VIS_PNPM:-$(command -v pnpm || true)}"

[ -d "$raiz_airi/.git" ] || { printf '[VIS-CACHE] AIRI AUSENTE: %s\n' "$raiz_airi"; exit 1; }
[ -x "$pnpm_bin" ] || { printf '[VIS-CACHE] PNPM AUSENTE\n'; exit 1; }
[ -x "$electron_bin" ] || { printf '[VIS-CACHE] ELECTRON AUSENTE\n'; exit 1; }
mkdir -p "$raiz_cache"

# A assignatura contém a revisão, alterações rastreadas e arquivos novos das
# superfícies capazes de mudar o palco. O cache pessoal do editor fica de fora.
calcular_assinatura() {
  (
    cd "$raiz_airi"
    git rev-parse HEAD
    git diff --binary -- package.json pnpm-lock.yaml pnpm-workspace.yaml \
      apps/stage-tamagotchi packages
    git ls-files --others --exclude-standard -- apps/stage-tamagotchi packages \
      | sort | while IFS= read -r arquivo; do sha256sum "$arquivo"; done
  ) | sha256sum | awk '{print $1}'
}

assinatura_actual="$(calcular_assinatura)"
assinatura_guardada="$(sed -n '1p' "$selo" 2>/dev/null || true)"

if [ "$assinatura_actual" != "$assinatura_guardada" ] \
    || [ ! -s "$executavel_principal" ] || [ ! -s "$executavel_interface" ]; then
  printf '[VIS-CACHE] PRIMEIRA CONSTRUÇÃO · preparando artefacto\n'
  (cd "$raiz_airi" && "$pnpm_bin" -rF @proj-airi/stage-tamagotchi run build)
  printf '%s\n' "$assinatura_actual" > "$selo.tmp"
  mv -f "$selo.tmp" "$selo"
else
  printf '[VIS-CACHE] CACHE VALIDADO · compilação dispensada\n'
fi

printf '[VIS-CACHE] INICIANDO ARTEFACTO\n'
cd "$raiz_airi/apps/stage-tamagotchi"
exec "$electron_bin" .
