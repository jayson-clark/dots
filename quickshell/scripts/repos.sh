#!/bin/sh
# Git repositories under the given folders (two levels deep) and their state.
# With --ci first, also the latest GitHub Actions run of the current branch.
# Output, tab separated: path branch changes ahead behind last-commit ci
ci=0
[ "$1" = "--ci" ] && { ci=1; shift; }
[ "$ci" = 1 ] && ! gh auth status >/dev/null 2>&1 && ci=0

for root in "$@"; do
  [ -d "$root" ] || continue
  find "$root" -mindepth 1 -maxdepth 3 -name .git -prune 2>/dev/null
done | sort -u | while read -r git; do
  repo=$(dirname "$git")
  status=$(git -C "$repo" status --porcelain=v2 --branch 2>/dev/null) || continue
  branch=$(printf '%s\n' "$status" | sed -n 's/^# branch.head //p')
  ab=$(printf '%s\n' "$status" | sed -n 's/^# branch.ab //p')
  ahead=$(printf '%s' "$ab" | sed -n 's/^+\([0-9]*\).*/\1/p')
  behind=$(printf '%s' "$ab" | sed -n 's/.*-\([0-9]*\)$/\1/p')
  changes=$(printf '%s\n' "$status" | grep -vc '^#')
  last=$(git -C "$repo" log -1 --format=%ct 2>/dev/null)
  run=""
  if [ "$ci" = 1 ]; then
    run=$(cd "$repo" && gh run list -L 1 --branch "$branch" --json status,conclusion \
      -q '.[0] | "\(.status) \(.conclusion)"' 2>/dev/null)
  fi
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$repo" "$branch" "$changes" "${ahead:-0}" "${behind:-0}" "${last:-0}" "$run"
done
