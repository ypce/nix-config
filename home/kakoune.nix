{
  config,
  pkgs,
  lib,
  ...
}:

let
  inherit (lib) getExe;
  # Overrides pandoc's default page style for md-preview.
  mdPreviewCss = pkgs.writeText "md-preview.html" ''
    <style>
    :root { color-scheme: light dark; --fg: #37352f; --bg: #fff; --muted: #787774; --line: #e9e9e7; --code: #f7f6f3; }
    @media (prefers-color-scheme: dark) { :root { --fg: #e3e3e1; --bg: #191919; --muted: #9b9b9b; --line: #2f2f2f; --code: #252525; } }
    html { background: var(--bg); color: var(--fg); }
    body { max-width: 960px; margin: 0 auto; padding: 72px 48px; font: 16px/1.65 ui-sans-serif, -apple-system, "Segoe UI", sans-serif; color: var(--fg); background: var(--bg); }
    h1 { font-size: 2.4em; font-weight: 700; margin: 0 0 .5em; line-height: 1.2; }
    h2 { font-size: 1.5em; font-weight: 600; margin: 1.8em 0 .3em; }
    h3 { font-size: 1.2em; font-weight: 600; margin: 1.5em 0 .3em; }
    a { color: inherit; text-decoration: underline; text-decoration-color: var(--muted); }
    code { font: .85em SFMono-Regular, ui-monospace, Menlo, monospace; background: var(--code); color: #eb5757; padding: .2em .4em; border-radius: 4px; }
    pre { background: var(--code); padding: 24px; border-radius: 4px; overflow: auto; line-height: 1.45; }
    pre code { color: inherit; background: none; padding: 0; }
    blockquote { margin: 0; padding: 0 .9em; border-left: 3px solid currentColor; font-size: 1.1em; }
    table { border-collapse: collapse; margin: 1em 0; display: block; overflow: auto; }
    th, td { border: 1px solid var(--line); padding: 7px 10px; }
    th { color: var(--muted); font-weight: 500; text-align: left; }
    hr { border: 0; border-top: 1px solid var(--line); margin: 2em 0; }
    img { max-width: 100%; }
    ul.task-list { list-style: none; padding-left: 1.2em; }
    </style>
  '';
  zoxide = getExe config.programs.zoxide.package;
  perl = getExe pkgs.perl;
  rgArgs = lib.concatStringsSep " " config.programs.ripgrep.arguments;
  findFiles = "${getExe pkgs.fd} --type f --hidden --exclude .git";
  mdLink = ''\[[^\]\n]*\]\((?:[^()\n]|\([^()\n]*\))*\)'';

  # Upstream's lsp-load-default-config sed, applied at build time.
  kakLspRc = pkgs.runCommand "kak-lsp.kak" { } ''
    ${getExe pkgs.kakoune-lsp} > rc.kak
    grep -q '^lsp-load-default-config %{$' rc.kak
    sed -e '/^hook -group lsp-filetype/s/BufSetOption filetype=/User LSPDefaultConfig=/' \
      -e 's/^lsp-load-default-config %{$/evaluate-commands %{/' rc.kak > $out
  '';

  # kak-follow-link LINE COLUMN: prints a command for Kakoune.
  followLink = pkgs.writeShellScript "kak-follow-link" ''
    url=$(${perl} -e '
      my ($line, $col) = @ARGV;
      $col--;
      while ($line =~ /\[[^\]\n]*\]\(<?((?:https?|mailto):(?:[^()\s<>]|\([^()\s]*\))+)>?(?:\s[^)\n]*)?\)|<((?:https?|mailto):[^>\s]+)>|((?:https?|mailto):[^\s<>()\[\]"]+)/g) {
        next unless $-[0] <= $col && $col < $+[0];
        my $url = $1 // $2 // $3;
        $url =~ s/[.,;:!?]+$// if defined $3;
        print $url;
        exit;
      }' -- "$1" "$2")
    if [ -z "$url" ]; then
      echo lsp-definition
      exit
    fi
    /usr/bin/open "$url" </dev/null >/dev/null 2>&1 &
    q="'"
    printf "echo -- '%s'\n" "Opened ''${url//$q/$q$q}"
  '';

  # kak-toggle-task check|uncheck: filters task lines. Checking stamps
  # ✅ DATE, as tuiboard does; unchecking drops it.
  toggleTask = pkgs.writeShellScript "kak-toggle-task" ''
    case $1 in
      check) D=$(date +%F) exec ${perl} -lpe 's/^(\s*[-*+]\s+)\[ \](.*?)[ \t]*$/''${1}[x]$2 ✅ $ENV{D}/' ;;
      uncheck) exec ${perl} -lpe 's/^(\s*[-*+]\s+)\[[xX]\]/''${1}[ ]/ and s/[ \t]*✅[ \t]*\d{4}-\d{2}-\d{2}//' ;;
    esac
  '';

in
{
  assertions = [
    {
      assertion = config.programs.kakoune.plugins == [ ];
      message = "kakoune.nix: plugins do not load. Add them to the autoload list in postInstall.";
    }
  ];

  programs.kakoune = {
    enable = true;
    defaultEditor = true;

    # The patches fail the build if upstream changes the lines.
    # 1. One-column prompt menus, 15 lines high (upstream: 10); Kakoune has
    #    no options for either.
    # 2. kakrc sources the autoload scripts found at build time instead of
    #    shelling out on every start. Disables autoload/ and plugins.
    package = pkgs.kakoune-unwrapped.overrideAttrs (old: {
      postPatch = (old.postPatch or "") + ''
        substituteInPlace src/terminal_ui.cc --replace-fail \
          '(is_inline ? 1 : max((int)(max_width / (longest+1)), 1))' '1' \
          --replace-fail 'case MenuStyle::Prompt: return 10_line;' 'case MenuStyle::Prompt: return 15_line;'
      '';
      postInstall = (old.postInstall or "") + ''
        kakrc=$out/share/kak/kakrc
        grep -q '^evaluate-commands %sh{$' $kakrc
        sed -i '/^evaluate-commands %sh{$/,$d' $kakrc
        {
          echo "source $out/share/kak/colors/default.kak"
          find -L $out/share/kak/autoload -type f -name '*.kak' | sort |
            sed 's/.*/try %{ source "&" } catch %{ echo -debug Autoload: could not load "&" }/'
          echo 'source "%val{config}/kakrc"'
        } >> $kakrc
      '';
    });

    config = {
      showMatching = true;
      scrollOff = {
        lines = 5;
        columns = 5;
      };
      tabStop = 4;
      indentWidth = 4;
      ui = {
        assistant = "none";
        enableMouse = true;
        setTitle = true;
      };
    };

    extraConfig = ''
      # Colemak: n e i for j k l; the displaced keys move to k j l.
      map global normal n j
      map global normal N J
      map global normal e k
      map global normal E K
      map global normal i l
      map global normal I L
      map global normal k n
      map global normal K N
      map global normal j e
      map global normal J E
      map global normal l i
      map global normal L I

      # autorestore only for files: no shell per *scratch* and *debug*.
      remove-hooks global autorestore
      hook -group autorestore global BufOpenFile .* autorestore-restore-buffer

      source ${./kakoune/colors/dracula-pro.kak}

      source ${kakLspRc}
      set-option global lsp_cmd ${getExe pkgs.kakoune-lsp}
      # So markdown-oxide sees new and renamed notes.
      set-option global lsp_file_watch_support true
      hook -once global NormalIdle .* lsp-enable

      # lsp-exit with a 3 s cap. markdown-oxide (0.25.10-12) ignores shutdown
      # when an empty Markdown file is open, and quitting hangs.
      define-command -override -hidden lsp-exit -params 0..1 %{
          lsp-send kakoune/exit
          evaluate-commands %sh{
              dir=''${kak_opt_lsp_pid_file%.ref/*}
              i=0
              while [ -e "$dir" ] && [ $i -lt 100 ]; do sleep .03; i=$((i + 1)); done
              [ -e "$dir" ] || exit
              pid=$(cat "$kak_opt_lsp_pid_file" 2>/dev/null) || exit
              pkill -P "$pid"
              i=0
              while [ -e "$dir" ] && [ $i -lt 30 ]; do sleep .03; i=$((i + 1)); done
              [ -e "$dir" ] && kill "$pid" && rm -rf "$dir"
              echo "echo -debug 'LSP: kak-lsp did not stop in 3 seconds, so it was stopped'"
          }
      }

      # No ~ past the end. Empty means a space.
      set-option -add global ui_options terminal_padding_char=

      # No {{mode_info}}: always "1 sel". lsp_modeline is expanded here:
      # nested options don't expand.
      declare-option -hidden str modeline_mode
      hook global ModeChange .*:insert %{ set-option window modeline_mode ' insert' }
      hook global ModeChange .*:normal %{ set-option window modeline_mode ''' }
      set-option global modelinefmt '%val{bufname}{{context_info}} '
      set-option -add global modelinefmt %opt{lsp_modeline}
      set-option -add global modelinefmt ' {StatusLineValue}%val{cursor_line}:%val{cursor_char_column}{StatusLineMode}%opt{modeline_mode}{StatusLine}'

      define-command find-directory -docstring 'Go to a zoxide directory, then find a file' %{
          prompt -menu -shell-script-candidates %{
              ${zoxide} query -l | sed "s|^$HOME/|~/|"
          } 'directory: ' %{ go-to-directory %val{text} }
      }
      # Kept as a Kakoune script: loading and saving need no shell.
      declare-option -hidden str-list recent_files
      try %{ source ${config.xdg.cacheHome}/kak-recent.kak }
      hook global BufOpenFile ^(?:[^/]|/(?!\.git/))*$ %{
          set-option -remove global recent_files %val{hook_param}
          set-option -add global recent_files %val{hook_param}
      }
      hook global KakEnd .* %{ try %{
          echo -to-file ${config.xdg.cacheHome}/kak-recent.kak -quoting kakoune -- set-option global recent_files %opt{recent_files}
      } }
      # The recent files, newest first, then the files below the directory.
      define-command find-file -docstring 'Open a file with a fuzzy search: recent files, then the files here' %{
          prompt -menu -shell-script-candidates %{
              eval "set -- $kak_quoted_opt_recent_files"
              {
                  for f; do
                      [ -f "$f" ] && [ "$f" != "$kak_buffile" ] || continue
                      case $f in
                          "$PWD"/*) f=''${f#"$PWD"/} ;;
                          "$HOME"/*) f="~/''${f#"$HOME"/}" ;;
                      esac
                      printf '%s\n' "$f"
                  done | awk '{ a[NR] = $0 } END { for (i = NR; i; i--) print a[i] }'
                  ${findFiles}
              } | awk '!seen[$0]++'
          } 'file: ' %{ edit -existing -- %val{text} }
      }

      set-option global grepcmd 'rg --column --smart-case ${rgArgs}'
      map global prompt <c-n> <tab>
      map global prompt <c-p> <s-tab>
      # The arrows move in the menu too; the history moves to Shift.
      map global prompt <down> <tab>
      map global prompt <up> <s-tab>
      map global prompt <s-down> <down>
      map global prompt <s-up> <up>

      define-command -hidden go-to-directory -params 1 %{
          change-directory %arg{1}
          nop %sh{ ${zoxide} add "$PWD" }
          find-file
      }
      define-command wrap-toggle -docstring 'Turn soft wrap on or off in this window' %{
          try %{ remove-highlighter window/wrap } catch %{ add-highlighter window/wrap wrap -word -indent }
      }

      # Any open task on the lines: check them all; else uncheck.
      define-command toggle-task -docstring 'Check (with the date) or uncheck the tasks on the selected lines' %{
          evaluate-commands -draft %{
              execute-keys x
              try %{
                  execute-keys -draft 's^\h*[-*+]\h+\[ \]<ret>'
                  execute-keys '|${toggleTask} check<ret>'
              } catch %{
                  execute-keys '|${toggleTask} uncheck<ret>'
              }
          }
      }

      # Both pipe the buffer, so unsaved edits show; relative image paths won't.
      define-command md-preview -docstring 'Render the buffer as HTML in the browser' %{
          execute-keys -draft '%<a-|>${getExe pkgs.pandoc} -s -f gfm --metadata pagetitle="$kak_bufname" -H ${mdPreviewCss} -o "$TMPDIR/kak-md-preview.html" && open "$TMPDIR/kak-md-preview.html"<ret>'
      }
      # The pane zooms itself; q quits glow and closes it.
      define-command md-glow -docstring 'Render the buffer with glow in a zoomed Rex pane' %{
          evaluate-commands %sh{ [ -n "$REX_BLOCK" ] || echo "fail 'md-glow needs Rex: use the HTML preview'" }
          execute-keys -draft '%<a-|>cat > "$TMPDIR/kak-md-preview.md" && rex split -b "$REX_BLOCK" -- sh -c "rex zoom --on; ${getExe pkgs.glow} -p \"\$TMPDIR/kak-md-preview.md\"" >/dev/null<ret>'
      }

      map global user f ':find-file<ret>' -docstring 'Find a file: recent, then here'
      map global user z ':find-directory<ret>' -docstring 'Go to a directory (zoxide)'
      map global user d '!printf %s "$(date +%F)"<ret>' -docstring 'Insert the date (YYYY-MM-DD)'
      map global user / ':grep ' -docstring 'Search the files (ripgrep)'
      map global user o ':lsp-goto-document-symbol<ret>' -docstring 'Go to a heading or symbol'
      map global user l ':enter-user-mode lsp<ret>' -docstring 'LSP mode'
      map global user w ':wrap-toggle<ret>' -docstring 'Turn soft wrap on or off'
      declare-user-mode preview
      map global user m ':enter-user-mode preview<ret>' -docstring 'Preview Markdown'
      map global preview h ':md-preview<ret>' -docstring 'HTML in the browser'
      map global preview g ':md-glow<ret>' -docstring 'glow, full screen'
      map global user t ':toggle-task<ret>' -docstring 'Check or uncheck a task'
      map global user y '<a-|>pbcopy<ret>' -docstring 'Copy to the clipboard'
      map global user p '<a-!>pbpaste<ret>' -docstring 'Paste after from the clipboard'
      map global user P '!pbpaste<ret>' -docstring 'Paste before from the clipboard'
      map global goto d '<esc>:lsp-definition<ret>' -docstring 'LSP definition'
      map global goto r '<esc>:lsp-references<ret>' -docstring 'LSP references'
      map global goto y '<esc>:lsp-type-definition<ret>' -docstring 'LSP type definition'

      # Root: nearest dir with one of these, else the file's dir.
      remove-hooks global lsp-filetype-markdown
      hook global BufSetOption filetype=markdown %{
          set-option buffer lsp_servers %{
              [markdown-oxide]
              command = "${getExe pkgs.markdown-oxide}"
              root_globs = [".moxide.toml", ".obsidian", "logseq", ".git"]
          }
      }

      define-command -hidden md-window-off %{
          try %{ remove-highlighter window/wrap }
          try %{ remove-highlighter window/md-extra }
          try %{ remove-highlighter window/md-conceal }
          try %{ lsp-inlay-code-lenses-disable window }
          try %{ lsp-inlay-hints-disable window }
          remove-hooks window md-.*
      }
      hook global WinSetOption filetype=markdown %{
          md-window-off
          hook -once -always -group md-off window WinSetOption filetype=(?!markdown).* md-window-off
          add-highlighter window/wrap wrap -word -indent -width 100
          lsp-inlay-code-lenses-enable window
          lsp-inlay-hints-enable window

          add-highlighter window/md-extra group
          add-highlighter window/md-extra/ regex ^(#{1,6})(?=\h) 1:MarkdownMarker
          add-highlighter window/md-extra/ regex (\*\*)(?=\S)\N*?(?<=\S)(\*\*) 1:MarkdownMarker 2:MarkdownMarker
          add-highlighter window/md-extra/ regex (__)(?=\S)\N*?(?<=\S)(__) 1:MarkdownMarker 2:MarkdownMarker
          add-highlighter window/md-extra/ regex (?<![*\w])(\*)(?=[^\s*])[^*\n]*?(?<=[^\s*])(\*)(?![*\w]) 1:MarkdownMarker 2:MarkdownMarker
          add-highlighter window/md-extra/ regex (?<![_\w])(_)(?=[^\s_])[^_\n]*?(?<=[^\s_])(_)(?![_\w]) 1:MarkdownMarker 2:MarkdownMarker
          add-highlighter window/md-extra/ regex (?<!`)(`)[^`\n]+(`)(?!`) 1:MarkdownMarker 2:MarkdownMarker
          add-highlighter window/md-extra/ regex (\[)([^\]\n]*)(\]\([^)\n]*\)) 1:MarkdownMarker 2:link 3:MarkdownMarker
          add-highlighter window/md-extra/ regex (\[\[)([^\]\n]+)(\]\]) 1:MarkdownMarker 2:link 3:MarkdownMarker
          add-highlighter window/md-extra/ regex (?<![\w#&/])#[A-Za-z][\w/-]* 0:MarkdownTag
          add-highlighter window/md-extra/ regex '^\h*[-*+]\h+(\[ \])' 1:MarkdownTaskOpen
          add-highlighter window/md-extra/ regex '^\h*[-*+]\h+(\[[xX]\])(\N*)' 1:MarkdownTaskDone 2:MarkdownDone

          # Normal mode shows [text](address) as "text ↗".
          add-highlighter window/md-conceal replace-ranges md_conceal
          hook -group md-conceal window NormalIdle .* md-conceal
          hook -group md-conceal window ModeChange push:normal:insert %{
              set-option window md_conceal %val{timestamp}
          }

          map window normal <ret> ':follow-link<ret>' -docstring 'Open the link under the cursor'
      }

      declare-option -hidden range-specs md_conceal
      define-command -hidden md-conceal %{
          set-option window md_conceal %val{timestamp}
          try %{ evaluate-commands -draft %{
              execute-keys '%s${mdLink}<ret><a-;>;'
              evaluate-commands -itersel %{ set-option -add window md_conceal "%val{selection_desc}|" }
          } }
          try %{ evaluate-commands -draft %{
              execute-keys '%s${mdLink}<ret>s\]\(\N*<ret>'
              evaluate-commands -itersel %{ set-option -add window md_conceal "%val{selection_desc}| ↗" }
          } }
      }

      define-command follow-link -docstring 'Open the link under the cursor: a web link in the browser, a note in Kakoune' %{
          evaluate-commands -save-regs l %{
              execute-keys -draft 'x"ly'
              evaluate-commands %sh{ ${followLink} "$kak_reg_l" "$kak_cursor_column" }
          }
      }

      # Tab inserts spaces, except in Makefiles. Per window, not per keypress:
      # no shell. New windows set the filetype too, even empty ones.
      hook global WinSetOption filetype=(?!makefile).* %{
          remove-hooks window expand-tab
          hook -group expand-tab window InsertChar \t %{ execute-keys -draft h@ }
      }
      hook global WinSetOption filetype=makefile %{ remove-hooks window expand-tab }

      # Not Markdown (line breaks) or diffs (git add -p).
      hook global BufWritePre .*(?<!\.md)(?<!\.markdown)(?<!\.diff)(?<!\.patch) %{
          try %{ execute-keys -draft '%s\h+$<ret>d' }
      }

      # On save only where one style is universal: nixfmt, gofmt (gopls).
      # Python on request: `format`.
      hook global BufSetOption filetype=nix %{ set-option buffer formatcmd ${getExe pkgs.nixfmt} }
      hook global BufSetOption filetype=python %{ set-option buffer formatcmd '${getExe pkgs.ruff} format -' }
      hook global BufWritePre .*\.nix %{ try %{ format-buffer } }
      hook global BufWritePre .*\.go %{ try %{ lsp-formatting-sync } }

      # Git diff in the margin, git repos only.
      hook global BufOpenFile .* %{
          hook -once buffer NormalIdle .* %{ evaluate-commands %sh{
              git -C "''${kak_buffile%/*}" rev-parse 2>/dev/null || exit
              echo 'git show-diff'
              echo 'hook buffer BufWritePost .* %{ git update-diff }'
          } }
      }
    '';
  };
}
