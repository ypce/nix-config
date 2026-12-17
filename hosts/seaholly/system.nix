{ config, inputs, ... }:

{
  imports = [ inputs.nix-homebrew.darwinModules.nix-homebrew ];

  # Its fish integration runs `brew shellenv` on every start.
  nix-homebrew = {
    enable = true;
    enableFishIntegration = false;
    user = config.system.primaryUser;
    taps = {
      "homebrew/homebrew-core" = inputs.homebrew-core;
      "homebrew/homebrew-cask" = inputs.homebrew-cask;
    };
    mutableTaps = false;
  };
  homebrew.global.autoUpdate = false;

  system = {
    keyboard = {
      enableKeyMapping = true;
      remapCapsLockToEscape = true;
      # F5 -> F18 (HID 0x7_0000_003E -> 0x7_0000_006D), the dictation key in home/dictate.nix.
      userKeyMapping = [
        {
          HIDKeyboardModifierMappingSrc = 30064771134;
          HIDKeyboardModifierMappingDst = 30064771181;
        }
      ];
    };

    defaults = {
      NSGlobalDomain."com.apple.swipescrolldirection" = false;

      dock = {
        show-recents = false;
        autohide = false;
        show-process-indicators = true;
        launchanim = false;
        tilesize = 36;
        magnification = true;
        largesize = 48;
        persistent-apps = [
          { app = "/Applications/Helium.app"; }
          { app = "/Applications/Rex.app"; }
        ];
      };
    };
  };

  # nix-darwin's `killall Dock` brings the Dock back without the wallpaper.
  system.activationScripts.postActivation.text = ''
    echo "restarting the Dock agent..." >&2
    launchctl kickstart -k "gui/$(id -u ${config.system.primaryUser})/com.apple.Dock.agent" || true
  '';

  security.pam.services.sudo_local.touchIdAuth = true;

  homebrew = {
    onActivation.cleanup = "uninstall";
    taps = builtins.attrNames config.nix-homebrew.taps;
    casks = [
      "appcleaner"
      "claude"
      "discord"
      "libreoffice"
      "loop"
      "moonlight"
      "museeks"
      "proton-mail-bridge"
      "rawtherapee"
      "rustdesk"
      "signal"
      "slack"
      "tailscale-app"
      "tinycast"
      "tuta-mail"
      "vnc-viewer"
    ];
    masApps = {
      "Yubico Authenticator" = 1497506650;
      WhatsApp = 310633997;
    };
  };
}
