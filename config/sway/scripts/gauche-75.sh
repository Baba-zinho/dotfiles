#!/usr/bin/env bash
ws=$(swaymsg -t get_workspaces | jq -r ".[] | select(.focused) | .name")
set -- $(swaymsg -t get_tree | jq -r --arg ws "$ws" ".. | select(.type? == \"workspace\" and .name == \$ws and .layout == \"splith\" and (.nodes | length) >= 2) | \"\(.nodes[0].id) \(.nodes[0].rect.width) \(.rect.width)\"")
[ -n "$3" ] || exit 0
if [ $(( $2 * 100 / $3 )) -ge 70 ]; then pct=50; else pct=75; fi
swaymsg "[con_id=$1] resize set width $pct ppt" > /dev/null
