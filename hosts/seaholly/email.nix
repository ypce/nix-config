# Proton Bridge must run. No background sync: `mbsync -a` or Ctrl-r in aerc.

{
  config,
  lib,
  pkgs,
  ...
}:

let
  bridgeCert = "${config.home.homeDirectory}/.config/protonmail/bridge/cert.pem";

  aercDir = if config.xdg.enable then "${config.xdg.configHome}/aerc" else "Library/Preferences/aerc";

  # Remote images load, so senders see the message was opened.
  aercBrowser = pkgs.writers.writePython3Bin "aerc-browser" { } ''
    import email
    import email.policy
    import html
    import subprocess
    import sys
    import tempfile

    msg = email.message_from_binary_file(
        sys.stdin.buffer, policy=email.policy.default
    )
    part = msg.get_body(preferencelist=("html", "plain"))
    if part is None:
        sys.exit("aerc-browser: the message has no text or HTML part")
    body = part.get_content()
    if part.get_content_subtype() != "html":
        body = "<pre>" + html.escape(body) + "</pre>"
    with tempfile.NamedTemporaryFile(
        "w", suffix=".html", prefix="aerc-", delete=False, encoding="utf-8"
    ) as f:
        f.write(body)
    subprocess.run(["/usr/bin/open", f.name], check=True)
  '';

  # Colemak: aerc's default binds with n/e for j/k, N/E for J/K, search on k/K.
  aercBinds = pkgs.runCommand "aerc-binds.conf" { } ''
    echo '<C-r> = :check-mail<Enter>' > $out
    awk '
      /^\[/ { section = $0 }
      section == "[messages]" && /^[jkJKnN] = / {
        $1 = substr("neNEkK", index("jkJKnN", $1), 1)
      }
      section == "[view]" && /^[JK] = / {
        $1 = substr("NE", index("JK", $1), 1)
      }
      section == "[view]" && /^o = / {
        $0 = "o = :pipe -bm ${lib.getExe aercBrowser}<Enter>"
      }
      { print }
    ' ${pkgs.aerc}/share/aerc/binds.conf >> $out
  '';
in
{
  accounts.email = {
    maildirBasePath = "Mail";
    accounts.proton = {
      primary = true;
      realName = "Vytautas";
      address = "wtz@protonmail.ch";
      userName = "wtz@protonmail.ch";

      # Bridge password, not the Proton login:
      #   security add-generic-password -s proton-bridge -a vp@paulaus.com -w '<pw>' -U
      passwordCommand = "security find-generic-password -s proton-bridge -a vp@paulaus.com -w";

      imap = {
        host = "127.0.0.1";
        port = 1143;
        tls = {
          useStartTls = true;
          certificatesFile = bridgeCert;
        };
      };

      smtp = {
        host = "127.0.0.1";
        port = 1025;
        tls = {
          useStartTls = true;
          certificatesFile = bridgeCert;
        };
      };

      mbsync = {
        enable = true;
        create = "both";
        expunge = "both";
      };
      msmtp.enable = true;
      aerc = {
        enable = true;
        extraAccounts = {
          check-mail-cmd = "${lib.getExe config.programs.mbsync.package} proton";
          check-mail-timeout = "2m";
          # msmtpq tests the network with a ping that fails on macOS.
          outgoing = "${lib.getExe config.programs.msmtp.package} --read-envelope-from --read-recipients";
          folders-sort = "Inbox,Starred,Drafts,Sent,Archive,Spam,Trash";
        };
      };
    };
  };

  programs.mbsync.enable = true;
  programs.msmtp.enable = true;

  programs.aerc = {
    enable = true;
    extraConfig = {
      general.unsafe-accounts-conf = true;
      ui = {
        sort = "-r date";
        threading-enabled = true;
        fuzzy-complete = true;
        mouse-enabled = true;
      };
      viewer.alternatives = "text/plain,text/html";
      compose = {
        editor = "kak";
        address-book-cmd = "";
      };
      filters = {
        "text/plain" = "colorize";
        "text/calendar" = "calendar";
        "message/delivery-status" = "colorize";
        "message/rfc822" = "colorize";
        "text/html" = "html | colorize";
        "image/*" = "${lib.getExe pkgs.chafa} -f symbols -s \"$AERC_COLUMNS\"x -";
        "application/pdf" = "${lib.getExe' pkgs.poppler-utils "pdftotext"} -layout - -";
        ".headers" = "colorize";
      };
      openers."*/*" = "open {}";
    };
  };

  home.file."${aercDir}/binds.conf".source = aercBinds;
}
