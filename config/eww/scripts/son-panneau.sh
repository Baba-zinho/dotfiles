#!/usr/bin/env bash
# ~/.config/eww/scripts/son-panneau.sh — panneau Son (sorties / entrées)
#   ecouter sorties|entrees   liste JSON, renvoyée à chaque changement (pactl subscribe)
#   sortie NOM | entree NOM   choisir l'appareil par défaut
# L'ouverture et la fermeture du menu sont gérées par menus.sh.

appareils() {
    local s e
    s=$(pactl get-default-sink 2>/dev/null)
    e=$(pactl get-default-source 2>/dev/null)
    jq -n -c --arg s "$s" --arg e "$e" \
        --argjson sinks "$(pactl -f json list sinks 2>/dev/null || echo '[]')" \
        --argjson sources "$(pactl -f json list sources 2>/dev/null || echo '[]')" '
        # premier nom utilisable : PipeWire renvoie parfois « (null) » comme description
        def nom_lisible: [.description, .properties["device.description"], .properties["node.nick"],
                          .properties["alsa.card_name"], .properties["device.product.name"], .name]
                         | map(select(. != null and . != "" and . != "(null)")) | .[0];
        {sorties: [$sinks[] | {nom: .name, desc: nom_lisible, actif: (.name == $s)}],
         entrees: [$sources[] | select(.name | endswith(".monitor") | not)
                   | {nom: .name, desc: nom_lisible, actif: (.name == $e)}]}'
}

case "$1" in
    ecouter)
        champ=${2:-sorties}
        appareils | jq -c ".$champ"
        LC_ALL=C pactl subscribe | grep --line-buffered -E "on (sink|source|server)" \
            | while read -r _; do appareils | jq -c ".$champ"; done ;;
    sortie) pactl set-default-sink "$2" ;;
    entree) pactl set-default-source "$2" ;;
esac
