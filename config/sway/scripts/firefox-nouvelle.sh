#!/usr/bin/env bash
# Nouvelle fenêtre Firefox : Bitwarden détaché → flottant et centré ; sinon → tout à gauche
sleep 0.2
read -r id flottant titre < <(swaymsg -t get_tree | jq -r "[.. | select(.app_id? == \"firefox\")] | max_by(.id) | \"\(.id) \(.type) \(.name)\"")
[ -n "$id" ] || exit 0
case "$titre" in
    *Bitwarden*) swaymsg "[con_id=$id] floating enable, resize set 420 640, move position center" > /dev/null ;;
    *) [ "$flottant" = con ] && swaymsg "[con_id=$id] move left, move left, move left" > /dev/null ;;
esac
