{
  config,
  pkgs,
  inputs,
  ...
}:

let
  home = config.users.users.vp.home;
in
{
  imports = [ ./nix-gc.nix ];

  nix.enable = false;

  environment.shells = [ pkgs.fish ];

  programs.fish = {
    enable = true;
    useBabelfish = true;
  };

  # Static `brew shellenv`: 11 ms per fish.
  environment.systemPath = [
    "${config.homebrew.prefix}/bin"
    "${config.homebrew.prefix}/sbin"
  ];
  environment.variables.HOMEBREW_PREFIX = config.homebrew.prefix;

  environment.systemPackages = [
    (pkgs.writeShellScriptBin "brew-upgrade" ''
      exec ${config.homebrew.prefix}/bin/brew bundle "$@"
    '')
  ];

  users.users.vp.home = "/Users/vp";

  system = {
    primaryUser = "vp";
    configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;
    stateVersion = 6;

    defaults = {
      NSGlobalDomain = {
        NSAutomaticCapitalizationEnabled = false;
        ApplePressAndHoldEnabled = false;
        InitialKeyRepeat = 13;
        AppleInterfaceStyle = "Dark";
        AppleKeyboardUIMode = 3;
        KeyRepeat = 2;
      };

      ".GlobalPreferences"."com.apple.mouse.scaling" = 1.0;
      CustomUserPreferences.NSGlobalDomain."com.apple.mouse.linear" = true;

      trackpad.Clicking = true;
      controlcenter.BatteryShowPercentage = true;

      screencapture = {
        location = "${home}/Pictures/";
        type = "png";
      };

      finder = {
        NewWindowTarget = "Other";
        NewWindowTargetPath = "file://${home}/";
        _FXSortFoldersFirst = true;
        FXDefaultSearchScope = "SCcf";
        FXPreferredViewStyle = "clmv";
        ShowPathbar = true;
      };

      WindowManager.EnableStandardClickToShowDesktop = false;
    };
  };

  nixpkgs.hostPlatform = "aarch64-darwin";
  nixpkgs.config.allowUnfree = true;

  homebrew = {
    enable = true;
    global.brewfile = true;
    brews = [ "mas" ];
    casks = [
      "eqmac"
      "helium-browser"
      "keepassxc"
      "leader-key"
      "localsend"
      "rex-app"
    ];
    masApps."Windows App" = 1295203466;
  };
}
