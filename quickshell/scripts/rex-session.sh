#!/bin/sh
# Switches Rex to its Nth session, then brings the Rex window forward:
# 1 is the first session, 0 the tenth, as `rex ls` lists them. Rift runs this
# for ⌘ + Caps Lock + a digit.
#
# Rex has to allow actions from the command line for the session change:
# Settings › General › Remote Control.
set -u

rex=/etc/profiles/per-user/$(id -un)/bin/rex
rift=/opt/homebrew/bin/rift-cli
jq=/run/current-system/sw/bin/jq

key=${1:?usage: rex-session.sh DIGIT}
if [ "$key" = 0 ]; then index=9; else index=$((key - 1)); fi

# Change the session first, while Rex may still be out of sight, so the window
# shows up already on it.
session=$("$rex" ls --json | "$jq" -er --argjson i "$index" '.sessions[$i].session_id') || exit 0
client=$("$rex" client ls --json | "$jq" -er '
  [.clients[] | select(.info.kind == "app" and .info.platform == "macos")][0].client_id') || exit 0
"$rex" -C "$client" do session.select session_id="$session" >/dev/null

# Then bring the Rex window forward in one move: switch workspace only if it is
# on another one, and focus it only if it is not focused already.
target=$("$rift" query workspaces 2>/dev/null | "$jq" -c '
  [.[] | . as $w | .windows[] | select(.bundle_id == "com.superlogical.rex")
   | {ws: $w.index, active: $w.is_active, focused: .is_focused,
      id: .id, wsid: .window_server_id}] | first // empty')
if [ -z "$target" ]; then
  exec /usr/bin/open -b com.superlogical.rex
fi
field() { printf '%s' "$target" | "$jq" -c "$1"; }
[ "$(field .active)" = true ] || "$rift" execute workspace switch "$(field .ws)" >/dev/null
[ "$(field .focused)" = true ] || "$rift" execute window focus \
  --window-id "$(field .id)" --window-server-id "$(field .wsid)" >/dev/null
