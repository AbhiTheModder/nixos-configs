{
  lib,
  pkgs,
  pkgsUnstable,
  ...
}:

{
  programs.ghidra.enable = true;

  programs.flyline.enable = true;

  programs.forwiroh.enable = true;

  programs.xonsh = {
    enable = true;
    extraPackages = ps: with ps; [ pip ];
  };

  programs.bash = {
    shellAliases = {
      cd = "z";
      rebuild = "nh os switch";
      reclean = "sudo rm /nix/var/nix/profiles/system-* && nh os boot";
      reboot = "sudo reboot";
      reopt = "nix-store --optimize -vv";
      cat = "bat";
      vi = "hx";
      ls = "eza --icons auto";
      ".." = "cd ..";
      ":q" = "exit";
      wget = "wget -q --show-progress";
      jjar = "java -jar";
      scrcpy = "scrcpy --render-driver=opengl";
    };
    interactiveShellInit = lib.mkOrder 2000 ''
      nsu() {
        if [ $# -eq 0 ]; then
          echo "Usage: nsu <package-name>"
          return 1
        fi
        NIXPKGS_ALLOW_UNFREE=1 nix shell --impure "github:NixOS/nixpkgs/nixos-unstable#$1"
      }

      # Flyline replaces readline, so route Atuin's search widgets through
      # Flyline's documented Bash-command action.
      flyline key bind Ctrl+r 'always=runBashCommand(__atuin_widget_run)+submitOrNewline'
      flyline key bind Up 'editingBufferMode+cursorOnFirstLine=runBashCommand("__atuin_history --shell-up-key-binding --keymap-mode=emacs")'

      # Flyline agent mode: type ": <plain english>" and press Enter (or Alt+Enter
      # on any buffer) to have agy (antigravity) convert it into a Bash command.
      flyline set-agent-mode \
        --system-prompt "Be concise. Answer with a JSON array of at most 3 items with objects containing: command and description. Command will be a Bash command. " \
        --trigger-prefix ': ' \
        --command 'agy --effort low --prompt'

      # Shift+Tab forces the flycomp completion-synthesis prompt; keep Tab free.
      # Render settings are session-only for flyline, so re-apply each shell.
      flyline --set-frame-rate 60
      flyline set-cursor --backend terminal
      flyline suggestions flycomp --timeout-ms 10000
    '';
    promptInit = ''
      : "$PROMPT_COMMAND:="

      PROMPT_COMMAND='PS1_CMD1=$(git branch --show-current 2>/dev/null); '"$PROMPT_COMMAND"

      PS1='\[\e[38;5;39m\] \[\e[0m\]\[\e[38;5;46m\]┬─[\[\e[38;5;226m\]\u\[\e[0m\]@\[\e[38;5;33m\]\h\[\e[0m\]:\w\[\e[38;5;46m\]]─[\[\e[38;5;46m\]$PS1_CMD1]\n\[\e[38;5;46m\]╰─>\[\e[0m\] '
    '';
    shellInit = ''
      eval "$(direnv hook bash)"
      export NIX_CONFIG="access-tokens = github.com=$(${pkgs.gh}/bin/gh auth token)"
    '';
  };

  programs.atuin = {
    enable = true;
    package = pkgsUnstable.atuin;
  };
  programs.zoxide.enable = true;
  programs.bat.enable = true;
  programs.nix-ld.enable = true;
  programs.appimage.enable = true;

  programs.direnv = {
    enable = true;
    package = pkgs.direnv;
    silent = true;
    loadInNixShell = false;
    nix-direnv = {
      enable = true;
      package = pkgs.nix-direnv;
    };
  };

  programs.obs-studio = {
    enable = true;
    plugins = with pkgs.obs-studio-plugins; [
      wlrobs
      obs-backgroundremoval
      obs-pipewire-audio-capture
      obs-vaapi
      obs-gstreamer
      obs-vkcapture
      # v1.1.0 assigns strrchr(const char*) to char*, which GCC 16 in
      # NixOS 26.11 rejects under -Werror=discarded-qualifiers.
      # Drop this override once nixpkgs ships a fixed version.
      (obs-advanced-masks.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [ ../patches/obs-advanced-masks-const-strrchr.patch ];
      }))
      droidcam-obs
    ];
  };

  programs.nh = {
    enable = true;
    clean.enable = true;
    clean.extraArgs = "--keep-since 4d --keep 3";
    flake = "/etc/nixos";
  };

  programs.ssh = {
    startAgent = true;
    agentTimeout = "1h";
  };
}
