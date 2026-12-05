#!/bin/sh
# Listening TCP servers started from inside $HOME (dev servers, not system
# agents, which run from /), then Docker containers with published ports.
# Output, tab separated: kind port pid command cwd elapsed
lsof -nP -iTCP -sTCP:LISTEN -Fpcn 2>/dev/null | awk '
  /^p/ { pid = substr($0, 2) }
  /^c/ { cmd = substr($0, 2) }
  /^n/ { n = substr($0, 2); sub(/.*:/, "", n); if (!seen[n]++) print pid "\t" n "\t" cmd }
' | while IFS="$(printf '\t')" read -r pid port cmd; do
  cwd=$(lsof -a -d cwd -p "$pid" -Fn 2>/dev/null | sed -n 's/^n//p' | head -1)
  case "$cwd" in
    "$HOME"/*) ;;
    *) continue ;;
  esac
  elapsed=$(ps -o etime= -p "$pid" 2>/dev/null | tr -d ' ')
  printf 'process\t%s\t%s\t%s\t%s\t%s\n' "$port" "$pid" "$cmd" "$cwd" "$elapsed"
done

if command -v docker >/dev/null 2>&1; then
  docker ps --format '{{.Names}}\t{{.Ports}}\t{{.Status}}' 2>/dev/null | while IFS="$(printf '\t')" read -r name ports status; do
    port=$(printf '%s' "$ports" | sed -n 's/.*:\([0-9]*\)->.*/\1/p' | head -1)
    printf 'docker\t%s\t\t%s\t\t%s\n' "${port:--}" "$name" "$status"
  done
fi
