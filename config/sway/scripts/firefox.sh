#!/usr/bin/env bash
# Meta+B : va sur le Firefox du bureau actuel, sinon ouvre une nouvelle fenêtre ici.
id=$(swaymsg -t get_tree | jq -r "[.. | select(.type? == \"workspace\") | select(any(..; .focused? == true)) | .. | select(.app_id? == \"firefox\") | .id][0] // empty")
if [ -n "$id" ]; then swaymsg "[con_id=$id] focus" > /dev/null; else exec firefox --new-window; fi
