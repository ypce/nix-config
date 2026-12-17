{ pkgs, ... }:

let
  nix-gc = pkgs.writeShellScript "nix-gc" ''
    stamp=/var/lib/nix-gc/last-run
    week=$((7 * 24 * 60 * 60))
    now=$(date +%s)

    last=$(cat "$stamp" 2>/dev/null)
    case "$last" in
      "" | *[!0-9]*) last=0 ;;
    esac

    if [ $((now - last)) -lt $week ]; then
      exit 0
    fi

    echo "=== nix-gc $(date) ==="
    /nix/var/nix/profiles/default/bin/nix-collect-garbage --delete-older-than 30d || exit $?
    mkdir -p "$(dirname "$stamp")" || exit $?
    date +%s > "$stamp"
  '';
in
{
  environment.etc."newsyslog.d/nix-gc.conf".text = "/var/log/nix-gc.log 644 4 1024 * J\n";

  # Determinate owns Nix, so nix.gc is ignored. Root: system generations.
  # StartCalendarInterval skips runs missed while off; the stamp makes it weekly.
  launchd.daemons.nix-gc.serviceConfig = {
    ProgramArguments = [ "${nix-gc}" ];
    RunAtLoad = true;
    StartInterval = 86400;
    StandardOutPath = "/var/log/nix-gc.log";
    StandardErrorPath = "/var/log/nix-gc.log";
    LowPriorityIO = true;
    Nice = 10;
  };
}
