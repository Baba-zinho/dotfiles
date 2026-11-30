#!/usr/bin/env bash
# ~/.config/eww/scripts/bluetooth.sh — panneau Bluetooth (bluetoothctl + eww)

etat() { bluetoothctl show 2>/dev/null | grep -q "Powered: yes" && echo true || echo false; }

liste() {
    bluetoothctl devices 2>/dev/null | while read -r _ mac nom; do
        [ -z "$mac" ] && continue
        [ "$nom" = "${mac//:/-}" ] && continue
        info=$(bluetoothctl info "$mac" 2>/dev/null)
        co=$(grep -q "Connected: yes" <<<"$info" && echo true || echo false)
        ap=$(grep -q "Paired: yes" <<<"$info" && echo true || echo false)
        ic=$(sed -n 's/^\s*Icon: //p' <<<"$info")
        printf '%s\t%s\t%s\t%s\t%s\n' "$mac" "$nom" "$co" "$ap" "$ic"
    done | jq -R -s -c '
        split("\n") | map(select(length > 0) | split("\t")
          | {mac: .[0], nom: .[1], connecte: (.[2] == "true"), appaire: (.[3] == "true"), type: .[4]})
        | sort_by([(if .connecte then 0 elif .appaire then 1 else 2 end), .nom]) | .[:12]'
}

rafraichir() { eww update bt_liste="$(liste)" bt_on="$(etat)"; }

fermer() {
    eww close bluetooth
    eww update bt_visible=false bt_occupe=""
    swaymsg mode default >/dev/null
    bluetoothctl scan off >/dev/null 2>&1
}

case "$1" in
    liste) liste ;;
    etat)  etat ;;
    ouvrir)
        if eww active-windows | grep -q '^bluetooth:'; then
            fermer
        else
            eww close wifi son panneau >/dev/null 2>&1
            eww update wifi_visible=false bt_visible=true bt_occupe="" >/dev/null 2>&1
            eww open bluetooth
            swaymsg mode bluetooth >/dev/null
            rafraichir
            ( bluetoothctl --timeout 20 scan on >/dev/null 2>&1 ) &
        fi ;;
    fermer) fermer ;;
    basculer)
        if [ "$(etat)" = true ]; then
            bluetoothctl power off >/dev/null
        else
            rfkill unblock bluetooth 2>/dev/null
            bluetoothctl power on >/dev/null
            ( bluetoothctl --timeout 20 scan on >/dev/null 2>&1 ) &
        fi
        sleep 1; rafraichir ;;
    clic)
        mac=$2
        info=$(bluetoothctl info "$mac" 2>/dev/null)
        nom=$(sed -n 's/^\s*Name: //p' <<<"$info")
        eww update bt_occupe="$mac"
        if grep -q "Connected: yes" <<<"$info"; then
            bluetoothctl disconnect "$mac" >/dev/null 2>&1 \
                && notify-send -a Bluetooth "Bluetooth" "$nom déconnecté"
        else
            if ! grep -q "Paired: yes" <<<"$info"; then
                bluetoothctl --timeout 20 pair "$mac" >/dev/null 2>&1
                bluetoothctl trust "$mac" >/dev/null 2>&1
            fi
            if bluetoothctl connect "$mac" >/dev/null 2>&1; then
                notify-send -a Bluetooth "Bluetooth" "Connecté à $nom"
            else
                notify-send -a Bluetooth -u critical "Bluetooth" "Impossible de se connecter à $nom"
            fi
        fi
        eww update bt_occupe=""; rafraichir ;;
esac
