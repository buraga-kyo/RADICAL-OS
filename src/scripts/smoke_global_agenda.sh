#!/bin/sh
set -eu

exhibidor="${1:-:97}"
duracao="${2:-8}"
raiz=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
temporario=$(mktemp -d)
pid_xephyr=''
pid_awesome=''

encerrar() {
  [ -z "$pid_awesome" ] || kill "$pid_awesome" 2>/dev/null || true
  [ -z "$pid_xephyr" ] || kill "$pid_xephyr" 2>/dev/null || true
  rm -rf "$temporario"
}
trap encerrar EXIT INT TERM

Xephyr "$exhibidor" -screen 1280x720 -ac -noreset >"$temporario/xephyr.log" 2>&1 &
pid_xephyr=$!
sleep 1
DISPLAY="$exhibidor" XDG_RUNTIME_DIR="$temporario" \
  awesome -c "$raiz/rc.lua" >"$temporario/awesome.log" 2>&1 &
pid_awesome=$!
sleep "$duracao"

if grep -q 'Error during a protected call' "$temporario/awesome.log"; then
  sed -n '/Error during a protected call/,+8p' "$temporario/awesome.log"
  exit 1
fi
kill -0 "$pid_awesome"
printf 'GLOBAL AGENDA carregada por %ss sem erro protegido.\n' "$duracao"
