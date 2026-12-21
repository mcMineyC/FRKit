#!/bin/sh
# Drive an FRKit app over SSH (development aid; turns the debug channel on if it is off).
#   tools/drive.sh <ip> <AppName> <out.jpg|-> 'key 4' 'key 5' 'wait 2' snap
# AppName is FRKConfig.appName (the log is Logs/<AppName>.log). The debug prefix is AppName
# lowercased; set FRK_DEBUG_PREFIX if the app sets FRKConfig.debugPrefix to something else.
# Actions: 1 Menu, 3 Up, 4 Down, 5 Select, 6 Left, 7 Right, 10 Play/Pause.
# Runs the commands, waits for them to finish, prints new log lines, and if the
# batch contains "snap" copies the screenshot to <out.jpg>.
# The debug channel starts when the app loads, so the first run after touching the flag file
# needs an app restart (killall AppleTV).
IP="$1"; APP="$2"; OUT="$3"
[ -n "$IP" ] && [ -n "$APP" ] && [ -n "$OUT" ] || { sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 1; }
shift 3
DIR="$(cd "$(dirname "$0")" && pwd)"
P="${FRK_DEBUG_PREFIX:-$(echo "$APP" | tr '[:upper:]' '[:lower:]')}"
CMDS=$(printf '%s\n' "$@")
sh "$DIR/atv.sh" "$IP" "
  C=/var/mobile/Library/Caches; L=/var/mobile/Library/Logs/$APP.log
  touch \$C/${P}debug; n=\$(wc -l < \$L 2>/dev/null || echo 0)
  rm -f \$C/${P}cmd.done
  printf '%s\n' '$CMDS' > \$C/${P}cmd.tmp && mv \$C/${P}cmd.tmp \$C/${P}cmd
  i=0; until [ -f \$C/${P}cmd.done ] || [ \$i -ge 300 ]; do sleep 0.2; i=\$((i+1)); done
  [ -f \$C/${P}cmd.done ] || echo 'TIMEOUT waiting for app (is it running with the debug flag?)'
  tail -n +\$((n+1)) \$L
" >&2
case "$CMDS" in *snap*) [ "$OUT" != "-" ] && sh "$DIR/atv.sh" "$IP" "cat /var/mobile/Library/Caches/${P}snap.jpg" > "$OUT";; esac
