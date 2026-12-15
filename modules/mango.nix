{
  config,
  pkgs,
  inputs,
  primaryUser,
  ...
}:

let
  home = config.users.users.${primaryUser}.home;
  system = pkgs.stdenv.hostPlatform.system;

  mangoConfig = pkgs.writeText "mango-config.conf" ''
    monitor_rule=make:LG Electronics,model:LG ULTRAGEAR,serial:406NTYT7U066,width:1920,height:1080,refresh:60

    env=QT_AUTO_SCREEN_SCALE_FACTOR,1
    env=GDK_SCALE,1

    cursor_size=32
    cursor_theme=macOS
    trackpad_natural_scrolling=1
    border_radius=8
    border_px=2
    drag_tile_to_tile=1

    blur=1
    blur_layer=1
    blur_optimized=1
    blur_params_radius=5
    blur_params_num_passes=2
    blur_params_noise=0.02
    blur_params_brightness=0.9
    blur_params_contrast=0.9
    blur_params_saturation=1.0
    layer_animations=0
    shadows=1
    layer_shadows=0
    shadow_only_floating=0
    shadows_size=4
    shadows_blur=12
    shadows_position_x=2
    shadows_position_y=2
    shadows_color=0x000000ff
    focused_opacity=0.92
    unfocused_opacity=0.82

    layer_rule=no_blur:1,no_shadow:1,layer_name:noctalia-bar-default
    layer_rule=no_blur:1,no_shadow:1,layer_name:noctalia-notification
    layer_rule=no_blur:1,no_shadow:1,layer_name:noctalia-dock
    layer_rule=no_blur:1,no_shadow:1,layer_name:noctalia-panel
    layer_rule=no_blur:1,no_shadow:1,layer_name:noctalia-osd

    window_rule=is_floating:1,is_overlay:1,app_id:zen,title:Picture-in-Picture

    exec_once=noctalia
    exec_once=${autoScale}

    circle_layout=tile,scroller,grid
    bind=SUPER,n,switch_layout

    bind=Super,Return,spawn,wezterm
    bind=Super,b,spawn,zen
    bind=Alt,Q,killclient
    bind=Super,M,quit
    bind=Super,F,togglefullscreen
    bind=Super,R,setkeymode,resize
    bind=Alt,Tab,focusstack,next
    bind=Shift+Alt,Tab,focusstack,prev
    # bind=SUPER,Tab,spawn,noctalia msg window-switcher
    bind=Alt+Shift,Left,exchange_client,left
    bind=Alt+Shift,Right,exchange_client,right
    bind=Alt+Shift,Up,exchange_client,up
    bind=Alt+Shift,Down,exchange_client,down
    bind=Ctrl,1,view,1
    bind=Ctrl,2,view,2
    bind=Ctrl,3,view,3
    bind=Ctrl,4,view,4
    bind=Ctrl,5,view,5
    bind=Ctrl,6,view,6
    bind=Ctrl,7,view,7
    bind=Ctrl,8,view,8
    bind=Ctrl,9,view,9
    bind=Alt,1,tag,1
    bind=Alt,2,tag,2
    bind=Alt,3,tag,3
    bind=Alt,4,tag,4
    bind=Alt,5,tag,5
    bind=Alt,6,tag,6
    bind=Alt,7,tag,7
    bind=Alt,8,tag,8
    bind=Alt,9,tag,9

    bind=SUPER,space,spawn,noctalia msg panel-toggle launcher
    bind=SUPER,s,spawn,noctalia msg panel-toggle control-center
    bind=SUPER,comma,spawn,noctalia msg settings-toggle
    bind=SUPER,V,spawn,noctalia msg panel-toggle clipboard
    bind=SUPER,O,toggleoverview

    bind=SUPER,K,spawn_shell,pkill wshowkeys || wshowkeys -a bottom -F 'Sans Bold 20' -s '#B5B520ff' -f '#ecd29cff' -b '#201B1488' -l 60

    bind=NONE,XF86AudioRaiseVolume,spawn,noctalia msg volume-up
    bind=NONE,XF86AudioLowerVolume,spawn,noctalia msg volume-down
    bind=NONE,XF86AudioMute,spawn,noctalia msg volume-mute
    bind=NONE,XF86AudioMicMute,spawn,noctalia msg mic-mute
    bind=NONE,XF86MonBrightnessUp,spawn,noctalia msg brightness-up
    bind=NONE,XF86MonBrightnessDown,spawn,noctalia msg brightness-down
    bind=NONE,Print,spawn,noctalia msg screenshot-region
    bind=SHIFT,Print,spawn,noctalia msg screenshot-fullscreen

    key_mode=resize
    bind=NONE,Left,resizewin,-20,0
    bind=NONE,Right,resizewin,+20,0
    bind=NONE,Up,resizewin,0,-20
    bind=NONE,Down,resizewin,0,+20
    bind=NONE,Escape,setkeymode,default
    bind=NONE,Return,setkeymode,default

    key_mode=default

    mousebind=SUPER,btn_left,moveresize,curmove
    mousebind=SUPER,btn_right,moveresize,curresize

    source_optional=~/.config/mango/noctalia.conf
  '';

  mangoReload = pkgs.writeText "mango-reload.toml" ''
    [hooks]
    wallpaper_changed = "mmsg dispatch reload_config"
  '';

  # Mango applies scale 1 unless a monitor_rule says otherwise, so derive the
  # scale from each output's native mode: 4K -> 1.5 (logical 2560x1440),
  # 1440p -> 1.25, everything else stays 1. Runs as an exec_once watcher so
  # hotplugged monitors get scaled without config edits.
  autoScale = pkgs.writeShellScript "mango-auto-scale" ''
    #!/usr/bin/env bash
    set -u
    while :; do
      sleep 2
      json=$(mmsg get all-monitors 2>/dev/null) || continue
      [ -n "$json" ] || continue
      printf '%s' "$json" | ${pkgs.jq}/bin/jq -c '.monitors[]?' | while read -r mon; do
        name=$(printf '%s' "$mon" | ${pkgs.jq}/bin/jq -r '.name // empty')
        [ -n "$name" ] || continue
        scale=$(printf '%s' "$mon" | ${pkgs.jq}/bin/jq -r '.scale // 1')
        width=$(printf '%s' "$mon" | ${pkgs.jq}/bin/jq -r '.width // 0')
        target=$(awk -v w="$width" -v s="$scale" \
          'BEGIN { mw = w * s; sc = 1; if (mw >= 3800) sc = 1.5; else if (mw >= 2500) sc = 1.25; printf "%.2f", sc }')
        same=$(awk -v a="$scale" -v b="$target" \
          'BEGIN { print (a+0 >= b-0.01 && a+0 <= b+0.01) ? 1 : 0 }')
        [ "$same" = 1 ] || wlr-randr --output "$name" --scale "$target" >/dev/null 2>&1 || true
        sleep 1
      done
    done
  '';

  noctaliaConfig = pkgs.writeText "noctalia-config.toml" ''
    [shell]
    font_family = "Maple Mono NF CN"
    show_location = false
    polkit_agent = true
    settings_expand_all_groups = true

    [shell.greeter_sync]
    auto_sync = true

    [shell.panel]
    transparency_mode = "soft"
    borders = false
    shadow = false

    [shell.window_switcher]
    style = "carousel"
    mru = false
    show_caption = true
    show_count = true
    show_app_icon = true
    show_all_outputs = true
    current_workspace_only = false

    [shell.launcher.providers.panels]
    prefix = "pan"

    [shell.screenshot]
    directory = "${home}/Pictures/Screenshots"
    annotate = true
    skip_annotate_on_copy_save = true
    close_on_copy = true
    close_on_save = true

    [lockscreen]
    transition = ["fade", "wipe", "disc", "stripes", "zoom", "honeycomb"]
    transition_duration = 1500
    edge_smoothness = 0.3

    [audio]
    enable_sounds = true
    sound_volume = 0.5
    sound_theme = "freedesktop"

    [brightness]
    enable_ddcutil = true
    sync_all_monitors = true

    [brightness.monitor.eDP-1]
    backend = "backlight"

    [bar.default]
    auto_hide = true
    reserve_space = false
    shadow = false
    contact_shadow = false

    [widget.brightness]
    show_when_unavailable = true

    [widget.workspaces]
    show_tooltip = true

    [calendar]
    enabled = true

    [calendar.reminders]
    enabled = true
    use_event_reminders = true
    default_lead_minutes = 10
    all_day_digest_time = "09:00"

    [calendar.account.work_google]
    type = "google"
    name = "Work"

    [calendar.account.personal_google]
    type = "google"
    name = "Abhi"

    [calendar.account.wmd_google]
    type = "google"
    name = "WMD"

    [location]
    auto_locate = false
    address = "Chennai, IN"

    [weather]
    enabled = false

    [nightlight]
    enabled = true
    force = true

    [theme]
    source = "wallpaper"
    wallpaper_scheme = "m3-tonal-spot"

    [wallpaper]
    directory = "${home}/Pictures/walls"
  '';

  utcClockPluginToml = pkgs.writeText "utc-clock-plugin.toml" ''
    id = "abhi/utc-clock"
    name = "UTC Clock"
    version = "1.0.0"
    plugin_api = 4
    author = "abhi"

    [[widget]]
    id = "clock"
    entry = "clock.luau"

      [[widget.setting]]
      key = "show_utc"
      type = "bool"
      label_key = "settings.show_utc.label"
      default = false
  '';

  utcClockLuau = pkgs.writeText "utc-clock-clock.luau" ''
    local show_utc = noctalia.getConfig("show_utc")

    function update()
        noctalia.setUpdateInterval(1000)
        if show_utc then
            noctalia.runAsync("TZ=UTC date +'%H:%M  %Z'", function(result)
                if result.exitCode == 0 then
                    barWidget.setText(noctalia.string.trim(result.stdout))
                    barWidget.setTooltip("Right-click for local time")
                end
            end)
        else
            noctalia.runAsync("date +'%H:%M'", function(result)
                if result.exitCode == 0 then
                    barWidget.setText(noctalia.string.trim(result.stdout))
                    barWidget.setTooltip("Right-click for UTC time")
                end
            end)
        end
    end

    function onClick()
        show_utc = not show_utc
    end
  '';

  utcClockEnJson = pkgs.writeText "utc-clock-en.json" ''
    {
      "settings.show_utc.label": "Start in UTC"
    }
  '';

  ideapadPluginToml = pkgs.writeText "ideapad-plugin.toml" ''
    id = "abhi/ideapad-controls"
    name = "IdeaPad Controls"
    version = "1.0.0"
    plugin_api = 4
    author = "abhi"
    description = "Control Lenovo IdeaPad laptop features"
    icon = "laptop"

    [[widget]]
    id = "status"
    entry = "widget.luau"

      [[widget.setting]]
      key = "default_option"
      type = "select"
      label_key = "settings.default_option.label"
      default = "conservation_mode"
      options = [
        { value = "conservation_mode", label_key = "option.conservation_mode" },
        { value = "fan_mode", label_key = "option.fan_mode" },
        { value = "fn_lock", label_key = "option.fn_lock" },
        { value = "usb_charging", label_key = "option.usb_charging" },
      ]

    [[panel]]
    id = "control"
    entry = "panel.luau"
    width = 320
    height = 300
    placement = "attached"
    position = "auto"
    open_near_click = true
  '';

  ideapadWidgetLuau = pkgs.writeText "ideapad-widget.luau" ''
    local default_option = noctalia.getConfig("default_option")

    local OPTIONS = {"conservation_mode", "fan_mode", "fn_lock", "usb_charging"}
    local GLYPHS = {
      conservation_mode = "battery-charging",
      fan_mode = "fan",
      fn_lock = "keyboard",
      usb_charging = "usb",
    }
    local LABELS = {
      conservation_mode = "Cons",
      fan_mode = "Fan",
      fn_lock = "FnLk",
      usb_charging = "USB",
    }

    local sysfs_base = ""
    local available = {}
    local current_option = ""
    local current_value = "0"

    local function detect()
      local entries = noctalia.listDir("/sys/bus/platform/drivers/ideapad_acpi")
      if entries == nil then return end
      for _, entry in ipairs(entries) do
        if entry ~= "bind" and entry ~= "unbind" and entry ~= "module" and entry ~= "uevent" then
          local path = "/sys/bus/platform/drivers/ideapad_acpi/" .. entry .. "/"
          if noctalia.fileExists(path .. "conservation_mode") or noctalia.fileExists(path .. "fn_lock") then
            sysfs_base = path
            break
          end
        end
      end
      if sysfs_base == "" then return end
      for _, opt in ipairs(OPTIONS) do
        if noctalia.fileExists(sysfs_base .. opt) then
          table.insert(available, opt)
        end
      end
    end

    local function readOption(opt)
      local content = noctalia.readFile(sysfs_base .. opt)
      if content then
        return noctalia.string.trim(content)
      end
      return nil
    end

    local function writeOption(opt, value)
      noctalia.writeFile(sysfs_base .. opt, value)
    end

    detect()

    if #available == 0 then
      barWidget.setText("No IdeaPad")
      barWidget.setTooltip("No IdeaPad sysfs nodes found")
    else
      local found = false
      for _, opt in ipairs(available) do
        if opt == default_option then
          current_option = default_option
          found = true
          break
        end
      end
      if not found then
        current_option = available[1]
      end
    end

    function update()
      if current_option == "" then return end
      noctalia.setUpdateInterval(5000)
      local val = readOption(current_option)
      if val then
        current_value = val
        barWidget.setGlyph(GLYPHS[current_option] or "laptop")
        if val == "1" then
          barWidget.setGlyphColor("primary", "normal")
          barWidget.setText(LABELS[current_option] .. " ON")
        else
          barWidget.setGlyphColor("disabled", "normal")
          barWidget.setText(LABELS[current_option] .. " OFF")
        end
        barWidget.setTooltip("Click to toggle " .. (LABELS[current_option] or current_option) .. "\nRight-click for all options")
      end
    end

    function onClick()
      if current_option == "" then return end
      local new_val = current_value == "1" and "0" or "1"
      writeOption(current_option, new_val)
      current_value = new_val
      update()
    end

    function onRightClick()
      noctalia.togglePanel("abhi/ideapad-controls:control")
    end
  '';

  ideapadPanelLuau = pkgs.writeText "ideapad-panel.luau" ''
    local OPTIONS = {"conservation_mode", "fan_mode", "fn_lock", "usb_charging"}
    local LABELS = {
      conservation_mode = "Conservation Mode",
      fan_mode = "Fan Mode",
      fn_lock = "Fn Lock",
      usb_charging = "USB Charging",
    }
    local GLYPHS = {
      conservation_mode = "battery-charging",
      fan_mode = "fan",
      fn_lock = "keyboard",
      usb_charging = "usb",
    }

    local sysfs_base = ""
    local available = {}
    local states = {}

    local function detect()
      local entries = noctalia.listDir("/sys/bus/platform/drivers/ideapad_acpi")
      if entries == nil then return end
      for _, entry in ipairs(entries) do
        if entry ~= "bind" and entry ~= "unbind" and entry ~= "module" and entry ~= "uevent" then
          local path = "/sys/bus/platform/drivers/ideapad_acpi/" .. entry .. "/"
          if noctalia.fileExists(path .. "conservation_mode") or noctalia.fileExists(path .. "fn_lock") then
            sysfs_base = path
            break
          end
        end
      end
      if sysfs_base == "" then return end
      for _, opt in ipairs(OPTIONS) do
        if noctalia.fileExists(sysfs_base .. opt) then
          table.insert(available, opt)
        end
      end
    end

    local function readOption(opt)
      local content = noctalia.readFile(sysfs_base .. opt)
      if content then
        return noctalia.string.trim(content)
      end
      return nil
    end

    local function writeOption(opt, value)
      noctalia.writeFile(sysfs_base .. opt, value)
    end

    local function refreshStates()
      for _, opt in ipairs(available) do
        local val = readOption(opt)
        states[opt] = val == "1"
      end
    end

    detect()

    local function buildTree()
      local header = {
        ui.label({ text = "IdeaPad Controls", fontSize = 16, fontWeight = "bold", color = "on_surface" }),
        ui.separator({}),
      }
      local rows = {}
      for _, opt in ipairs(available) do
        local label = LABELS[opt] or opt
        local isOn = states[opt] or false
        table.insert(rows, ui.row({ gap = 12, align = "center" }, {
          ui.label({ text = label, flexGrow = 1 }),
          ui.toggle({ checked = isOn, onChange = "toggle_" .. opt }),
        }))
      end
      local all = {}
      for _, h in ipairs(header) do
        table.insert(all, h)
      end
      for _, r in ipairs(rows) do
        table.insert(all, r)
      end
      return ui.column({ gap = 16 }, all)
    end

    function onOpen()
      refreshStates()
      panel.render(buildTree())
    end

    function toggle_conservation_mode(value)
      states["conservation_mode"] = value == "true"
      writeOption("conservation_mode", value == "true" and "1" or "0")
      panel.render(buildTree())
    end
    function toggle_fan_mode(value)
      states["fan_mode"] = value == "true"
      writeOption("fan_mode", value == "true" and "1" or "0")
      panel.render(buildTree())
    end
    function toggle_fn_lock(value)
      states["fn_lock"] = value == "true"
      writeOption("fn_lock", value == "true" and "1" or "0")
      panel.render(buildTree())
    end
    function toggle_usb_charging(value)
      states["usb_charging"] = value == "true"
      writeOption("usb_charging", value == "true" and "1" or "0")
      panel.render(buildTree())
    end

    function update()
      noctalia.setUpdateInterval(5000)
      if #available > 0 then
        refreshStates()
        panel.render(buildTree())
      end
    end
  '';

  ideapadEnJson = pkgs.writeText "ideapad-en.json" ''
    {
      "settings.default_option.label": "Default option to display",
      "option.conservation_mode": "Conservation Mode",
      "option.fan_mode": "Fan Mode",
      "option.fn_lock": "Fn Lock",
      "option.usb_charging": "USB Charging"
    }
  '';
