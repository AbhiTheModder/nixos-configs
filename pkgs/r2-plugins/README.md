# r2pm plugins

`r2pm -ci` compiles against whatever cc and glibc happen to be in the ambient
environment, so a plugin built inside an older shell.nix ends up linked
against an older glibc than radare2 and fails with errors like `undefined
reference to 'cosh@GLIBC_2.44'`. r2frida's npm step fails TLS checks, and the
upstream Makefiles add `/usr/local/lib` rpaths. In this set every plugin
builds against the system `pkgs.radare2` and installs into
`lib/radare2/<r2 version>/` of the iaito r2env, which is what
`r2 -H R2_LIBR_PLUGINS` reports. r2 loads native `.so` and `.r2.js` plugins
from there at startup, and iaito's wrapper puts the plugin CLIs on PATH.
Nothing installs into `~/.local/share/radare2`.

| attr      | provides                                           |
| --------- | -------------------------------------------------- |
| r2flutter | `core_flutter.so`, `r2flutter` CLI                 |
| r2garlic  | `core_r2garlic.so`                                 |
| r2hermes  | `libcore_hbc.so`, `r2hermes` CLI                   |
| r2unity   | `core_r2unity.so`, `bin_r2unity.so`, `r2unity` CLI |
| r2warp    | `libr2warp.so`                                     |
| r2ai      | `r2ai.so`, `r2ai` CLI, `decai.r2.js`               |
| r2mcp     | `libcore_r2mcp.so`, `r2mcp` MCP server             |
| radius2   | `radius2` CLI (offline lingeling + btor2tools)     |
| r2frida   | `io_frida.so` (frida 17.26.0), `r2frida-compile`   |
| r2dq      | `r2dq.r2.js` (`pdq`), bundled via r2frida-compile  |

## Updating

`./scripts/update.sh r2-plugins` bumps the HEAD-tracked plugins. Special cases:

- r2frida is pinned to a release tag: update the tag, the frida devkit
  version and the prebuilt `_agent.js` hash together.
- r2dq is a pinned flake input because GitHub serves that repo only to
  authenticated clients: bump the rev in `flake.nix`, then run
  `nix flake update r2dq`.
- r2warp and radius2 read the `Cargo.lock` from their own source, so nix
  fetches the source during evaluation (import from derivation, on by
  default).
- r2garlic's garlic sources come from the meson wrap pinned in the repo:
  update `garlicSources` if the wrap moves.

A new plugin needs a derivation installing into
`$out/lib/radare2/${radare2.version}` and an entry in the `r2plugins`
symlinkJoin.
