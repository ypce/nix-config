{ config, pkgs, ... }:

{
  imports = [
    ./identity.nix
    ./email.nix
  ];

  home.packages = with pkgs; [
    ncdu
    coreutils
    rsync
    gphoto2
    f3
    exiftool
    mpv
    fava
    python3Packages.beanquery
    claude-code
    codex
    qmk
  ];

  # macOS ptpcamerad grabs the camera and launchd restarts it, so keep killing it.
  programs.fish.functions.camera-import = ''
    mkdir -p ~/Pictures/Camera/import; and pushd ~/Pictures/Camera/import; or return
    fish -c 'while true; pkill -9 ptpcamerad; sleep 1; end' &
    set -l killer $last_pid
    gphoto2 --get-all-files --skip-existing
    kill $killer
    popd
    test -n "$argv[1]"; and rsync -a --info=progress2 ~/Pictures/Camera/import/ $argv[1]/
  '';

  programs.aria2 = {
    enable = true;

    settings = {
      dir = "${config.home.homeDirectory}/Downloads/Completed";
      enable-mmap = true;
      disk-cache = "64M";
      file-allocation = "none";
      continue = true;
      split = 16;
      min-split-size = "1M";
      max-tries = 3;
      max-connection-per-server = 16;
      allow-overwrite = true;
      log-level = "notice";
    };
  };
}
