{
  config,
  lib,
  pkgs,
  ...
}:

let
  # Generated at build time, not on every fish start (6 ms each).
  sourceAtBuild =
    name: pkg: args:
    "source ${pkgs.runCommand "${name}.fish" { } "${lib.getExe pkg} ${args} > $out"}";
in
{
  programs.fish = {
    enable = true;

    # Not home.sessionPath: that applies once per login session, so shells
    # under a running terminal never see a change.
    shellInit = "fish_add_path --path ~/.local/bin";

    interactiveShellInit = lib.mkMerge [
      ''
        set fish_greeting

        # Bump to rerun tide configure.
        if test "$tide_configured" != 2
          tide configure --auto --style=Lean --prompt_colors='16 colors' --show_time=No --lean_prompt_height='One line' --prompt_spacing=Compact --icons='Few icons' --transient=No
          set -U tide_configured 2
        end
      ''
      (lib.mkAfter ''
        ${sourceAtBuild "direnv-hook" config.programs.direnv.package "hook fish"}
        ${sourceAtBuild "zoxide-init" config.programs.zoxide.package "init fish"}
      '')
    ];

    shellAliases = {
      q = "exit";
      j = "zi";
      k = "kak";

      mv = "mv -iv";
      cp = "cp -iv";
      rm = "rm -i";
      mkdir = "mkdir -pv";

      gst = "git status";
      gc = "git clone";
      lg = "lazygit";
    };

    functions = {
      mergepdf = ''"/System/Library/Automator/Combine PDF Pages.action/Contents/MacOS/join" $argv'';

      b = ''
        cd -
        and ls -a
      '';
    };

    plugins = [
      {
        name = "tide";
        inherit (pkgs.fishPlugins.tide) src;
      }
    ];
  };

  programs.zoxide = {
    enable = true;
    enableFishIntegration = false;
  };

  programs.atuin.enable = true;

  programs.fzf = {
    enable = true;
    historyWidget.command = "";
  };

  programs.eza = {
    enable = true;
    git = true;
    icons = "auto";
  };

  programs.bat = {
    enable = true;
    config.theme = "ansi";
  };

  programs.ripgrep = {
    enable = true;
    arguments = [
      "--hidden"
      "--glob=!.git/"
    ];
  };

  programs.lazygit.enable = true;

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    enableFishIntegration = false;
  };

  programs.gh = {
    enable = true;
    settings.git_protocol = "ssh";
  };
}
