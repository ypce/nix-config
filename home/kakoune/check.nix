{ pkgs, hm }:

pkgs.runCommand "kakoune-check"
  {
    nativeBuildInputs = [
      hm.programs.kakoune.finalPackage
      hm.home.path
    ];
    KAKOUNE_CONFIG_DIR = "${hm.home-files}/.config/kak";
  }
  ''
    export HOME=$TMPDIR
    cd $TMPDIR
    printf 'a  \n' > plain.txt
    printf 'a  \n' > note.md
    : > Makefile
    timeout 60 kak -ui dummy -e '
      edit plain.txt; execute-keys -with-hooks i<tab><esc>; write
      edit note.md; set-option window filetype ""; set-option window filetype markdown; write
      edit Makefile; execute-keys -with-hooks i<tab>x<esc>; write
      buffer *debug*; write debug.txt
      kill!'
    fail() { echo "kakoune: $1"; cat debug.txt; exit 1; }
    grep -qi error debug.txt && fail "errors in *debug*"
    [ "$(cat plain.txt)" = "    a" ] || fail "plain.txt: Tab not expanded or trailing spaces kept"
    [ "$(cat note.md)" = "a  " ] || fail "trailing spaces removed in Markdown"
    [ "$(cat Makefile)" = "$(printf '\tx')" ] || fail "Tab expanded in a Makefile"

    # Projects model: docs/projects.md.
    mkdir -p Projects/camera/sub Projects/camera/repo/.git Projects/.archive
    printf '# Camera\n\n- [ ] one\n\nend\n' > Projects/camera/camera.md
    printf 'x\n' > Projects/camera/sub/code.txt
    printf 'x\n' > Projects/top.txt
    printf 'body\n' > Projects/loose.md
    printf -- '- [ ] in a repo\n' > Projects/camera/repo/README.md
    printf -- '- [ ] repo hub\n' > Projects/camera/repo/repo.md
    printf -- '- [ ] archived\n' > Projects/.archive/old.md
    timeout 60 kak -ui dummy -e '
      try %{
        edit Projects/camera/sub/code.txt; add-task it'"'"'s two
        edit Projects/top.txt; add-task none
        note-grep one
      } catch %{ echo -debug "error: %val{error}" }
      buffer *debug*; write projects-debug.txt
      kill!' || fail "projects: kak timed out"
    grep -qi error projects-debug.txt && { cat projects-debug.txt; fail "projects: errors in *debug*"; }
    [ "$(sed -n 4p Projects/camera/camera.md)" = "- [ ] it's two" ] || fail "add-task: not after the last open task"
    [ "$(cat Projects/projects.md)" = "- [ ] none" ] || fail "add-task: projects.md fallback"
    [ "$(p notes | cut -f1 | tr '\n' ' ')" = "Camera repo loose projects " ] || fail "p notes: $(p notes)"
    [ "$(p boards | cut -f1 | tr '\n' ' ')" = "Camera repo projects " ] || fail "p boards: $(p boards)"
    touch $out
  ''
