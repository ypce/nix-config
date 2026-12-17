# Speech to text with whisper.cpp, offline. Hold F18 to talk; each host maps
# a physical key to F18. dictate-key needs Microphone and Accessibility; it's
# rebuilt with nixpkgs, and macOS then asks again.

{
  config,
  lib,
  pkgs,
  ...
}:

let
  port = 8178;

  model = pkgs.fetchurl {
    # Work network blocks Hugging Face; the hash pins the mirror's copy.
    urls = [
      "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-base.en.bin"
      "https://www.modelscope.cn/models/cjc1887415157/whisper.cpp/resolve/master/ggml-base.en.bin"
    ];
    hash = "sha256-oDd5yG3zMjB19eeWyyzlAp8A7Ihp7uP9+4l6/jbG0AI=";
  };

  key = pkgs.runCommandCC "dictate-key" { } ''
    mkdir -p $out/bin
    $CC -O2 -Wall -o $out/bin/dictate-key ${./dictate-key.c} -framework Carbon
  '';

  dictate = pkgs.writeShellApplication {
    name = "dictate";
    runtimeInputs = [
      pkgs.sox
      pkgs.curl
    ];
    bashOptions = [ "nounset" ];
    text = ''
      dir="$(/usr/bin/getconf DARWIN_USER_TEMP_DIR)dictate"
      mkdir -p "$dir"
      wav="$dir/rec.wav"
      started="$dir/started"

      sound() { /usr/bin/afplay "/System/Library/Sounds/$1.aiff" </dev/null >/dev/null 2>&1 & }
      fail() {
        sound Basso
        /usr/bin/osascript -e "display notification \"$1\" with title \"Dictate\"" </dev/null >/dev/null 2>&1 &
        exit 1
      }
      elapsed() { echo $(( ''${EPOCHREALTIME/./} - $(cat "$started") )); }
      stop_rec() {
        pkill -TERM -f -- "$wav"
        for _ in $(seq 40); do pgrep -f -- "$wav" >/dev/null || break; sleep 0.05; done
        pkill -KILL -f -- "$wav"
      }

      start() {
        [ -f "$started" ] && return
        rm -f "$wav"
        echo "''${EPOCHREALTIME/./}" > "$started"
        rec -q -c 1 -b 16 "$wav" rate 16k trim 0 15:00 </dev/null >/dev/null 2>&1 &
        # No input device (AirPods on another device) makes sox exit at once.
        sleep 0.3
        kill -0 $! 2>/dev/null || { rm -f "$started"; fail "No microphone."; }
        sound Ping
      }

      stop() {
        [ -f "$started" ] || return 0
        # A tap rather than a hold: drop it quietly.
        if (( $(elapsed) < 500000 )); then
          stop_rec; rm -f "$started" "$wav"; return
        fi
        rm -f "$started"
        sound Bottle

        # Bluetooth lags: record 0.5 s more. sox writes the WAV header on SIGTERM.
        sleep 0.5
        stop_rec
        [ -s "$wav" ] || fail "The recording is empty."

        # Whisper drops a cut-off last word.
        sox "$wav" "$dir/padded.wav" pad 0 0.5 && mv -f "$dir/padded.wav" "$wav"

        raw=$(curl -sf --max-time 120 "http://127.0.0.1:${toString port}/inference" \
          -F file=@"$wav" -F response_format=text -F temperature=0) ||
          fail "No answer from whisper-server."
        rm -f "$wav"

        # Drop non-speech labels: [BLANK_AUDIO], (engine revving).
        text=$(printf '%s' "$raw" | sed -e 's/\[[^]]*\]//g' -e 's/([^)]*)//g' -e 's/[*][^*]*[*]//g' |
          tr '\n' ' ' | tr -s ' ' | sed -e 's/^ //' -e 's/ $//')
        [ -n "$text" ] || fail "No speech found."

        old=$(/usr/bin/pbpaste)
        printf '%s' "$text" | /usr/bin/pbcopy
        ${key}/bin/dictate-key paste
        sleep 0.3
        printf '%s' "$old" | /usr/bin/pbcopy
      }

      case ''${1:-} in
        start) start ;;
        stop) stop ;;
        *) echo "usage: dictate start|stop" >&2; exit 2 ;;
      esac
    '';
  };

  logs = "${config.home.homeDirectory}/Library/Logs";
in
{
  home.packages = [ dictate ];

  launchd.agents =
    lib.mapAttrs
      (name: args: {
        enable = true;
        config = {
          ProgramArguments = args;
          RunAtLoad = true;
          KeepAlive = true;
          ProcessType = "Interactive";
          StandardOutPath = "${logs}/${name}.log";
          StandardErrorPath = "${logs}/${name}.log";
        };
      })
      {
        whisper-server = [
          (lib.getExe' pkgs.whisper-cpp "whisper-server")
          "--model"
          "${model}"
          "--host"
          "127.0.0.1"
          "--port"
          (toString port)
        ];
        dictate-key = [
          "${key}/bin/dictate-key"
          (lib.getExe dictate)
        ];
      };
}
