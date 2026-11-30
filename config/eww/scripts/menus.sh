#!/usr/bin/env bash
# ~/.config/eww/scripts/menus.sh — gestion de tous les menus eww (version rapide)
MENUS=" wifi son bluetooth panneau "
S=~/.config/eww/scripts

ouverts=""
for w in $(eww active-windows 2>/dev/null | cut -d: -f1); do
    case "$MENUS" in *" $w "*) ouverts="$ouverts $w" ;; esac
done

fermer_tout() {
    [ -n "$ouverts" ] && eww close $ouverts >/dev/null 2>&1
    swaymsg mode default >/dev/null &
    ( eww update wifi_visible=false wifi_mdp_pour="" wifi_occupe="" bt_visible=false bt_occupe=""
      bluetoothctl scan off ) >/dev/null 2>&1 &
}

case "$1" in
    ouvrir)
        nom=$2
        case " $ouverts " in *" $nom "*) fermer_tout; exit 0 ;; esac
        [ -n "$ouverts" ] && eww close $ouverts >/dev/null 2>&1
        eww open "$nom"
        swaymsg mode menu >/dev/null &
        case "$nom" in
            wifi)
                ( eww update wifi_visible=true wifi_mdp_pour="" wifi_occupe=""
                  eww update wifi_liste="$("$S/wifi.sh" liste)" wifi_on="$("$S/wifi.sh" etat)"
                  nmcli device wifi rescan; sleep 2
                  eww update wifi_liste="$("$S/wifi.sh" liste)" ) >/dev/null 2>&1 & ;;
            bluetooth)
                ( eww update bt_visible=true bt_occupe=""
                  eww update bt_liste="$("$S/bluetooth.sh" liste)" bt_on="$("$S/bluetooth.sh" etat)"
                  bluetoothctl --timeout 20 scan on ) >/dev/null 2>&1 & ;;
        esac ;;
    fermer)
        fermer_tout ;;
esac
