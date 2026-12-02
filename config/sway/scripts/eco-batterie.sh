#!/usr/bin/env bash
# ~/.config/sway/scripts/eco-batterie.sh — économie d'énergie automatique (PC portables)
# Sur batterie à 20 % ou moins → profil « power-saver » ; chargeur rebranché → « balanced »
# Ne fait rien sur un PC fixe (pas de batterie) ou sans power-profiles-daemon
SEUIL=20

for bat in /sys/class/power_supply/BAT*; do break; done
[ -r "$bat/capacity" ] || exit 0
command -v powerprofilesctl >/dev/null || exit 0

eco=0
while true; do
    read -r niveau < "$bat/capacity"
    read -r etat   < "$bat/status"
    if [ "$etat" = Discharging ] && [ "$niveau" -le "$SEUIL" ]; then
        if [ "$eco" = 0 ] && powerprofilesctl set power-saver; then
            notify-send -i battery-caution "Économie d'énergie" "Batterie à $niveau % : mode économie activé"
            eco=1
        fi
    elif [ "$eco" = 1 ] && [ "$etat" != Discharging ]; then
        powerprofilesctl set balanced
        notify-send -i battery-good "Économie d'énergie" "Chargeur branché : mode normal rétabli"
        eco=0
    fi
    sleep 60
done
