#!/usr/bin/env bash
# ~/.config/sway/scripts/barre.sh — barre Waybar masquée façon Windows
# montrer : affiche la barre ; cacher : la cache 3 s plus tard,
# sauf tant qu'un menu (Wi-Fi, Son, panneau…) ou le lanceur est ouvert
MINUTERIE="/tmp/barre-minuterie-$USER"

arreter_minuterie() {
    [ -f "$MINUTERIE" ] && kill "$(cat "$MINUTERIE")" 2>/dev/null
    rm -f "$MINUTERIE"
}

case "$1" in
    montrer)
        arreter_minuterie
        swaymsg bar hidden_state show >/dev/null ;;
    cacher)
        arreter_minuterie
        (
            sleep 3
            while eww active-windows 2>/dev/null | grep -qE '^(wifi|son|bluetooth|panneau|presse):' \
                  || pgrep -x wofi >/dev/null; do
                sleep 1
            done
            swaymsg bar hidden_state hide >/dev/null
            rm -f "$MINUTERIE"
        ) &
        echo $! > "$MINUTERIE" ;;
esac
