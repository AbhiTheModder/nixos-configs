{
  pkgs,
  radare2,
  r2dqSrc ? null,
}:

let
  inherit (pkgs) lib;

  r2ver = radare2.version;
  plugdir = "lib/radare2/${r2ver}";

  r2Plugin =
    attrs:
    pkgs.stdenv.mkDerivation (
      attrs
      // {
        buildInputs = (attrs.buildInputs or [ ]) ++ [ radare2 ];
        nativeBuildInputs = (attrs.nativeBuildInputs or [ ]) ++ [
          radare2
          pkgs.pkg-config
        ];
        strictDeps = true;
      }
    );

  installPlugins =
    entries:
    ''
      runHook preInstall
      mkdir -p "$out/${plugdir}" $out/bin
    ''
    + lib.concatMapStringsSep "\n" (e: "install -Dm555 ${e.from} \"$out/${plugdir}/${e.as}\"") (
      lib.filter (e: e ? as) entries
    )
    + "\n"
    + lib.concatMapStringsSep "\n" (e: "install -Dm555 ${e.from} \"$out/bin/${e.bin}\"") (
      lib.filter (e: e ? bin) entries
    )
    + "\nrunHook postInstall\n";

  src_r2flutter = pkgs.fetchFromGitHub {
    owner = "radareorg";
    repo = "r2flutter";
    rev = "9d87535cb02d003d0575b7f20040cf2cd8f30d54";
    hash = "sha256-5EJzJhJwa61vYLQ3GhLyOqbgtlh/Q3HmSXeqEcUAf2o=";
  };
  src_r2garlic = pkgs.fetchFromGitHub {
    owner = "radareorg";
    repo = "r2garlic";
    rev = "1a8f76d5eb9137d0545e05ec28ab78102f09a952";
    hash = "sha256-mSHo1kjayYzMWnvlsFedRA1GzOA+0EkWjrZ9oSWxZ04=";
  };
  src_r2hermes = pkgs.fetchFromGitHub {
    owner = "radareorg";
    repo = "r2hermes";
    rev = "84d21dee96bb439636fce4a8770738bf693b593d";
    hash = "sha256-tnsvGf4fx9HmXqeUjiOuCM2Aw07wEPv05mGojTIDCwM=";
  };
  src_r2unity = pkgs.fetchFromGitHub {
    owner = "radareorg";
    repo = "r2unity";
    rev = "ac6daff509887198b0a952f9fa277366e901f88b";
    hash = "sha256-vKNpUq1toT09VzzsgkJqfNC1UlTTr7nljgM8/8fpwaM=";
  };
  src_r2ai = pkgs.fetchFromGitHub {
    owner = "radareorg";
    repo = "r2ai";
    rev = "87c842ab96c261064a2141d0aedb276d46734ccc";
    hash = "sha256-ugx50kgtjtKmZdFqJKpTjTsEEr84I1IWJbe9GVPBNjs=";
  };
  src_r2mcp = pkgs.fetchFromGitHub {
    owner = "dnakov";
    repo = "radare2-mcp";
    rev = "2b431cdd20ca6f8fb50e5cac5e65529e747ed415";
    hash = "sha256-KKBtohfh5mxX8Q63wh0VJvPpXm7wq7FYznDT7MYTZZY=";
  };
  src_radius2 = pkgs.fetchFromGitHub {
    owner = "radareorg";
    repo = "radius2";
    rev = "99f8e6ae124f6f2496e797191f549d61b05b388a";
    hash = "sha256-H2pAm10COwGfajEaCKjrl/OqzA1y+57OENQRWnOV5eM=";
  };

  lingeling = pkgs.stdenv.mkDerivation {
    pname = "lingeling";
    version = "unstable-7d5db724";
    src = pkgs.fetchFromGitHub {
      owner = "arminbiere";
      repo = "lingeling";
      rev = "7d5db72420b95ab356c98ca7f7a4681ed2c59c70";
      hash = "sha256-XRLJT7So/8yOpPCLSxje51YRhXdjvrqZkDdqmtnPBvg=";
    };
    buildPhase = ''
      runHook preBuild
      ./configure.sh -fPIC
      make -j$NIX_BUILD_CORES liblgl.a
      runHook postBuild
    '';
    installPhase = ''
      runHook preInstall
      install -Dm444 liblgl.a $out/lib/liblgl.a
      install -Dm444 lglib.h $out/include/lglib.h
      runHook postInstall
    '';
  };

  btor2tools = pkgs.stdenv.mkDerivation {
    pname = "btor2tools";
    version = "unstable-1df768d7";
    src = pkgs.fetchFromGitHub {
      owner = "boolector";
      repo = "btor2tools";
      rev = "1df768d75adfb13a8f922f5ffdd1d58e80cb1cc2";
      hash = "sha256-Klyirxy2cuRHUVTi0ItbwfxZe6AzstiL+aVarF2zkA0=";
    };
    buildPhase = ''
      runHook preBuild
      ./configure.sh -fPIC
      make -j$NIX_BUILD_CORES
      runHook postBuild
    '';
    installPhase = ''
      runHook preInstall
      install -Dm444 build/libbtor2parser.a $out/lib/libbtor2parser.a
      install -Dm444 src/btor2parser/btor2parser.h $out/include/btor2parser.h
      runHook postInstall
    '';
  };
