#!/usr/bin/env bash
set -- $(swaymsg -t get_tree | jq -r "def d: if (.nodes | length) == 1 then (.nodes[0] | d) else . end; [.. | select(.type? == \"workspace\") | select(any(..; .focused? == true))][0] | d | select(.layout == \"splith\" and (.nodes | length) >= 2) | \"\(.nodes[0].id) \(.nodes[0].rect.width) \(.rect.width)\"")
if [ -z "$3" ]; then notify-send -t 1500 "Meta+R" "Pas de fenêtres côte à côte"; exit 0; fi
if [ $(( $2 * 100 / $3 )) -ge 70 ]; then pct=50; else pct=75; fi
swaymsg "[con_id=$1] resize set width $pct ppt" > /dev/null
