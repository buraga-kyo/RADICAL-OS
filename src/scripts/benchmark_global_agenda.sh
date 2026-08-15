#!/bin/sh
set -eu

quantidade="${1:-30}"
destino="${2:-/tmp/global_agenda_metricas.tsv}"
raiz=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
consulta="$raiz/src/scripts/agenda_metrics.lua"

command -v awesome-client >/dev/null
: > "$destino"
printf 'instante\tcpu\trss_kib\tagenda\n' >> "$destino"

indice=0
while [ "$indice" -lt "$quantidade" ]; do
  processo=$(pgrep -n awesome || true)
  if [ -n "$processo" ]; then
    uso=$(ps -p "$processo" -o %cpu= -o rss= | awk '{$1=$1; print}')
  else
    uso='-- --'
  fi
  set -- $uso
  cpu="$1"
  rss="$2"
  retrato=$(awesome-client < "$consulta" 2>/dev/null | tr '\n\t' '  ')
  printf '%s\t%s\t%s\t%s\n' "$(date +%s.%N)" "$cpu" "$rss" "$retrato" >> "$destino"
  indice=$((indice + 1))
  sleep 1
done

printf '%s\n' "$destino"
