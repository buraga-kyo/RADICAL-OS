#!/bin/sh
set -eu

exhibidor="${1:-:96}"
raiz=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
temporario=$(mktemp -d)
pid_xephyr=''

encerrar() {
  [ -z "$pid_xephyr" ] || kill "$pid_xephyr" 2>/dev/null || true
  rm -rf "$temporario"
}
trap encerrar EXIT INT TERM

Xephyr "$exhibidor" -screen 1280x720 -ac -noreset >"$temporario/xephyr.log" 2>&1 &
pid_xephyr=$!
sleep 1

dbus-run-session -- sh -c '
  export DISPLAY="$1" XDG_RUNTIME_DIR="$2"
  awesome -c "$3/rc.lua" >"$2/awesome.log" 2>&1 &
  processo=$!
  sleep 4
  awesome-client "screen.primary.global_agenda.deck_step(1); return true" >/dev/null
  sleep 2
  kill "$processo"
  wait "$processo" || true
' sh "$exhibidor" "$temporario" "$raiz"

if grep -q 'Error during a protected call' "$temporario/awesome.log"; then
  sed -n '/Error during a protected call/,+8p' "$temporario/awesome.log"
  exit 1
fi
printf 'GLOBAL AGENDA navegou sem erro protegido.\n'
