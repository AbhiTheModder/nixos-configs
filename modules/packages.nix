{
  pkgs,
  pkgsUnstable,
  inputs,
  ...
}:

let
  # Nixpkgs builds these Rust crates in system mode, but Codex omits their libraries.
  codexWithSystemDeps = pkgsUnstable.codex.overrideAttrs (old: {
    buildInputs = old.buildInputs ++ [
      pkgsUnstable.aws-lc
      pkgsUnstable.zstd
      pkgsUnstable.oniguruma
      pkgsUnstable.sqlite
    ];
    # Codex's release build OOMs when Cargo uses all host CPUs.
    preBuild = (old.preBuild or "") + ''
      export NIX_BUILD_CORES=$(( NIX_BUILD_CORES > 2 ? 2 : NIX_BUILD_CORES ))
    '';
  });

  # tree-sitter-perl (pinned by Helix's grammars.nix) vendors an old glibc
  # bsearch.c definition, which glibc 2.44 in C23 mode breaks by defining
  # bsearch as a _Generic macro via <stdlib.h>. Patch with #undef bsearch.
  # Drop this once Helix pins a fixed grammar rev.
  helixWithPerlFix = pkgs.helix.override {
    grammarOverlays = [
      (
        _final: prev:
        if prev ? perl then
          {
            perl = prev.perl.overrideAttrs (old: {
              patches = (old.patches or [ ]) ++ [ ../patches/tree-sitter-perl-undef-bsearch.patch ];
            });
          }
        else
          { }
      )
    ];
  };

  # Ekphos uses tikv-jemalloc-sys, but nixpkgs 26.11's cargoSetupHook
  # forces JEMALLOC_OVERRIDE onto a nonexistent sentinel path unless a
  # system jemalloc is provided. rust-jemalloc-sys's setup hook exports
  # the real prefixed library. Drop once upstream adds it.
  ekphosWithSystemJemalloc =
    inputs.ekphos.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs
      (old: {
        buildInputs = (old.buildInputs or [ ]) ++ [ pkgs.rust-jemalloc-sys ];
      });

  # Provides `node` backed by `bun`, so tools hardcoding
  # `#!/usr/bin/env node` or spawning `node` work without nodejs.
  # A plain `ln -s bun node` can't handle `node --version` / `-v`
  # (bun's node-wrapper has no REPL/version flag), so this wrapper
  # answers version probes with bun's node compat version and
  # passes everything else through to bun.
  # Remove this if you add `nodejs` to systemPackages (bin/node collision).
  bun-as-node = pkgs.writeShellScriptBin "node" ''
    if [[ "''${1:-}" == "--version" || "''${1:-}" == "-v" ]]; then
      exec ${pkgs.bun}/bin/bun -e 'console.log(process.version)'
    fi
    exec ${pkgs.bun}/bin/bun "$@"
  '';
in
{
  environment.systemPackages =
    with pkgs;
    [
      inputs.wezterm.packages.${pkgs.stdenv.hostPlatform.system}.default
      wget
      git
      gh
      zip
      unzip
      microfetch
      scrcpy
      mediawriter
      distrobox
      jdk17
      fixPythonPkg
      eza
      bun
      bun-as-node
      vlc
      helixWithPerlFix
      udiskie
      gvfs
      auto-mount-mtp
      glib.bin
      wl-clipboard
      wmenu
      ddcutil
      delta
      nixd
      nixfmt-rfc-style
      croc
      bubblewrap
      kdePackages.kdenlive
      wshowkeys
      axel
      ripgrep
      iaito
      jadx
      burpsuite
      imhex
      ida-pro
      xp-pen-deco-01-v2-driver
      apple-cursor
      kdePackages.ark
      handbrake
      zen-browser
      upscayl
      mechvibes-lite
      bunnylol
      python3
      python3Packages.pip
      yazi
      claude-code
      ekphosWithSystemJemalloc
      archivemount
      ripdrag
      ouch
      adwaita-icon-theme
      gnome-themes-extra
      libfaketime
      google-cloud-sdk
    ]
    ++ (with pkgsUnstable; [
      android-studio
      ty
      ruff
      zed-editor-fhs
      proton-vpn-cli
      codexWithSystemDeps
      antigravity-cli
      frida-tools
      # (lutris.override {
      # extraLibraries = pkgs: with pkgs; [ vulkan-loader ];
      # })
    ]);
}
