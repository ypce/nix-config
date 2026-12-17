# Git and ssh identity, plus the keys and fonts kept in private/.

{
  config,
  pkgs,
  lib,
  configDir,
  ...
}:

let
  sshKey = "${config.home.homeDirectory}/.ssh/vp-key";
  email = "service+github@paulaus.com";
in
{
  programs.git = {
    enable = true;
    ignores = [
      "justfile"
      ".DS_Store"
    ];
    signing = {
      format = "ssh";
      key = sshKey;
      signByDefault = true;
      allowedSigners = "${email} ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOeMEKO7ON5EW96d02wq8gYPavv2IFB3zlYAHotRC4Od vp";
    };
    settings.user = {
      name = "ypce";
      inherit email;
    };
  };
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    includes = [ "${config.home.homeDirectory}/.ssh/config.private" ];
    settings = {
      "github github.com" = {
        HostName = "github.com";
        User = "git";
      };
      "yarrow yarrow.paulaus.com" = {
        HostName = "yarrow.paulaus.com";
        HostKeyAlias = "yarrow.local";
      };
      "*" = {
        AddKeysToAgent = "yes";
        SetEnv.TERM = "xterm-256color";
        IdentityFile = sshKey;
        ControlMaster = "auto";
        ControlPath = "~/.ssh/control-%C";
        ControlPersist = "1h";
      };
    };
  };

  home.activation.linkPrivateFiles = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    PRIVATE_DIR="${configDir}/private"

    if [ -d "$PRIVATE_DIR/fonts" ]; then
      run mkdir -p "$HOME/Library/Fonts"
      for font in "$PRIVATE_DIR/fonts"/*; do
        [ -e "$font" ] || continue
        target="$HOME/Library/Fonts/$(basename "$font")"
        if [ ! -e "$target" ]; then
          run ln -s "$font" "$target"
          echo "Linked font $(basename "$font")"
        fi
      done
    fi

    # ssh rejects keys that are symlinks or readable by others: copy, 600.
    if [ -d "$PRIVATE_DIR/.ssh" ]; then
      run mkdir -p -m 700 "$HOME/.ssh"

      for file in "$PRIVATE_DIR/.ssh"/*; do
        [ -f "$file" ] || continue
        filename=$(basename "$file")
        target="$HOME/.ssh/$filename"

        if [[ "$filename" != *.pub && "$filename" != "config"* && "$filename" != "known_hosts"* ]]; then
          if ! ${lib.getExe' pkgs.diffutils "cmp"} -s "$file" "$target"; then
            run install -m 600 "$file" "$target"
            echo "Copied $filename (private key)"
          fi
          run chmod 600 "$target"
        else
          if [ "$(readlink "$target")" != "$file" ]; then
            run ln -sf "$file" "$target"
            echo "Linked $filename"
          fi
        fi
      done
    fi
  '';
}
