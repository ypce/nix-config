# Config: ~/.config/borg-backup/env sets BORG_REPO and BACKUP_PATHS=(...).
# First run: borg-backup init. Other args go to borg.

{
  config,
  lib,
  pkgs,
  ...
}:

let
  log = "${config.home.homeDirectory}/Library/Logs/borg-backup.log";

  borgBackup = pkgs.writeShellApplication {
    name = "borg-backup";
    runtimeInputs = [ pkgs.borgbackup ];
    text = ''
      conf=''${BORG_BACKUP_CONF:-$HOME/.config/borg-backup/env}
      if [ ! -r "$conf" ]; then
        echo "borg-backup: no $conf, see hosts/work/home.nix" >&2
        exit 1
      fi
      BACKUP_PATHS=()
      # shellcheck source=/dev/null
      . "$conf"
      export BORG_REPO
      # Otherwise borg prompts, and launchd can't answer.
      export BORG_UNKNOWN_UNENCRYPTED_REPO_ACCESS_IS_OK=yes

      case ''${1:-} in
        init)
          borg init --encryption none
          # Smaller segments: less to rewrite and upload on compact.
          borg config "$BORG_REPO" max_segment_size 104857600
          ;;
        "")
          notify() {
            /usr/bin/osascript -e "display notification \"$1\" with title \"borg-backup\"" || true
          }
          trap 'notify "Backup failed. See ~/Library/Logs/borg-backup.log"' ERR
          echo "=== $(date '+%F %T')"
          borg create --lock-wait 600 --stats --compression zstd,6 \
            '::{hostname}-{now}' "''${BACKUP_PATHS[@]}"
          borg prune --lock-wait 600 --glob-archives '{hostname}-*' \
            --keep-hourly 24 --keep-daily 14 --keep-weekly 8 --keep-monthly 12
          borg compact --lock-wait 600
          ;;
        *)
          exec borg "$@"
          ;;
      esac
    '';
  };
in
{
  home.packages = [
    borgBackup
    pkgs.coreutils-prefixed
  ];

  launchd.agents.borg-backup = {
    # Off until ~/.config/borg-backup/env exists.
    enable = false;
    config = {
      ProgramArguments = [ (lib.getExe borgBackup) ];
      StartInterval = 3600;
      ProcessType = "Background";
      LowPriorityIO = true;
      Nice = 10;
      StandardOutPath = log;
      StandardErrorPath = log;
    };
  };
}
