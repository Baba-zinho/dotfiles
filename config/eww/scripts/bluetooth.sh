#!/usr/bin/env bash
# ~/.config/eww/scripts/bluetooth.sh — panneau Bluetooth (lecture via D-Bus, rapide)

objets() {
    busctl --system --json=short call org.bluez / \
        org.freedesktop.DBus.ObjectManager GetManagedObjects 2>/dev/null || echo '{"data":[{}]}'
}

adaptateur() {
    objets | jq -r '.data[0] | to_entries[] | select(.value["org.bluez.Adapter1"]) | .key' | head -n1
}

etat() {
    objets | jq -r '[.data[0][] | .["org.bluez.Adapter1"] // empty | .Powered.data] | .[0] // false'
}

liste() {
    objets | jq -c '
        [.data[0][] | .["org.bluez.Device1"] // empty | select(.Name)
         | {mac: .Address.data, nom: (.Alias.data // .Name.data),
            connecte: (.Connected.data // false), appaire: (.Paired.data // false),
            type: (.Icon.data // "")}]
        | sort_by([(if .connecte then 0 elif .appaire then 1 else 2 end), .nom]) | .[:12]'
}

rafraichir() { eww update bt_liste="$(liste)" bt_on="$(etat)"; }

case "$1" in
    liste) liste ;;
    etat)  etat ;;
    basculer)
        a=$(adaptateur)
        if [ "$(etat)" = true ]; then
            eww update bt_on=false
            busctl --system set-property org.bluez "$a" org.bluez.Adapter1 Powered b false
        else
            eww update bt_on=true
            rfkill unblock bluetooth 2>/dev/null
            busctl --system set-property org.bluez "$a" org.bluez.Adapter1 Powered b true
            ( bluetoothctl --timeout 20 scan on >/dev/null 2>&1 & )
        fi
        rafraichir ;;
    clic)
        mac=$2
        eww update bt_occupe="$mac"
        appareil=$(liste | jq -c --arg m "$mac" '.[] | select(.mac == $m)')
        nom=$(jq -r '.nom' <<<"$appareil")
        if [ "$(jq -r '.connecte' <<<"$appareil")" = true ]; then
            bluetoothctl disconnect "$mac" >/dev/null 2>&1 \
                && notify-send -a Bluetooth "Bluetooth" "$nom déconnecté"
        else
            if [ "$(jq -r '.appaire' <<<"$appareil")" != true ]; then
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
