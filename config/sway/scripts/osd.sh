#!/usr/bin/env bash
# ~/.config/sway/scripts/osd.sh — touches son / luminosité + petite notification avec le pourcentage
# osd.sh son+ | son- | muet | lumi+ | lumi-
# Pas de 5 %, son plafonné à 100 %, luminosité jamais sous 5 % (à 0 l'écran s'éteint)
ID="/tmp/osd-id-$USER"
I_SON=$(printf '\xf3\xb0\x95\xbe')
I_MUET=$(printf '\xf3\xb0\x9d\x9f')
I_LUMI=$(printf '\xf3\xb0\x83\xa0')

case "$1" in
    son+)  wpctl set-mute @DEFAULT_AUDIO_SINK@ 0
           wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+ ;;
    son-)  wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- ;;
    muet)  wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle ;;
    lumi+) brightnessctl -q set 5%+ ;;
    lumi-) p=$(brightnessctl -m | cut -d, -f4 | tr -d %)
           if [ "${p:-0}" -gt 10 ]; then brightnessctl -q set 5%-; else brightnessctl -q set 5%; fi ;;
    *)     exit 1 ;;
esac

case "$1" in
    son*|muet)
        etat=$(wpctl get-volume @DEFAULT_AUDIO_SINK@)
        v=$(awk '{printf "%d", $2 * 100 + 0.5}' <<< "$etat")
        if [[ $etat == *MUTED* ]]; then texte="$I_MUET  Son coupé"; v=0
        else texte="$I_SON  Son  $v %"; fi ;;
    lumi*)
        v=$(brightnessctl -m | cut -d, -f4 | tr -d %)
        texte="$I_LUMI  Luminosité  $v %" ;;
esac

id=$(cat "$ID" 2>/dev/null)
notify-send -p -a osd -r "${id:-0}" -t 1200 -h "int:value:$v" "$texte" > "$ID"
