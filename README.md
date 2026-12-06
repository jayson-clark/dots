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
flake.nix              inputs and the `mac` system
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

Requirements: an Apple silicon Mac and [Determinate Nix](https://determinate.systems/nix/).

The user name (`jayson`) and the checkout paths under `~/Documents` are set for my
machine throughout `flake.nix` and `nix/`; change them for yours.

```sh
git clone -b macos https://github.com/jayson-clark/quickshell ~/Documents/quickshell
git clone https://github.com/jayson-clark/dots ~/Documents/dots
cd ~/Documents/dots
sudo nix run nix-darwin/master#darwin-rebuild -- switch --flake .#mac   # the first time
sudo darwin-rebuild switch --flake .#mac          # after that
```

Then grant Rift Accessibility access in System Settings › Privacy & Security. The
notifications panel needs Full Disk Access for Quickshell.

The desk shell runs straight from `quickshell/` in this checkout, so edits to it apply
without a rebuild. Changes to the port need a commit on its `macos` branch, then
`nix flake update quickshell` and a rebuild.

## Keys

| Keys | Action |
|---|---|
| ⌘ H J K L | Move focus |
| ⌘⇧ H J K L | Move the window |
| ⌘ 1–0 | Go to workspace 1–10 |
| ⌘⇧ 1–0 | Send the window to workspace 1–10 |
| ⌘⇧ Space | Float or tile the window |
| ⌃⌘ F | Fullscreen |
| ⌃⌘ R | Resize mode (H J K L, Esc to leave) |
| ⌘ Enter | New terminal |
| ⌘ Space | Launcher |
| ⌘ Esc | Lock the screen |
| ⌃⌘ D | Select rows in the desk panel |
| ⌃⌘ 1–4 | Switch the desk panel |
| ⌃⌘ . | Next art |
