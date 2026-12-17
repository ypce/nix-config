# The ~/Projects model: docs/projects.md.
{
  config,
  pkgs,
  lib,
  configDir,
  ...
}:

let
  inherit (lib) getExe;

  tuiboard = pkgs.callPackage ../pkgs/tuiboard { };

  # What a note is lives here only; pg, t and kak call p.
  p = pkgs.writeShellApplication {
    name = "p";
    runtimeInputs = with pkgs; [
      ripgrep
      fd
      fzf
      bat
      perl
      findutils
      coreutils
    ];
    # Single quotes hold perl and fzf placeholders on purpose.
    excludeShellChecks = [ "SC2016" ];
    text = ''
      root=$HOME/Projects
      cd "$root"
      editor=''${EDITOR:-kak}

      # Markdown files outside git repos, and REPO/REPO.md: the hub of a project
      # that is a repo. fd skips hidden paths (.archive) and symlinks (CLAUDE.md).
      # --no-ignore-vcs: an ignored repo is still a repo.
      notes() {
        {
          fd -H --no-ignore-vcs --prune -g .git | sed 's|\.git/*$||; s|^|R |'
          fd -t f -e md --no-ignore-vcs | sed 's|^|N |'
        } | perl -lne '
          my ($k, $p) = split / /, $_, 2;
          if ($k eq "R") { $r{$p} = 1 if length $p; next }
          my ($d, $in) = ($p, 0);
          while ($d =~ s{[^/]+/?$}{} and length $d) { $in = 1, last if $r{$d} }
          my ($hub) = $p =~ m{^((?:.*/)?([^/]+)/)\2\.md$};
          print $p if !$in or defined $hub && $d eq $hub;
        ' | sort
      }

      # Notes with a task line. --no-config: the user's rg flags stay out.
      boards() {
        notes | tr '\n' '\0' | xargs -0 -r rg --no-config -l '^- \[[ xX]\] ' | sort || true
      }

      # Paths on stdin to TITLE<TAB>PATH: the first # heading, else the file name.
      titled() {
        perl -nle '
          my $f = $_;
          open my $fh, "<", $f or next;
          local $/;
          my ($t) = <$fh> =~ /^# +(.+?)\s*$/m;
          ($t = $f) =~ s{.*/|\.md$}{}g unless defined $t;
          print "$t\t$f";
        '
      }

      # The note named after the nearest folder at or above DIR, else projects.md.
      hub_for() {
        local d=$1
        case $d in "$root"/*) ;; *) d=$root ;; esac
        local list
        list=$(notes)
        while [ "$d" != "$root" ]; do
          local f=''${d#"$root"/}/''${d##*/}.md
          grep -qxF -- "$f" <<<"$list" && { echo "$root/$f"; return; }
          d=''${d%/*}
        done
        echo "$root/projects.md"
      }

      pick() {
        local f
        f=$(notes | titled | perl -F'\t' -lane 'print "$F[0]\t\e[90m$F[1]\e[0m\t$F[1]"' |
          fzf --ansi --delimiter '\t' --with-nth 1,2 --nth 1 --accept-nth 3 \
            --preview 'bat --color=always --style=plain {3}') || return 0
        exec "$editor" "$root/$f"
      }

      search() {
        local hit
        list=$(mktemp)
        trap 'rm -f "$list"' EXIT
        notes | tr '\n' '\0' >"$list"
        local cmd="xargs -0 -r rg --no-config --column --line-number --no-heading --color=always --smart-case -- {q} <'$list' || true"
        hit=$(fzf --ansi --disabled --query "$*" --bind "start:reload:$cmd" --bind "change:reload:$cmd" \
          --delimiter : --preview 'bat --color=always --style=plain --highlight-line {2} {1}' \
          --preview-window '+{2}/2') || return 0
        IFS=: read -r f l c _ <<<"$hit"
        "$editor" "+$l:$c" "$root/$f"
      }

      case ''${1:-} in
        "") pick ;;
        # For pg, t and kak.
        grep) shift; search "$@" ;;
        notes) notes | titled ;;
        boards) boards | titled ;;
        hub-for) hub_for "''${2:-$PWD}" ;;
        *) echo "usage: p, pg [TEXT]" >&2; exit 2 ;;
      esac
    '';
  };

  pg = pkgs.writeShellScriptBin "pg" ''exec ${getExe p} grep "$@"'';

  # Settings only; t adds the boards. Changes tuiboard writes to it are lost.
  tbSettings = pkgs.writeText "tuiboard-settings.yaml" ''
    done_column: Done
    zones:
      planner: on
      agenda: on
      agents: off
  '';

  t = pkgs.writeShellApplication {
    name = "t";
    runtimeInputs = [
      p
      tuiboard
      pkgs.jq
    ];
    text = ''
      dir=''${XDG_CACHE_HOME:-$HOME/.cache}/tuiboard
      mkdir -p "$dir"
      {
        cat ${tbSettings}
        echo boards:
        p boards | jq -Rr --arg root "$HOME/Projects" \
          'split("\t") | "  - path: \("\($root)/\(.[1])" | tojson)\n    name: \(.[0] | tojson)"'
      } >"$dir/config.yaml"
      TUIBOARD_CONFIG=$dir/config.yaml exec tuiboard "$@"
    '';
  };

  # kak-add-task TEXT: after the last open task, else at the end.
  addTaskFilter = pkgs.writeShellScript "kak-add-task" ''
    T=$1 exec ${getExe pkgs.perl} -0777 -pe '
      my $e = "- [ ] $ENV{T}\n";
      $_ = "" if $_ eq "\n";
      $_ .= "\n" if length && !/\n\z/;
      s/(.*^- \[ \][^\n]*\n)/$1$e/ms or $_ .= $e;
    '
  '';
in
{
  home.packages = [
    p
    pg
    t
    tuiboard
  ];

  # Claude Code reads it anywhere in ~/Projects.
  home.file."Projects/CLAUDE.md".source =
    config.lib.file.mkOutOfStoreSymlink "${configDir}/docs/projects.md";

  programs.kakoune.extraConfig = ''
    define-command add-task -params 0.. -docstring 'add-task [text]: add a task to the note with the folder name, else projects.md' %{
        evaluate-commands %sh{
            if [ $# -eq 0 ]; then
                echo "prompt 'task: ' %{ add-task %val{text} }"
                exit
            fi
            case $kak_buffile in /*) dir=''${kak_buffile%/*} ;; *) dir=$PWD ;; esac
            q="'"
            hub=$(${getExe p} hub-for "$dir")
            text="$*"
            printf "add-task-to '%s' '%s'\n" "$(printf %s "$hub" | sed "s/$q/$q$q/g")" "$(printf %s "$text" | sed "s/$q/$q$q/g")"
        }
    }
    define-command -hidden add-task-to -params 2 %{
        evaluate-commands -save-regs bt %{
            set-register b %val{bufname}
            set-register t %arg{2}
            edit -- %arg{1}
            execute-keys -draft '%|${addTaskFilter} "$kak_reg_t"<ret>'
            write
            buffer %reg{b}
            echo "added to %arg{1}"
        }
    }

    map global user a ':add-task<ret>' -docstring 'Add a task to this project'

    define-command note-find -docstring 'Open a note by title' %{
        prompt -menu -shell-script-candidates %{
            ${getExe p} notes | awk -F'\t' '{ print $1 "  ·  " $2 }'
        } 'note: ' %{
            evaluate-commands %sh{
                q="'"
                f=$HOME/Projects/''${kak_text##*  ·  }
                printf "edit -existing -- '%s'\n" "$(printf %s "$f" | sed "s/$q/$q$q/g")"
            }
        }
    }
    define-command note-grep -params 0.. -docstring 'note-grep [text]: search the notes' %{
        evaluate-commands %sh{
            if [ $# -eq 0 ]; then
                echo "prompt 'notes: ' %{ note-grep %val{text} }"
                exit
            fi
            q="'"
            quote() { printf " '%s'" "$(printf %s "$1" | sed "s/$q/$q$q/g")"; }
            printf 'grep -e'
            quote "$*"
            ${getExe p} notes | cut -f2 | while IFS= read -r f; do quote "$HOME/Projects/$f"; done
        }
    }

    declare-user-mode notes
    map global user n ':enter-user-mode notes<ret>' -docstring 'Notes'
    map global notes p ':note-find<ret>' -docstring 'Pick a note by title'
    map global notes g ':note-grep<ret>' -docstring 'Search the notes'
  '';
}
