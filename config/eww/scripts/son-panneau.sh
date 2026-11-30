#!/usr/bin/env bash
# ~/.config/eww/scripts/son-panneau.sh — panneau Son (sorties / entrées)

appareils() {
    local s e
    s=$(pactl get-default-sink 2>/dev/null)
    e=$(pactl get-default-source 2>/dev/null)
    jq -n -c --arg s "$s" --arg e "$e" \
        --argjson sinks "$(pactl -f json list sinks 2>/dev/null || echo '[]')" \
        --argjson sources "$(pactl -f json list sources 2>/dev/null || echo '[]')" '
        {sorties: [$sinks[] | {nom: .name, desc: ([.description, .properties["device.description"], .properties["node.nick"], .properties["alsa.card_name"], .properties["device.product.name"], .name] | map(select(. != null and . != "" and . != "(null)")) | .[0]), actif: (.name == $s)}],
         entrees: [$sources[] | select(.name | endswith(".monitor") | not)
                   | {nom: .name, desc: ([.description, .properties["device.description"], .properties["node.nick"], .properties["alsa.card_name"], .properties["device.product.name"], .name] | map(select(. != null and . != "" and . != "(null)")) | .[0]), actif: (.name == $e)}]}'
}

fermer() {
    eww close son
    swaymsg mode default >/dev/null
}

case "$1" in
    ecouter)
        champ=${2:-sorties}
        appareils | jq -c ".$champ"
        LC_ALL=C pactl subscribe | grep --line-buffered -E "on (sink|source|server)" \
            | while read -r _; do appareils | jq -c ".$champ"; done ;;
    ouvrir)
        if eww active-windows | grep -q '^son:'; then
            fermer
        else
            eww close wifi panneau >/dev/null 2>&1
            eww update wifi_visible=false >/dev/null 2>&1
            eww open son
            swaymsg mode son >/dev/null
        fi ;;
    fermer) fermer ;;
    sortie) pactl set-default-sink "$2" ;;
    entree) pactl set-default-source "$2" ;;
esac
