#!/usr/bin/env bash
# ~/.config/sway/scripts/barre.sh — barre Waybar masquée façon Windows
# montrer : affiche la barre et la bande « sortie » juste en dessous
# cacher  : la souris a quitté la barre → on la cache tout de suite,
#           ou dès la fermeture du menu (Wi-Fi, Son, panneau…) ou du lanceur s'il y en a un d'ouvert
ATTENTE="/tmp/barre-attente-$USER"

arreter_attente() {
    [ -f "$ATTENTE" ] && kill "$(cat "$ATTENTE")" 2>/dev/null
    rm -f "$ATTENTE"
}

menu_ouvert() {
    eww active-windows 2>/dev/null | grep -qE '^(wifi|son|bluetooth|panneau|presse):' \
        || pgrep -x wofi >/dev/null
}

case "$1" in
    montrer)
        arreter_attente
        swaymsg bar hidden_state show >/dev/null
        eww open sortie >/dev/null 2>&1 ;;
    cacher)
        arreter_attente
        eww close sortie >/dev/null 2>&1
        if menu_ouvert; then
            ( while menu_ouvert; do sleep 0.5; done
              swaymsg bar hidden_state hide >/dev/null
              rm -f "$ATTENTE" ) &
            echo $! > "$ATTENTE"
        else
            swaymsg bar hidden_state hide >/dev/null
        fi ;;
esac
