#!/usr/bin/env bash
# ~/.config/eww/scripts/presse.sh — presse-papiers façon Windows 11 (cliphist + eww)
# Les éléments épinglés sont rangés à part (ID « pXXXX ») : « Tout effacer » et Suppr ne les touchent pas.
CACHE=~/.cache/presse-papiers
P=~/.local/share/presse-papiers/epingles
M=~/.config/eww/scripts/menus.sh
mkdir -p "$CACHE" "$P"

epingles() {
    for f in $(ls -r "$P"/*.apercu 2>/dev/null); do
        ts=$(basename "$f" .apercu)
        printf 'p%s\t%s\n' "$ts" "$(cat "$f")"
    done
}

liste() {
    { epingles; cliphist list 2>/dev/null | head -n 25; } | jq -R -s -c --arg c "$CACHE" --arg p "$P" '
        split("\n") | map(select(length > 0) | index("\t") as $i
            | {id: .[:$i], texte: .[$i+1:]} | . + {epingle: (.id | startswith("p"))})
        | (map(select(.epingle) | .texte)) as $ep
        | map(select(.epingle or (.texte as $t | $ep | index([$t]) | not)))
        | .[:25] | to_entries | map(.key as $n | .value + {n: $n})
        | map(. + {apercu: (.texte | (if length > 120 then .[:120] + "…" else . end) | [range(0; length; 40) as $i | .[$i:$i+40]] | join([10] | implode))})
        | map(. + {image: (.texte | test("^\\[\\[ binary data .*(png|jpe?g|webp|bmp|gif)"))})
        | map(. + {chemin: (if .image | not then ""
                            elif .epingle then "\($p)/\(.id[1:]).donnees"
                            else "\($c)/\(.id).img" end)})' \
    | tee >(jq -r '.[] | select(.image and (.epingle | not)) | .id' | while read -r id; do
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

contenu() {
    case "$1" in
        p*) cat "$P/${1#p}.donnees" ;;
        *)  printf '%s\t\n' "$1" | cliphist decode ;;
    esac
}

coller() {
    "$M" fermer
    contenu "$1" | wl-copy
    sleep 0.15
    app=$(swaymsg -t get_tree | jq -r '.. | select(.focused? == true) | .app_id // .window_properties.class // ""' | head -n1)
    case "$app" in
        kitty|foot|*term*|*Term*|Alacritty) wtype -M ctrl -M shift v -m shift -m ctrl ;;
        *) wtype -M ctrl v -m ctrl ;;
    esac
}

epingle() {
    case "$1" in
        p*) cliphist store < "$P/${1#p}.donnees"
            rm -f "$P/${1#p}".* ;;
        *)  ts=$(date +%s%N)
            cliphist list | grep -m1 "^$1"$'\t' | cut -f2- > "$P/$ts.apercu"
            printf '%s\t\n' "$1" | cliphist decode > "$P/$ts.donnees"
            printf '%s\t\n' "$1" | cliphist delete
            rm -f "$CACHE/$1.img" ;;
    esac
    rafraichir
}

suppr() {
    case "$1" in
        p*) notify-send -a presse -t 2000 "Presse-papiers" "Élément épinglé : désépingle-le d'abord" ;;
        *)  printf '%s\t\n' "$1" | cliphist delete
            rm -f "$CACHE/$1.img"; rafraichir ;;
    esac
}

case "$1" in
    liste) liste ;;
    rafraichir) rafraichir ;;
    coller) coller "$2" ;;
    suppr) suppr "$2" ;;
    epingle) epingle "$2" ;;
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
        id=$(id_sel); [ -n "$id" ] && suppr "$id" ;;
esac
