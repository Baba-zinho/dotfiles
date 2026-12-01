#!/usr/bin/env bash
# ~/.config/sway/scripts/osd.sh — touches son / luminosité + petite notification avec le pourcentage
# osd.sh son+ | son- | muet | lumi+ | lumi-
# Son : pas de 5 %, plafonné à 100 % · Luminosité : pas de 10 %, jamais sous 5 % (à 0 l'écran s'éteint)
# La luminosité est lue directement dans /sys (aucun programme en plus) pour suivre une touche maintenue
ID="/tmp/osd-id-$USER"
I_SON=$(printf '\xf3\xb0\x95\xbe')
I_MUET=$(printf '\xf3\xb0\x9d\x9f')
I_LUMI=$(printf '\xf3\xb0\x83\xa0')

case "$1" in
    son+)  wpctl set-mute @DEFAULT_AUDIO_SINK@ 0
           wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+ ;;
    son-)  wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- ;;
    muet)  wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle ;;
    lumi+|lumi-)
           for dev in /sys/class/backlight/*; do break; done
           read -r max < "$dev/max_brightness"; read -r cur < "$dev/brightness"
           v=$(( (cur * 100 + max / 2) / max ))
           if [ "$1" = lumi+ ]; then v=$(( (v + 10) / 10 * 10 )); (( v > 100 )) && v=100
           else v=$(( (v - 1) / 10 * 10 )); (( v < 5 )) && v=5; fi
           brightnessctl -q set "$v%" ;;
    *)     exit 1 ;;
esac

case "$1" in
    son*|muet)
        etat=$(wpctl get-volume @DEFAULT_AUDIO_SINK@)
        v=$(awk '{printf "%d", $2 * 100 + 0.5}' <<< "$etat")
        if [[ $etat == *MUTED* ]]; then texte="$I_MUET  Son coupé"; v=0
        else texte="$I_SON  Son  $v %"; fi ;;
    lumi*)
        texte="$I_LUMI  Luminosité  $v %" ;;
esac

# Bulle envoyée en arrière-plan : la touche suivante n'attend pas
id=$(cat "$ID" 2>/dev/null)
( notify-send -p -a osd -r "${id:-0}" -t 1200 -h "int:value:$v" "$texte" > "$ID" ) &
