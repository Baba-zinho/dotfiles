#!/usr/bin/env bash
# ~/.config/eww/scripts/presse.sh — presse-papiers façon Windows 11 (cliphist + eww)
CACHE=~/.cache/presse-papiers
M=~/.config/eww/scripts/menus.sh
mkdir -p "$CACHE"

liste() {
    cliphist list 2>/dev/null | head -n 25 | jq -R -s -c --arg c "$CACHE" '
        split("\n") | map(select(length > 0)) | to_entries
        | map(.key as $n | .value | index("\t") as $i
              | {n: $n, id: .[:$i], texte: .[$i+1:]}
              | . + {image: (.texte | test("^\\[\\[ binary data .*(png|jpe?g|webp|bmp|gif)"))}
              | . + {chemin: (if .image then "\($c)/\(.id).img" else "" end)})' \
    | tee >(jq -r '.[] | select(.image) | .id' | while read -r id; do
              [ -s "$CACHE/$id.img" ] || printf '%s\t\n' "$id" | cliphist decode > "$CACHE/$id.img"
          done)
}

rafraichir() {
    local l n s
    l=$(liste); n=$(jq length <<<"$l"); s=$(eww get presse_sel 2>/dev/null || echo 0)
    [ "$s" -ge "$n" ] && s=$(( n > 0 ? n - 1 : 0 ))
    eww update presse_liste="$l" presse_sel="$s"
}

id_sel() { eww get presse_liste | jq -r --argjson s "$(eww get presse_sel)" '.[$s].id // empty'; }

coller() {
    "$M" fermer
    printf '%s\t\n' "$1" | cliphist decode | wl-copy
    sleep 0.15
    app=$(swaymsg -t get_tree | jq -r '.. | select(.focused? == true) | .app_id // .window_properties.class // ""' | head -n1)
    case "$app" in
        kitty|foot|*term*|*Term*|Alacritty) wtype -M ctrl -M shift v -m shift -m ctrl ;;
        *) wtype -M ctrl v -m ctrl ;;
    esac
}

case "$1" in
    liste) liste ;;
    rafraichir) rafraichir ;;
    coller) coller "$2" ;;
    suppr)
        printf '%s\t\n' "$2" | cliphist delete
        rm -f "$CACHE/$2.img"; rafraichir ;;
    vider)
        cliphist wipe; rm -rf "${CACHE:?}"/*; rafraichir ;;
    haut)
        s=$(eww get presse_sel); [ "$s" -gt 0 ] && eww update presse_sel=$(( s - 1 )) ;;
    bas)
        s=$(eww get presse_sel); n=$(eww get presse_liste | jq length)
        [ "$s" -lt $(( n - 1 )) ] && eww update presse_sel=$(( s + 1 )) ;;
    entree)
        id=$(id_sel); [ -n "$id" ] && coller "$id" ;;
    suppr_sel)
        id=$(id_sel); [ -n "$id" ] && "$0" suppr "$id" ;;
esac
