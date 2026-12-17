{ pkgs, ... }:

{
  programs.yazi = {
    enable = true;
    shellWrapperName = "y";
    settings.mgr = {
      show_hidden = true;
      sort_dir_first = true;
      sort_by = "natural";
      sort_sensitive = false;
      ratio = [
        1
        3
        4
      ];
      scrolloff = 5;
    };

    # Smaller previews: the kitty protocol pushes every image through the terminal.
    settings.preview = {
      max_width = 600;
      max_height = 600;
      image_quality = 75;
    };

    # Type by extension; file(1) only as a fallback.
    plugins.mime-ext = pkgs.yaziPlugins.mime-ext;
    plugins.toggle-pane = pkgs.yaziPlugins.toggle-pane;
    # sync_yanked: yank in one instance, paste in another (opt-in).
    initLua = ''
      require("mime-ext.local"):setup { fallback_file1 = true }
      require("session"):setup { sync_yanked = true }
    '';

    flavors.dracula = "${
      pkgs.fetchFromGitHub {
        owner = "yazi-rs";
        repo = "flavors";
        rev = "38c08d8eb9ea0d28c8c911a249a08f27ba2151ac";
        hash = "sha256-lITDt1QvL54u6gbJiGixPyP6lk72f3rkiNPDrUg6G8I=";
      }
    }/dracula.yazi";
    theme =
      let
        none = {
          open = "";
          close = "";
        };
      in
      {
        flavor.dark = "dracula";
        mgr.border_symbol = " ";
        # Not spaces: yazi draws padding in the row color as foreground.
        indicator.padding = {
          open = "█";
          close = "█";
        };
        status = {
          sep_left = none;
          sep_right = none;
        };
        tabs = {
          sep_inner = none;
          sep_outer = none;
        };
      };

    # Colemak: hnei for hjkl, search on k/K.
    keymap =
      let
        key = on: run: desc: { inherit on run desc; };
        updown = [
          (key "n" "arrow next" "Next")
          (key "e" "arrow prev" "Previous")
        ];
      in
      {
        mgr.prepend_keymap = updown ++ [
          (key "h" "leave" "Back to the parent directory")
          (key "i" "enter" "Enter the child directory")
          (key "H" "back" "Back to previous directory")
          (key "I" "forward" "Forward to next directory")
          (key "N" "seek 5" "Seek down 5 units in the preview")
          (key "E" "seek -5" "Seek up 5 units in the preview")
          (key "k" "find_arrow" "Next found")
          (key "K" "find_arrow --previous" "Previous found")
          (key "T" "plugin toggle-pane min-parent" "Hide/show the parent pane")
        ];
        tasks.prepend_keymap = updown;
        pick.prepend_keymap = updown;
        help.prepend_keymap = updown;
        spot.prepend_keymap = updown ++ [
          (key "h" "swipe prev" "Swipe to previous file")
          (key "i" "swipe next" "Swipe to next file")
        ];
      };
  };

  programs.btop = {
    enable = true;
    settings = {
      color_theme = "dracula";
      theme_background = false;
    };
  };
}
