#!/bin/sh
# Opens exactly one Terminal window, in the folder given as $1 if there is one,
# and runs the command given as $2 there if there is one.
#
# `tell application "Terminal" to do script` on its own opens two windows when
# Terminal is not running: launching it opens the startup window, then
# `do script` opens another. So when Terminal has to start, this waits for its
# startup window and runs the `cd` in that one instead.
exec /usr/bin/osascript - "${1:-}" "${2:-}" <<'EOF'
on run argv
	set dir to item 1 of argv
	if dir is "" then
		set cmd to ""
	else
		set cmd to "cd " & quoted form of dir
	end if
	set extra to item 2 of argv
	if extra is not "" then
		if cmd is "" then
			set cmd to extra
		else
			set cmd to cmd & " && " & extra
		end if
	end if

	if application "Terminal" is running then
		tell application "Terminal"
			do script cmd
			activate
		end tell
	else
		tell application "Terminal"
			activate
			repeat 100 times
				if (count of windows) > 0 then exit repeat
				delay 0.05
			end repeat
			if (count of windows) is 0 then
				do script cmd
			else if cmd is not "" then
				do script cmd in window 1
			end if
		end tell
	end if
end run
EOF
