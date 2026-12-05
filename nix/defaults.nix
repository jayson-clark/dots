# What would otherwise be clicked through in System Settings.
{ ... }:
{
  system.defaults = {
    NSGlobalDomain = {
      # The shell's top line shows instead; the menu bar appears at the top edge.
      _HIHideMenuBar = true;
      ApplePressAndHoldEnabled = false;
      KeyRepeat = 2;
      InitialKeyRepeat = 15;
      AppleShowAllExtensions = true;
      AppleInterfaceStyle = "Dark";
      NSAutomaticWindowAnimationsEnabled = false;
    };
    CustomUserPreferences.NSGlobalDomain.AppleMenuBarVisibleInFullscreen = false;

    dock = {
      autohide = true;
      autohide-delay = 0.0;
      show-recents = false;
      mru-spaces = false;
      tilesize = 44;
    };

    # Clicking the desktop belongs to the desk, not to "show desktop".
    WindowManager = {
      EnableStandardClickToShowDesktop = false;
      # The desk takes the place of desktop widgets.
      StandardHideWidgets = true;
    };

    finder = {
      AppleShowAllFiles = true;
      FXPreferredViewStyle = "Nlsv";
      ShowPathbar = true;
      ShowStatusBar = true;
    };

    screencapture = {
      location = "~/Pictures/Screenshots";
      type = "png";
    };
  };

  system.activationScripts.postActivation.text = ''
    # Frees Cmd+Space (symbolic hotkey 64) from Spotlight for the shell's launcher.
    sudo -u jayson /usr/bin/defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 64 \
      '<dict><key>enabled</key><false/><key>value</key><dict><key>type</key><string>standard</string><key>parameters</key><array><integer>32</integer><integer>49</integer><integer>1048576</integer></array></dict></dict>'
    sudo -u jayson /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
    sudo -u jayson mkdir -p /Users/jayson/Pictures/Screenshots
  '';
}
