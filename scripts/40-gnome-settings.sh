#!/usr/bin/env bash
# Configurações do GNOME (gsettings), derivadas do jpmdesk.conf.
source "$(dirname "$0")/lib.sh"

b() { [[ $1 == 1 ]] && echo true || echo false; }   # 1/0 -> true/false
q() { printf "'%s'" "$1"; }                          # texto -> 'texto'

I=org.gnome.desktop.interface
WM=org.gnome.desktop.wm.preferences

log "Aparência"
gset $I color-scheme "$COLOR_SCHEME"
gset $I gtk-theme "$(q "$GTK_THEME")"
gset $I icon-theme "$(q "$ICON_THEME")"
gset $I cursor-theme "$(q "$CURSOR_THEME")"
gset $I cursor-size "$CURSOR_SIZE"
gset --ext=user-theme@gnome-shell-extensions.gcampax.github.com \
     org.gnome.shell.extensions.user-theme name "$(q "$GTK_THEME")"
if [[ -n $WALLPAPER ]]; then
  [[ -f $WALLPAPER ]] || die "WALLPAPER não encontrado: $WALLPAPER"
  uri="'file://$(realpath "$WALLPAPER")'"
  gset org.gnome.desktop.background picture-uri "$uri"
  gset org.gnome.desktop.background picture-uri-dark "$uri"
  gset org.gnome.desktop.background picture-options "'zoom'"
fi

log "Fontes"
gset $I font-name "$(q "$UI_FONT")"
gset $I monospace-font-name "$(q "$MONO_FONT")"
gset $WM titlebar-font "$(q "$TITLEBAR_FONT")"
gset $I font-antialiasing "'rgba'"
gset $I font-hinting "'slight'"

log "Relógio, cantos ativos e janelas"
gset $I clock-format "'24h'"
gset $I clock-show-date true
gset $I enable-hot-corners false
gset $WM button-layout "$(q "$BUTTON_LAYOUT")"
gset $WM num-workspaces 4
gset org.gnome.mutter edge-tiling true
gset org.gnome.mutter dynamic-workspaces true

log "Dock (Dash to Dock)"
D=(--ext=dash-to-dock@micxgx.gmail.com org.gnome.shell.extensions.dash-to-dock)
gset "${D[@]}" dock-position "$(q "$DOCK_POSITION")"
gset "${D[@]}" extend-height false
gset "${D[@]}" dock-fixed "$( [[ $DOCK_AUTOHIDE == 1 ]] && echo false || echo true )"
gset "${D[@]}" intellihide "$(b "$DOCK_AUTOHIDE")"
gset "${D[@]}" dash-max-icon-size "$DOCK_ICON_SIZE"
gset "${D[@]}" transparency-mode "'FIXED'"
gset "${D[@]}" custom-background-color true
gset "${D[@]}" background-color "$(q "$DOCK_COLOR")"
gset "${D[@]}" background-opacity "$DOCK_OPACITY"
gset "${D[@]}" custom-theme-shrink true
gset "${D[@]}" running-indicator-style "'DOTS'"
gset "${D[@]}" click-action "'focus-or-previews'"
gset "${D[@]}" show-trash false
gset "${D[@]}" show-mounts false
gset "${D[@]}" show-apps-at-top false

log "Barra superior (Just Perfection)"
J=(--ext=just-perfection-desktop@just-perfection org.gnome.shell.extensions.just-perfection)
gset "${J[@]}" activities-button "$(b "$SHOW_ACTIVITIES_BUTTON")"
gset "${J[@]}" panel-size "$PANEL_SIZE"
gset "${J[@]}" world-clock false

log "Desfoque (Blur my Shell)"
blur_list=$(python3 -I -c 'import sys; print(str(sys.argv[1:]))' $BLUR_APPS)
BA=(--ext=blur-my-shell@aunetx org.gnome.shell.extensions.blur-my-shell.applications)
gset "${BA[@]}" blur "$( [[ -n $BLUR_APPS ]] && echo true || echo false )"
gset "${BA[@]}" enable-all false
gset "${BA[@]}" opacity 255
gset "${BA[@]}" whitelist "$blur_list"

log "Cantos arredondados (Rounded Window Corners)"
R=(--ext=rounded-window-corners@yilozt org.gnome.shell.extensions.rounded-window-corners)
gset "${R[@]}" global-rounded-corner-settings \
  "{'padding': <{'left': <uint32 1>, 'right': <uint32 1>, 'top': <uint32 1>, 'bottom': <uint32 1>}>, 'keep_rounded_corners': <{'maximized': <$(b "$ROUND_MAXIMIZED")>, 'fullscreen': <false>}>, 'border_radius': <uint32 $CORNER_RADIUS>, 'smoothing': <uint32 0>}"
gset "${R[@]}" tweak-kitty-terminal true

log "Luz noturna"
C=org.gnome.settings-daemon.plugins.color
gset $C night-light-enabled "$(b "$NIGHT_LIGHT")"
gset $C night-light-schedule-automatic false
gset $C night-light-schedule-from "$NIGHT_FROM"
gset $C night-light-schedule-to "$NIGHT_TO"
gset $C night-light-temperature "uint32 $NIGHT_TEMP"

log "Teclado e touchpad"
gset org.gnome.desktop.input-sources sources "[('xkb', '$KEYBOARD_LAYOUT')]"
gset org.gnome.desktop.peripherals.touchpad natural-scroll "$(b "$NATURAL_SCROLL")"

log "Atalhos"
gset org.gnome.shell.keybindings toggle-overview "['<Super>s']"
gset org.gnome.shell.keybindings toggle-application-view "['<Super>a']"
gset org.gnome.desktop.wm.keybindings minimize "['<Super>h']"
gset org.gnome.desktop.wm.keybindings show-desktop "['<Primary><Super>d', '<Primary><Alt>d', '<Super>d']"
MK=/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings
KB=org.gnome.settings-daemon.plugins.media-keys.custom-keybinding
shortcut() { # id nome comando atalho
  gset "$KB:$MK/$1/" name "$(q "$2")"
  gset "$KB:$MK/$1/" command "$(q "$3")"
  gset "$KB:$MK/$1/" binding "$(q "$4")"
}
shortcut custom0 'Kitty'    "$TERMINAL_CMD" '<Super>Return'
shortcut custom1 'Arquivos' "$FILES_CMD"    '<Super>e'
browser_name=$([[ $BROWSER_CMD == brave-browser ]] && echo Brave || echo Navegador)
shortcut custom2 "$browser_name" "$BROWSER_CMD" '<Super>b'
gset org.gnome.settings-daemon.plugins.media-keys custom-keybindings \
  "['$MK/custom0/', '$MK/custom1/', '$MK/custom2/']"
