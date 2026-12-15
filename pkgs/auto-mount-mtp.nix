{
  writeShellScriptBin,
  glib,
  gvfs,
  gnugrep,
  gnused,
}:

writeShellScriptBin "auto-mount-mtp" ''
  export GIO_EXTRA_MODULES=${gvfs}/lib/gio/modules
  export XDG_RUNTIME_DIR=/run/user/$(id -u)
  export DBUS_SESSION_BUS_ADDRESS=unix:path=$XDG_RUNTIME_DIR/bus

  for i in $(seq 1 30); do
    uri=$(${glib.bin}/bin/gio mount -li 2>/dev/null | \
      ${gnugrep}/bin/grep -A5 "GProxyVolumeMonitorMTP" | \
      ${gnugrep}/bin/grep "activation_root=" | \
      ${gnused}/bin/sed 's/.*activation_root=//')
    if [ -n "$uri" ]; then
      ${glib.bin}/bin/gio mount "$uri" 2>/dev/null
      exit 0
    fi
    sleep 0.2
  done
''
