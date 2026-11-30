#!/usr/bin/env bash
# À chaque changement de fenêtre active : Firefox opaque s'il est actif, translucide (flou) sinon.
swaymsg -t subscribe -m "[\"window\"]" | jq --unbuffered -r "select(.change == \"focus\") | .change" | while read -r _; do
    swaymsg "[app_id=firefox] opacity 0.88; [app_id=firefox con_id=__focused__] opacity 1" > /dev/null 2>&1
done
