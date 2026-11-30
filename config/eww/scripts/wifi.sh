#!/usr/bin/env bash
# ~/.config/eww/scripts/wifi.sh — panneau Wi-Fi façon macOS (nmcli + eww)

liste() {
    local connus
    connus=$(nmcli -t -f NAME connection show 2>/dev/null)
    nmcli -t --escape no -f IN-USE,SIGNAL,SECURITY,SSID device wifi list --rescan no 2>/dev/null \
    | awk -F: '{ s=$4; for (i=5; i<=NF; i++) s = s ":" $i; print $1 "\t" $2 "\t" $3 "\t" s }' \
    | jq -R -s -c --arg connus "$connus" '
        ($connus | split("\n")) as $k
        | split("\n") | map(select(length > 0) | split("\t")
            | {actif: (.[0] == "*"), signal: (.[1] | tonumber? // 0),
               secu: (.[2] != "" and .[2] != "--"), ssid: .[3]})
        | map(select(.ssid != ""))
        | group_by(.ssid) | map(max_by(.signal) + {actif: (map(.actif) | any)})
        | map(. as $r | . + {connu: ($k | any(. == $r.ssid))})
        | sort_by([(if .actif then 0 else 1 end), -.signal]) | .[:12]'
}

etat() { [ "$(nmcli radio wifi)" = "enabled" ] && echo true || echo false; }

rafraichir() { eww update wifi_liste="$(liste)" wifi_on="$(etat)"; }

case "$1" in
    liste) liste ;;
    etat)  etat ;;

    ouvrir)
        if eww active-windows | grep -q '^wifi:'; then
            eww close wifi
            swaymsg mode default >/dev/null
            eww update wifi_visible=false wifi_mdp_pour="" wifi_occupe=""
        else
            eww update wifi_visible=true wifi_mdp_pour="" wifi_occupe=""
            eww open wifi
            swaymsg mode wifi >/dev/null
            rafraichir
            ( nmcli device wifi rescan >/dev/null 2>&1; sleep 2; rafraichir ) &
        fi ;;

    basculer)
        if [ "$(etat)" = true ]; then eww update wifi_on=false; nmcli radio wifi off; else eww update wifi_on=true; nmcli radio wifi on; fi
        sleep 1; rafraichir ;;

    connecter)
        ssid=$2 secu=$3 connu=$4
        eww update wifi_mdp_pour="" wifi_occupe="$ssid"
        if [ "$connu" = true ] && nmcli connection up id "$ssid" >/dev/null 2>&1; then
            notify-send -a Wi-Fi "Wi-Fi" "Connecté à $ssid"
        elif [ "$secu" = true ]; then
            eww update wifi_mdp_pour="$ssid"
        elif nmcli device wifi connect "$ssid" >/dev/null 2>&1; then
            notify-send -a Wi-Fi "Wi-Fi" "Connecté à $ssid"
        else
            notify-send -a Wi-Fi -u critical "Wi-Fi" "Impossible de se connecter à $ssid"
        fi
        eww update wifi_occupe=""; rafraichir ;;

    connecter_mdp)
        ssid=$(eww get wifi_mdp_pour)
        [ -z "$ssid" ] && exit 0
        eww update wifi_occupe="$ssid"
        if nmcli device wifi connect "$ssid" password "$2" >/dev/null 2>&1; then
            eww update wifi_mdp_pour=""
            notify-send -a Wi-Fi "Wi-Fi" "Connecté à $ssid"
        else
            nmcli connection delete id "$ssid" >/dev/null 2>&1
            notify-send -a Wi-Fi -u critical "Wi-Fi" "Mot de passe incorrect pour $ssid"
        fi
        eww update wifi_occupe=""; rafraichir ;;
    fermer)
        eww close wifi; eww update wifi_visible=false wifi_mdp_pour="" wifi_occupe=""
        swaymsg mode default >/dev/null ;;
esac
