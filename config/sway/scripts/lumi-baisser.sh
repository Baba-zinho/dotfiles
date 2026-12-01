#!/usr/bin/env bash
# ~/.config/sway/scripts/lumi-baisser.sh — baisse la luminosité de 10 %
# sans jamais descendre sous 5 % (à 0 l'écran s'éteint)
p=$(brightnessctl -m | cut -d, -f4 | tr -d %)
if [ "${p:-0}" -gt 15 ]; then
    brightnessctl -q set 10%-
else
    brightnessctl -q set 5%
fi
