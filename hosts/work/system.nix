{ lib, pkgs, ... }:

{
  # Input Monitoring and Accessibility are granted per binary path: grant both again after a kanata update.
  launchd.daemons.kanata.serviceConfig = {
    ProgramArguments = [
      (lib.getExe pkgs.kanata)
      "--cfg"
      "${./kanata.kbd}"
    ];
    RunAtLoad = true;
    KeepAlive = true;
    StandardOutPath = "/var/log/kanata.log";
    StandardErrorPath = "/var/log/kanata.log";
  };

  system.defaults.NSGlobalDomain."com.apple.swipescrolldirection" = true;
  # Natural scrolling is for the trackpad; Mos turns the mouse wheel back.
  system.defaults.CustomUserPreferences."com.caldis.Mos".reverse = true;

  homebrew = {
    onActivation.cleanup = "uninstall";

    brews = [
      "cmake"
      "colima"
      "cosign"
      "csvlens"
      "curl"
      "docker"
      "docker-buildx"
      "editorconfig"
      "enscript"
      "fontforge"
      "freerdp"
      "git-filter-repo"
      "glow"
      "gnu-sed"
      "gnu-tar"
      "golangci-lint"
      "grep"
      "imagemagick"
      "jpeg-xl"
      "lima-additional-guestagents"
      "llvm"
      "make"
      "mermaid-cli"
      "nmap"
      "ocrmypdf"
      "opencode"
      "pandoc"
      "parallel"
      "pass"
      "pinentry-mac"
      "pkgconf"
      "poppler"
      "powershell"
      "slides"
      "snowflake-cli"
      "trivy"
      "websocat"
      "xmlstarlet"
      "yq"
    ];

    casks = [
      "basictex"
      "betterdisplay"
      "caffeine"
      "claude-code"
      "cyberduck"
      "font-geist-mono-nerd-font"
      "font-iosevka-nerd-font"
      "font-symbols-only-nerd-font"
      "font-vollkorn"
      "jiggler"
      "mos"
    ];

    masApps = {
      # Installed under these older IDs; cleanup would remove them otherwise.
      iMovie = 408981434;
      Keynote = 361285480;
      "Keynote (409183694)" = 409183694;
      "Pages (409201541)" = 409201541;
      "Microsoft Excel" = 462058435;
      "Microsoft Outlook" = 985367838;
      "Microsoft PowerPoint" = 462062816;
      "Microsoft Word" = 462054704;
      Numbers = 409203825;
      OneDrive = 823766827;
      Pages = 361309726;
      Xcode = 497799835;
    };
  };
}
