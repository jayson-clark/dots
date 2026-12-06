#!/bin/bash
# Sets up a fresh Mac with this configuration:
#
#   bash -c "$(curl -fsSL https://raw.githubusercontent.com/jayson-clark/dots/main/install.sh)"
#
# It installs Homebrew (which brings the Xcode Command Line Tools and git) and
# Determinate Nix, clones this repository and the Quickshell port into
# ~/Documents, then builds and switches to the `mac` system. It is safe to run
# again: every step skips what is already done.
set -euo pipefail

dots_repo=https://github.com/jayson-clark/dots
quickshell_repo=https://github.com/jayson-clark/quickshell
quickshell_branch=macos

# flake.nix and nix/shell.nix expect the checkouts here.
dots="$HOME/Documents/dots"
quickshell="$HOME/Documents/quickshell"

nix=/nix/var/nix/profiles/default/bin/nix
brew=/opt/homebrew/bin/brew

step() { printf '\n\033[1m==> %s\033[0m\n' "$*"; }
fail() { printf '\033[31merror:\033[0m %s\n' "$*" >&2; exit 1; }

[ "$(uname -s)" = Darwin ] || fail "this sets up macOS."
[ "$(uname -m)" = arm64 ] || fail "this configuration is for Apple silicon."
[ "$(id -u)" != 0 ] || fail "run this as your own user, not with sudo; it asks for your password itself."

user=$(id -un)

step "Asking for your password once, for the steps that need sudo"
sudo -v
# Keeps sudo's ticket fresh until this script ends.
while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done 2>/dev/null &
keepalive=$!
trap 'kill "$keepalive" 2>/dev/null || true' EXIT

# Homebrew's installer also installs the Command Line Tools, and with them git.
if [ ! -x "$brew" ]; then
  step "Installing Homebrew and the Command Line Tools"
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
else
  step "Homebrew is installed"
fi
eval "$("$brew" shellenv)"

if ! /usr/bin/xcode-select -p >/dev/null 2>&1; then
  fail "the Command Line Tools are missing; run 'xcode-select --install', then this again."
fi

if [ ! -x "$nix" ]; then
  step "Installing Determinate Nix"
  curl --proto '=https' --tlsv1.2 -fsSL https://install.determinate.systems/nix | sh -s -- install --no-confirm
else
  step "Nix is installed"
fi
# shellcheck disable=SC1091
. /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh

# Full clones: the flake locks the port by revision count as well as hash.
clone() {
  if [ -d "$3/.git" ]; then
    echo "$3 is already a checkout; leaving it as it is."
  else
    [ ! -e "$3" ] || fail "$3 exists but is not a git checkout; move it away and run this again."
    git clone --branch "$2" "$1" "$3"
  fi
}
step "Cloning the configuration and the Quickshell port into ~/Documents"
mkdir -p "$HOME/Documents"
clone "$quickshell_repo" "$quickshell_branch" "$quickshell"
clone "$dots_repo" main "$dots"

# The flake names its one user and the port's path; point them at this account.
if ! grep -q "user = \"$user\";" "$dots/flake.nix"; then
  step "Setting the user to $user in flake.nix"
  sed -i '' \
    -e "s|^\( *user = \)\"[^\"]*\";|\1\"$user\";|" \
    -e "s|git+file:///Users/[^/]*/Documents/quickshell|git+file://$HOME/Documents/quickshell|" \
    "$dots/flake.nix"
fi

# nix-darwin manages these and refuses to overwrite files it does not recognise.
# The stock ones (and the lines the Nix installer added) are kept beside them.
moved=()
for f in /etc/bashrc /etc/zshrc /etc/zshenv /etc/zprofile; do
  if [ -f "$f" ] && [ ! -L "$f" ] && [ ! -e "$f.before-nix-darwin" ]; then
    sudo mv "$f" "$f.before-nix-darwin"
    moved+=("$f")
  fi
done
restore() {
  for f in ${moved[@]+"${moved[@]}"}; do
    [ -e "$f" ] || sudo mv "$f.before-nix-darwin" "$f"
  done
}

step "Building and switching to the system (the first build compiles Quickshell and takes a while)"
if [ -x /run/current-system/sw/bin/darwin-rebuild ]; then
  rebuild=(/run/current-system/sw/bin/darwin-rebuild)
else
  rebuild=("$nix" run nix-darwin/master#darwin-rebuild --)
fi
if ! sudo -H "${rebuild[@]}" switch --flake "$dots#mac"; then
  restore
  fail "the switch failed; see above. Fix it and run this again."
fi
# A relock under sudo leaves flake.lock owned by root.
sudo chown "$user" "$dots/flake.lock"

cat <<'EOF'

Done. What is left is what macOS only lets you do by hand:

  1. System Settings › Privacy & Security › Accessibility: turn on Rift.
  2. System Settings › Privacy & Security › Full Disk Access: add
     ~/Applications/Quickshell.app, for the notifications panel.
  3. Open Karabiner-Elements once and allow its driver extension and
     Input Monitoring, so Caps Lock works as Cmd+Ctrl.
  4. Log out and back in, so the menu bar, key repeat and other settings apply.

After that, rebuild with:  sudo darwin-rebuild switch --flake ~/Documents/dots#mac
EOF
