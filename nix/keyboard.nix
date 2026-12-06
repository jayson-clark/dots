# Karabiner-Elements turns Caps Lock into Command+Control while held (Escape
# when tapped alone), so the shell's and Rift's Cmd+Ctrl keys, and dragging a
# window, take one key under the little finger instead of two.
# Karabiner wants its settings as a file of its own that it can write, and its
# background services cannot read ~/Documents, so neither a link into this
# checkout nor a read-only Nix store file will do. Each rebuild copies the
# settings from this checkout into place instead: changes made in Karabiner's
# own window last until the next rebuild, and belong in this repo to stay.
{ user, ... }:
{
  homebrew.casks = [ "karabiner-elements" ];

  home-manager.users.${user} =
    { lib, ... }:
    {
      home.activation.karabiner = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
        run mkdir -p "$HOME/.config/karabiner"
        run rm -f "$HOME/.config/karabiner/karabiner.json"
        run install -m 644 ${../config/karabiner/karabiner.json} "$HOME/.config/karabiner/karabiner.json"
      '';
    };
}
