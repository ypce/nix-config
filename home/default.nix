{
  pkgs,
  configDir,
  ...
}:

{
  imports = [
    ./shell.nix
    ./kakoune.nix
    ./rex.nix
    ./apps.nix
    ./dictate.nix
    ./projects.nix
  ];

  home.stateVersion = "25.05";

  home.packages = with pkgs; [
    bash-language-server
    fd
    gopls
    jq
    nixd
    p7zip
    pyright
    python3Packages.python-lsp-server
    ruff
    uv
    yaml-language-server
  ];

  home.sessionVariables = {
    COLORTERM = "truecolor";
  };

  programs.nh = {
    enable = true;
    flake = configDir;
  };
}
