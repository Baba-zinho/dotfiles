#!/usr/bin/env bash
# ~/.config/sway/scripts/flou-inactif.sh — fenêtres inactives translucides (flou SwayFX derrière),
# fenêtre active opaque. Recalculé à chaque changement de fenêtre active.
# Exceptions : applis qui gèrent déjà leur propre transparence (kitty : fond seul translucide)
OPACITE=0.88
EXCEPTIONS='^(kitty)$'

appliquer() {
    local cmd
    cmd=$(swaymsg -t get_tree | jq -r --arg ex "$EXCEPTIONS" --arg op "$OPACITE" '
        [.. | select(.pid? and (.type == "con" or .type == "floating_con"))
            | select((.app_id // .window_properties.class // "") | test($ex) | not)
            | "[con_id=\(.id)] opacity \(if .focused then 1 else $op end)"]
        | join("; ")')
    [ -n "$cmd" ] && swaymsg "$cmd" >/dev/null 2>&1
}

appliquer
swaymsg -t subscribe -m '["window"]' \
    | jq --unbuffered -r 'select(.change == "focus" or .change == "new") | .change' \
    | while read -r _; do appliquer; done
