# dots

My macOS setup, managed with [nix-darwin](https://github.com/nix-darwin/nix-darwin) and
[home-manager](https://github.com/nix-community/home-manager):

- **[Rift](https://github.com/acsandmann/rift)**, a tiling window manager with ten virtual workspaces.
- **A desk shell** written for [Quickshell](https://quickshell.org), running on my
  [macOS port](https://github.com/jayson-clark/quickshell/tree/macos). It has:
  - a thin top line with workspaces, the focused app, battery, network and the time;
  - a desk under the windows with a clock, switchable panels (services, notifications,
    repositories, system) and ASCII generative art;
  - a ⌘Space launcher for apps, files, git repositories, System Settings panes, sums,
    unit conversions and web search.
- macOS defaults, fonts and command line tools.

## Layout

```
install.sh             sets up a fresh Mac
flake.nix              inputs, the user and the `mac` system
nix/
  system.nix           user, home-manager, Homebrew
  defaults.nix         macOS settings
  fonts.nix            Geist and Geist Mono
  rift.nix             Rift and its launch agent
  shell.nix            Quickshell and the desk shell's launch agent
  tools.nix            command line tools
config/rift/           Rift's config.toml
quickshell/            the desk shell (QML)
```

## Install

Requirements: an Apple silicon Mac. On a fresh one, run:

```sh
bash -c "$(curl -fsSL https://raw.githubusercontent.com/jayson-clark/dots/main/install.sh)"
```

[`install.sh`](install.sh) installs Homebrew (with the Xcode Command Line Tools) and
[Determinate Nix](https://determinate.systems/nix/), clones this repository and the
Quickshell port into `~/Documents`, sets the user name in `flake.nix` to your account's,
and switches to the system. Run it again to pick up where it stopped.

After a switch, `darwin-rebuild` is on the path:

```sh
sudo darwin-rebuild switch --flake ~/Documents/dots#mac
```

Then grant Rift Accessibility access in System Settings › Privacy & Security, give
Quickshell Full Disk Access for the notifications panel, open Karabiner-Elements once
to allow its driver and Input Monitoring (Caps Lock as ⌃⌘), and log out and back in.

The desk shell runs straight from `quickshell/` in this checkout, so edits to it apply
without a rebuild. Changes to the port need a commit on its `macos` branch, then
`nix flake update quickshell` and a rebuild.

## Keys

Holding Caps Lock is ⌃⌘ (Karabiner-Elements, `nix/keyboard.nix`); tapped
alone it is Esc. Hold it while dragging to move a window from anywhere in it.

| Keys | Action |
|---|---|
| ⌘ H J K L | Move focus |
| ⌘⇧ H J K L | Move the window |
| ⌘ 1–0 | Go to workspace 1–10 |
| ⌘⇧ 1–0 | Send the window to workspace 1–10 |
| ⌘ Caps 1–0 | Go to the Rex window, then Rex session 1–10 |
| ⌘⇧ Space | Float or tile the window |
| ⌃⌘ F | Fullscreen |
| ⌃⌘ R | Resize mode (H J K L, Esc to leave) |
| ⌘ Enter | New terminal |
| ⌘ Space | Launcher |
| ⌘ Esc | Lock the screen |
| ⌃⌘ D | Select rows in the desk panel |
| ⌃⌘ 1–4 | Switch the desk panel |
| ⌃⌘ . | Next art |
| ⌃⌘ / | Show or hide the key cheatsheet |
| ⌃⌘ S | Restart the desk shell |
| ⌃⌘⇧ S | Rebuild the system in a terminal |
