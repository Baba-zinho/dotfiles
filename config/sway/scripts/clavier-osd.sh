#!/usr/bin/env bash
# Affiche une petite notification à chaque changement de disposition du clavier.
icone=$(printf '\xf3\xb0\x8c\x8c')
prev=""
swaymsg -t subscribe -m '["input"]' \
| jq --unbuffered -r 'select(.change == "xkb_layout") | .input.xkb_active_layout_name // empty' \
| while read -r nom; do
    [ "$nom" = "$prev" ] && continue
    prev=$nom
    case "$nom" in
        French*)          fr="Français" ;;
        "English (US)"*)  fr="Anglais (US)" ;;
        *)                fr="$nom" ;;
    esac
    id=$(notify-send -p -a clavier -r "${id:-0}" -t 1200 "$icone  $fr")
done
