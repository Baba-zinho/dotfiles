#!/usr/bin/env bash
# ~/.config/eww/scripts/menus.sh — gestion des menus eww et du lanceur wofi (un seul ouvert à la fois)
MENUS=" wifi son bluetooth panneau presse "
S=~/.config/eww/scripts

ouverts=""
for w in $(eww active-windows 2>/dev/null | cut -d: -f1); do
    case "$MENUS" in *" $w "*) ouverts="$ouverts $w" ;; esac
done

fermer_tout() {
    pkill -x wofi
    [ -n "$ouverts" ] && eww close $ouverts >/dev/null 2>&1
    swaymsg mode default >/dev/null &
    ( eww update wifi_visible=false wifi_mdp_pour="" wifi_occupe="" bt_visible=false bt_occupe=""
      bluetoothctl scan off ) >/dev/null 2>&1 &
}

case "$1" in
    ouvrir)
        nom=$2
        if [ "$nom" = lanceur ]; then
            if pkill -x wofi; then fermer_tout; exit 0; fi
            eww close $ouverts >/dev/null 2>&1
            swaymsg mode menu >/dev/null
            wofi --show drun
            eww active-windows 2>/dev/null | grep -qE "^(wifi|son|bluetooth|panneau|presse):" || swaymsg mode default >/dev/null
            exit 0
        fi
        case " $ouverts " in *" $nom "*) fermer_tout; exit 0 ;; esac
        [ -n "$ouverts" ] && eww close $ouverts >/dev/null 2>&1
        [ "$nom" = presse ] && eww update presse_sel=0 presse_liste="$("$S/presse.sh" liste)"
        eww open "$nom"
        pkill -x wofi
        if [ "$nom" = presse ]; then swaymsg mode presse >/dev/null &
        else swaymsg mode menu >/dev/null &
        fi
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
