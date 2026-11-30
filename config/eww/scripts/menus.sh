#!/usr/bin/env bash
# ~/.config/eww/scripts/menus.sh — gestion de tous les menus eww
#   ouvrir NOM   ouvre ce menu et ferme les autres (ou le ferme s'il est déjà ouvert)
#   fermer       ferme tous les menus
MENUS="wifi son bluetooth panneau"
S=~/.config/eww/scripts

ouverts() { eww active-windows 2>/dev/null | cut -d: -f1; }

fermer_tout() {
    for w in $(ouverts); do
        case " $MENUS " in *" $w "*) eww close "$w" >/dev/null 2>&1 ;; esac
    done
    eww update wifi_visible=false wifi_mdp_pour="" wifi_occupe="" \
               bt_visible=false bt_occupe="" >/dev/null 2>&1
    ( bluetoothctl scan off >/dev/null 2>&1 & )
    swaymsg mode default >/dev/null
}

case "$1" in
    ouvrir)
        nom=$2
        if ouverts | grep -qx "$nom"; then fermer_tout; exit 0; fi
        fermer_tout
        case "$nom" in
            wifi)
                eww update wifi_visible=true
                eww open wifi
                eww update wifi_liste="$("$S/wifi.sh" liste)" wifi_on="$("$S/wifi.sh" etat)"
                ( nmcli device wifi rescan >/dev/null 2>&1; sleep 2
                  eww update wifi_liste="$("$S/wifi.sh" liste)" ) & ;;
            bluetooth)
                eww update bt_visible=true
                eww open bluetooth
                eww update bt_liste="$("$S/bluetooth.sh" liste)" bt_on="$("$S/bluetooth.sh" etat)"
                ( bluetoothctl --timeout 20 scan on >/dev/null 2>&1 & ) ;;
            *)  eww open "$nom" ;;
        esac
        swaymsg mode menu >/dev/null ;;
    fermer)
        fermer_tout ;;
esac
