#!/usr/bin/env bash
set -euo pipefail

# Display X aninhado usado pro Xephyr. Se :2 já estiver em uso, mude aqui.
DISPLAY_NUM=:2

# Sobe um servidor X aninhado (Xephyr) dentro do GNOME, numa janela normal.
# -br          : fundo preto (evita tela branca ao abrir)
# -ac          : desativa controle de acesso X (evita erro de permissão local)
# -noreset     : não reseta o server quando o último client desconecta
# -resizeable  : permite redimensionar a janela do Xephyr pelo GNOME (arrastando borda)
# -screen      : resolução inicial da tela virtual
Xephyr -br -ac -noreset -resizeable -screen 3340x1440 "$DISPLAY_NUM" &
XEPHYR_PID=$!

# Espera o Xephyr terminar de inicializar antes de conectar o awesome nele.
sleep 1

# Roda o awesome apontando pro display do Xephyr (não pro display real do GNOME).
# Ele carrega a config normal de ~/.config/awesome/rc.lua.
DISPLAY="$DISPLAY_NUM" awesome &
AWESOME_PID=$!

# Mata os dois processos juntos ao fechar a janela do Xephyr (ou Ctrl+C aqui).
trap 'kill "$AWESOME_PID" "$XEPHYR_PID" 2>/dev/null' EXIT

# Segura o script até o Xephyr fechar (janela clicada no X ou processo morto).
wait "$XEPHYR_PID"