in
{
  imports = [
    inputs.mangowm.nixosModules.mango
    inputs.noctalia-greeter.nixosModules.default
  ];

  programs.mango.enable = true;

  xdg.portal.wlr.settings.screencast = {
    chooser_type = "dmenu";
    chooser_cmd = "${pkgs.wmenu}/bin/wmenu";
  };

  services.displayManager.noctalia-greeter = {
    enable = true;
    settings = {
      session.default = "Mango";
      cursor = {
        theme = "macOS";
        size = 32;
        path = "${pkgs.apple-cursor}/share/icons";
      };
    };
  };

  services.gnome.gnome-keyring.enable = true;
  services.gnome.gcr-ssh-agent.enable = false;

  hardware.bluetooth.enable = true;
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;

  xdg.terminal-exec.enable = true;
  xdg.terminal-exec.settings.default = [ "org.wezfurlong.wezterm.desktop" ];

  environment.systemPackages = with pkgs; [
    inputs.noctalia.packages.${system}.default

    wlr-randr
    gnome-disk-utility
  ];

  security.wrappers.wshowkeys = {
    source = "${pkgs.wshowkeys}/bin/wshowkeys";
    setuid = true;
    owner = "root";
    group = "root";
  };

  systemd.tmpfiles.rules = [
    "z /sys/bus/platform/drivers/ideapad_acpi/*/conservation_mode 0664 root ideapad_laptop"
    "z /sys/bus/platform/drivers/ideapad_acpi/*/fan_mode 0664 root ideapad_laptop"
    "z /sys/bus/platform/drivers/ideapad_acpi/*/fn_lock 0664 root ideapad_laptop"
    "z /sys/bus/platform/drivers/ideapad_acpi/*/touchpad 0664 root ideapad_laptop"
    "z /sys/bus/platform/drivers/ideapad_acpi/*/camera_power 0664 root ideapad_laptop"
    "z /sys/bus/platform/drivers/ideapad_acpi/*/usb_charging 0664 root ideapad_laptop"
    "d ${home}/.config/noctalia 0755 ${primaryUser} users -"
    "d ${home}/.config/mango 0755 ${primaryUser} users -"
    "d ${home}/.local/share/noctalia/plugins/utc-clock/translations 0755 ${primaryUser} users -"
    "d ${home}/.local/share/noctalia/plugins/ideapad-controls/translations 0755 ${primaryUser} users -"
    "L+ ${home}/.config/noctalia/config.toml - - - - ${noctaliaConfig}"
    "L+ ${home}/.config/noctalia/mango-reload.toml - - - - ${mangoReload}"
    "L+ ${home}/.local/share/noctalia/plugins/utc-clock/plugin.toml - - - - ${utcClockPluginToml}"
    "L+ ${home}/.local/share/noctalia/plugins/utc-clock/clock.luau - - - - ${utcClockLuau}"
    "L+ ${home}/.local/share/noctalia/plugins/utc-clock/translations/en.json - - - - ${utcClockEnJson}"
    "L+ ${home}/.local/share/noctalia/plugins/ideapad-controls/plugin.toml - - - - ${ideapadPluginToml}"
    "L+ ${home}/.local/share/noctalia/plugins/ideapad-controls/widget.luau - - - - ${ideapadWidgetLuau}"
    "L+ ${home}/.local/share/noctalia/plugins/ideapad-controls/panel.luau - - - - ${ideapadPanelLuau}"
    "L+ ${home}/.local/share/noctalia/plugins/ideapad-controls/translations/en.json - - - - ${ideapadEnJson}"
    "L+ ${home}/.config/mango/config.conf - - - - ${mangoConfig}"
  ];
}