in
rec {
  r2flutter = r2Plugin {
    pname = "r2flutter";
    version = "0.6.0";
    src = src_r2flutter;
    nativeBuildInputs = [
      pkgs.meson
      pkgs.ninja
    ];
    R2_LIBR_PLUGINS = "${placeholder "out"}/${plugdir}";
  };

  r2garlic = r2Plugin {
    pname = "r2garlic";
    version = "0.1.3";
    src = src_r2garlic;

    garlicSources = pkgs.fetchurl {
      url = "https://codeload.github.com/neocanable/garlic/legacy.tar.gz/c40b04ae4465b0658b87cb49a892f31a7204a5ae";
      hash = "sha256-XDyUA6+rTqTTKbw1zS3lvtBATPcoUEWk3w+WYngNffA=";
    };

    postUnpack = ''
      root="$NIX_BUILD_TOP/$sourceRoot"
      garlic_dir=$(sed -n 's/^directory = //p' "$root/subprojects/garlic.wrap")
      mkdir -p "$root/subprojects/$garlic_dir"
      tar -xf "$garlicSources" -C "$root/subprojects/$garlic_dir" --strip-components=1
      chmod -R u+w "$root/subprojects/$garlic_dir"
      (
        cd "$root/subprojects/$garlic_dir"
        patch -p1 < "$root/subprojects/packagefiles/decompiler-context.patch"
        cp -r "$root/subprojects/packagefiles/garlic/." .
      )
    '';

    buildPhase = ''
      runHook preBuild
      make -j$NIX_BUILD_CORES core_r2garlic.so
      runHook postBuild
    '';

    installPhase = installPlugins [
      {
        from = "core_r2garlic.so";
        as = "core_r2garlic.so";
      }
    ];
  };

  r2hermes = r2Plugin {
    pname = "r2hermes";
    version = "1.6.2";
    src = src_r2hermes;
    nativeBuildInputs = [
      pkgs.meson
      pkgs.ninja
    ];
    mesonFlags = [
      "-Dr2_plugdir=${placeholder "out"}/${plugdir}"
    ];
  };

  r2unity = r2Plugin {
    pname = "r2unity";
    version = "1.2.9";
    src = src_r2unity;
    nativeBuildInputs = [
      pkgs.meson
      pkgs.ninja
    ];
    mesonFlags = [
      "-Dplugins=enabled"
      "-Dr2_plugindir=${placeholder "out"}/${plugdir}"
    ];
  };

  r2warp = pkgs.rustPlatform.buildRustPackage rec {
    pname = "r2warp";
    version = "0.1.1";

    src = pkgs.fetchFromGitHub {
      owner = "radareorg";
      repo = "r2warp";
      rev = "07ca03e54e0c0062d06f89b8ddd1e5214480c924";
      hash = "sha256-BoWuTLzHK96FGE8ZEhuL94uNgBGbUwznAld9F8yxH4E=";
    };

    cargoLock = {
      lockFile = "${src}/Cargo.lock";
      outputHashes = {
        "warp-1.0.1" = "sha256-+X0zn6ClsBZMteyFa7BEX/qzZmmG6TrJfWX4NY0eExo=";
      };
    };

    nativeBuildInputs = [ radare2 ];
    cargoBuildFlags = [ "--lib" ];

    postInstall = ''
      mkdir -p "$out/${plugdir}"
      install -Dm555 target/x86_64-unknown-linux-gnu/release/libr2warp.so "$out/${plugdir}/libr2warp.so"
    '';
  };

  r2ai = r2Plugin {
    pname = "r2ai";
    version = "1.5.4";
    src = src_r2ai;

    buildPhase = ''
      runHook preBuild
      make -C src -j$NIX_BUILD_CORES all
      runHook postBuild
    '';

    installPhase = installPlugins [
      {
        from = "src/r2ai.so";
        as = "r2ai.so";
      }
      {
        from = "decai/decai.r2.js";
        as = "decai.r2.js";
      }
      {
        from = "src/r2ai";
        bin = "r2ai";
      }
    ];
  };

  r2mcp = r2Plugin {
    pname = "r2mcp";
    version = "1.9.0";
    src = src_r2mcp;

    postPatch = "substituteInPlace src/Makefile --replace-fail \"which \" \"command -v \"";

    buildPhase = ''
      runHook preBuild
      make -C src -j$NIX_BUILD_CORES all
      runHook postBuild
    '';

    installPhase = installPlugins [
      {
        from = "src/libcore_r2mcp.so";
        as = "libcore_r2mcp.so";
      }
      {
        from = "src/r2mcp";
        bin = "r2mcp";
      }
    ];
  };

  radius2 = pkgs.rustPlatform.buildRustPackage rec {
    pname = "radius2";
    version = "1.2.0";

    src = src_radius2;

    cargoLock.lockFile = "${src}/Cargo.lock";

    nativeBuildInputs = [
      pkgs.cmake
      radare2
    ];

    cargoBuildFlags = [
      "--package"
      "radius2"
    ];

    CMAKE_POLICY_VERSION_MINIMUM = "3.5";

    postPatch = ''
      vendorDir="$(ls -d "$NIX_BUILD_TOP"/cargo-vendor-dir/boolector-sys-*)"
      install -Dm444 ${lingeling}/lib/liblgl.a "$vendorDir/boolector/deps/install/lib/liblgl.a"
      install -Dm444 ${lingeling}/include/lglib.h "$vendorDir/boolector/deps/install/include/lglib.h"
      install -Dm444 ${btor2tools}/lib/libbtor2parser.a "$vendorDir/boolector/deps/install/lib/libbtor2parser.a"
      install -Dm444 ${btor2tools}/include/btor2parser.h "$vendorDir/boolector/deps/install/include/btor2parser.h"
      substituteInPlace "$vendorDir/build-vendor.rs" --replace-fail '"/usr/bin/env"' '"env"'
      substituteInPlace "$vendorDir/boolector/src/CMakeLists.txt" \
        --replace-fail 'set(BTOR_STATIC_FLAGS "-static")' 'set(BTOR_STATIC_FLAGS "")'
    '';

    doCheck = false;
  };

  r2frida = r2Plugin {
    pname = "r2frida";
    version = "6.2.6";
    src = pkgs.fetchFromGitHub {
      owner = "nowsecure";
      repo = "r2frida";
      rev = "6.2.6";
      hash = "sha256-2r9w21yAP84aWM3Xt8+wI+GsneNo3fe4+HqXBngEjTk=";
    };

    fridaDevkit = pkgs.fetchurl {
      url = "https://github.com/frida/frida/releases/download/17.26.0/frida-core-devkit-17.26.0-linux-x86_64.tar.xz";
      hash = "sha256-FU4kUe5NJ95YdkDHtwXY1Iqllz3Cnzwt0EabN6WJ1b8=";
    };

    prebuiltAgent = pkgs.fetchurl {
      url = "https://github.com/nowsecure/r2frida/releases/download/6.2.6/_agent.js";
      hash = "sha256-KbBgDa3aVvwhxHLfWos2TSSjWAxKsated5R/e9m5Isc=";
    };

    nativeBuildInputs = with pkgs; [
      git
      curl
      wget
      xz
    ];

    postPatch = "substituteInPlace Makefile --replace-fail \"CFLAGS+=-Werror\" \"CFLAGS+=-Wno-error\"";

    postUnpack = ''
      root="$NIX_BUILD_TOP/$sourceRoot"
      mkdir -p "$root/ext/frida-linux-17.26.0"
      tar -xf "$fridaDevkit" -C "$root/ext/frida-linux-17.26.0"
      (cd "$root/ext" && ln -fs frida-linux-17.26.0 frida)
      cp "$prebuiltAgent" "$root/src/_agent.js"
    '';

    buildPhase = ''
      runHook preBuild
      make -j$NIX_BUILD_CORES \
        R2FRIDA_PRECOMPILED_AGENT=1 \
        R2FRIDA_PRECOMPILED_AGENT_PATH="$prebuiltAgent" \
        src/r2frida-compile io_frida.so
      runHook postBuild
    '';

    installPhase = installPlugins [
      {
        from = "io_frida.so";
        as = "io_frida.so";
      }
      {
        from = "src/r2frida-compile";
        bin = "r2frida-compile";
      }
    ];
  };

  r2dq = pkgs.stdenv.mkDerivation {
    pname = "r2dq";
    version = "0-unstable-2025-12-14";
    src = r2dqSrc;

    strictDeps = true;
    nativeBuildInputs = [ r2frida ];

    buildPhase = ''
      runHook preBuild
      HOME=$TMPDIR r2frida-compile -cS -o r2dq.r2.js src/main.ts
      runHook postBuild
    '';

    installPhase = installPlugins [
      {
        from = "r2dq.r2.js";
        as = "r2dq.r2.js";
      }
    ];
  };

  r2plugins = pkgs.symlinkJoin {
    name = "r2plugins-${r2ver}";
    paths = [
      r2flutter
      r2garlic
      r2hermes
      r2unity
      r2warp
      r2ai
      r2mcp
      radius2
      r2frida
      r2dq
    ];
  };
}
