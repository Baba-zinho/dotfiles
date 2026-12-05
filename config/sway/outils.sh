#!/usr/bin/env bash
# ~/.config/sway/outils.sh — tous les petits scripts du setup, réunis dans un seul fichier
# Usage : outils.sh <commande> [arguments]
#
#   Sway / Waybar                              Menus eww
#   barre   montrer|cacher   barre masquée     menus     ouvrir <nom>|fermer  (un menu à la fois)
#   osd     son+|son-|muet|lumi+|lumi-         wifi      liste|etat|basculer|connecter…
#   capture                                    bluetooth liste|etat|basculer|clic <mac>|restaurer
#   gauche  gauche à 65 % / largeur d'avant    son       ecouter sorties|entrees · sortie|entree <nom>
#   eco     économie 20 %, alertes, veille     presse    presse-papiers (coller, épingler…)
#   flou    fenêtres inactives translucides    volume · lumi · musique : données en direct du panneau
#   clavier bulle au changement fr/us          usb       ouvre dans Nemo chaque clé USB montée
#   couvercle ferme|ouvert   écran du portable éteint si écran externe
#   confirmer demander <icône> <texte> <commande> | oui | non   fenêtre de confirmation au centre
#
# Chaque commande tourne dans son propre sous-shell : ses variables et fonctions restent locales.
OUTILS=~/.config/sway/outils.sh
# Fenêtres eww qui comptent comme des menus (un seul ouvert à la fois)
MENUS='wifi|son|bluetooth|panneau|presse|confirmer'

# ════════ menus — gestion des menus eww et du lanceur wofi (un seul ouvert à la fois) ════════
cmd_menus() (
    # Un seul appel à la fois : deux appuis rapprochés (Meta+V Meta+V…) ne se marchent plus dessus
    # (eww open, wofi et les tâches en arrière-plan reçoivent « 9>&- » pour ne pas garder le verrou)
    exec 9>"${XDG_RUNTIME_DIR:-/tmp}/outils-menus.lock"
    flock -w 2 9
    ouverts=$(eww active-windows 2>/dev/null | cut -d: -f1 | grep -xE "$MENUS" | tr '\n' ' ')

    # Écart entre le bord droit de l'écran et celui du menu (340 px) pour le centrer sous son icône.
    # Largeurs des modules de droite de Waybar (bordure comprise), de droite à gauche, espacés de 6 px,
    # après la marge de 10 px : logo 34, batterie 82, luminosité 82, son 82, Wi-Fi 46, Bluetooth 60
    # (mêmes valeurs que les min-width de waybar/style.css). Batterie et luminosité absentes sur PC fixe.
    position() {
        local x=10 m w
        for m in pepe batterie lumi son wifi bluetooth; do
            case $m in
                pepe) w=34 ;;
                batterie) compgen -G '/sys/class/power_supply/BAT*' >/dev/null || continue; w=82 ;;
                lumi) compgen -G '/sys/class/backlight/*' >/dev/null || continue; w=82 ;;
                son) w=82 ;; wifi) w=46 ;; bluetooth) w=60 ;;
            esac
            if [ "$m" = "$1" ]; then x=$(( x + w / 2 - 170 )); echo $(( x < 6 ? 6 : x )); return; fi
            x=$(( x + w + 6 ))
        done
    }

    fermer_tout() {
        pkill -x wofi
        # Ferme tous les menus, même ceux qu'eww croit déjà fermés : sinon l'un d'eux peut rester affiché
        for w in ${MENUS//|/ }; do eww close "$w" >/dev/null 2>&1; done
        swaymsg mode default >/dev/null
        ( eww update wifi_visible=false wifi_mdp_pour="" wifi_occupe="" bt_visible=false bt_occupe=""
          bluetoothctl scan off ) >/dev/null 2>&1 9>&- &
    }

    case "$1" in
        ouvrir)
            nom=$2
            if [ "$nom" = lanceur ]; then
                if pkill -x wofi; then fermer_tout; exit 0; fi
                eww close $ouverts >/dev/null 2>&1
                swaymsg mode menu >/dev/null
                flock -u 9   # wofi reste ouvert : libère le verrou pour qu'un autre raccourci puisse le fermer
                wofi --show drun 9>&-
                eww active-windows 2>/dev/null | grep -qE "^($MENUS):" || swaymsg mode default >/dev/null
                exit 0
            fi
            case " $ouverts " in *" $nom "*) fermer_tout; exit 0 ;; esac
            [ -n "$ouverts" ] && eww close $ouverts >/dev/null 2>&1
            [ "$nom" = presse ] && eww update presse_sel=0 presse_liste="$("$OUTILS" presse liste)"
            case "$nom" in
                wifi|son|bluetooth) eww open "$nom" --pos "$(position "$nom")x52" 9>&- ;;
                *) eww open "$nom" 9>&- ;;
            esac
            pkill -x wofi
            # Mode réglé tout de suite (pas en arrière-plan) : Échap et le clic ailleurs marchent à coup sûr
            if [ "$nom" = presse ]; then swaymsg mode presse >/dev/null
            else swaymsg mode menu >/dev/null
            fi
            case "$nom" in
                wifi)
                    ( eww update wifi_visible=true wifi_mdp_pour="" wifi_occupe=""
                      eww update wifi_liste="$("$OUTILS" wifi liste)" wifi_on="$("$OUTILS" wifi etat)"
                      nmcli device wifi rescan; sleep 2
                      eww update wifi_liste="$("$OUTILS" wifi liste)" ) >/dev/null 2>&1 9>&- & ;;
                bluetooth)
                    ( eww update bt_visible=true bt_occupe=""
                      eww update bt_liste="$("$OUTILS" bluetooth liste)" bt_on="$("$OUTILS" bluetooth etat)"
                      bluetoothctl --timeout 20 scan on ) >/dev/null 2>&1 9>&- & ;;
            esac ;;
        fermer)
            fermer_tout ;;
    esac
)

# ════════ wifi — panneau Wi-Fi façon macOS (nmcli + eww) ════════
cmd_wifi() (
    #   liste | etat | basculer | connecter SSID SECU CONNU | connecter_mdp MOTDEPASSE
    # L'ouverture et la fermeture du menu sont gérées par « outils.sh menus ».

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

        basculer)
            # l'interrupteur bascule à l'écran tout de suite, la commande suit
            if [ "$(etat)" = true ]; then
                eww update wifi_on=false; nmcli radio wifi off
            else
                eww update wifi_on=true; nmcli radio wifi on
            fi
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
    esac
)

# ════════ bluetooth — panneau Bluetooth (lecture via D-Bus, rapide) ════════
cmd_bluetooth() (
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

    # Dernier état choisi dans le menu (on / off), remis à chaque ouverture de session
    MEMOIRE="$HOME/.local/state/bluetooth-etat"
    memoriser() { mkdir -p "${MEMOIRE%/*}"; echo "$1" > "$MEMOIRE"; }

    case "$1" in
        liste) liste ;;
        etat)  etat ;;
        basculer)
            a=$(adaptateur)
            if [ "$(etat)" = true ]; then
                eww update bt_on=false
                busctl --system set-property org.bluez "$a" org.bluez.Adapter1 Powered b false
                # Blocage rfkill + choix mémorisé : remis par « restaurer » à l'ouverture de session
                # (sinon BlueZ rallume le Bluetooth tout seul au démarrage)
                rfkill block bluetooth 2>/dev/null
                memoriser off
            else
                eww update bt_on=true
                rfkill unblock bluetooth 2>/dev/null
                busctl --system set-property org.bluez "$a" org.bluez.Adapter1 Powered b true
                ( bluetoothctl --timeout 20 scan on >/dev/null 2>&1 & )
                memoriser on
            fi
            rafraichir ;;
        restaurer)
            # Au démarrage de Sway : remet le Bluetooth dans l'état choisi la dernière fois
            # (BlueZ l'allume sinon tout seul au démarrage)
            [ -r "$MEMOIRE" ] || exit 0
            for _ in $(seq 15); do a=$(adaptateur); [ -n "$a" ] && break; sleep 1; done
            [ -n "$a" ] || exit 0
            if [ "$(cat "$MEMOIRE")" = off ]; then
                busctl --system set-property org.bluez "$a" org.bluez.Adapter1 Powered b false
                rfkill block bluetooth 2>/dev/null
            else
                rfkill unblock bluetooth 2>/dev/null
                busctl --system set-property org.bluez "$a" org.bluez.Adapter1 Powered b true
            fi ;;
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
)

# ════════ son — panneau Son (sorties / entrées) ════════
cmd_son() (
    #   ecouter sorties|entrees   liste JSON, renvoyée à chaque changement (pactl subscribe)
    #   sortie NOM | entree NOM   choisir l'appareil par défaut
    # L'ouverture et la fermeture du menu sont gérées par « outils.sh menus ».

    appareils() {
        local s e
        s=$(pactl get-default-sink 2>/dev/null)
        e=$(pactl get-default-source 2>/dev/null)
        jq -n -c --arg s "$s" --arg e "$e" \
            --argjson sinks "$(pactl -f json list sinks 2>/dev/null || echo '[]')" \
            --argjson sources "$(pactl -f json list sources 2>/dev/null || echo '[]')" '
            # premier nom utilisable : PipeWire renvoie parfois « (null) » comme description
            def nom_lisible: [.description, .properties["device.description"], .properties["node.nick"],
                              .properties["alsa.card_name"], .properties["device.product.name"], .name]
                             | map(select(. != null and . != "" and . != "(null)")) | .[0];
            {sorties: [$sinks[] | {nom: .name, desc: nom_lisible, actif: (.name == $s)}],
             entrees: [$sources[] | select(.name | endswith(".monitor") | not)
                       | {nom: .name, desc: nom_lisible, actif: (.name == $e)}]}'
    }

    case "$1" in
        ecouter)
            champ=${2:-sorties}
            appareils | jq -c ".$champ"
            LC_ALL=C pactl subscribe | grep --line-buffered -E "on (sink|source|server)" \
                | while read -r _; do appareils | jq -c ".$champ"; done ;;
        sortie) pactl set-default-sink "$2" ;;
        entree) pactl set-default-source "$2" ;;
    esac
)

# ════════ presse — presse-papiers façon Windows 11 (cliphist + eww) ════════
cmd_presse() (
    # Les éléments épinglés sont rangés à part (ID « pXXXX ») : « Tout effacer » et Suppr ne les touchent pas.
    CACHE=~/.cache/presse-papiers
    P=~/.local/share/presse-papiers/epingles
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
        "$OUTILS" menus fermer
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
)

# ════════ volume — niveau du son, pour le panneau eww ════════
cmd_volume() (
    # Envoie {"niveau":42,"muet":false} à chaque changement de son (instantané, sans sondage)
    emit() {
        v=$(LC_ALL=C pactl get-sink-volume @DEFAULT_SINK@ 2>/dev/null | grep -o '[0-9]*%' | head -n1 | tr -d '%')
        m=$(LC_ALL=C pactl get-sink-mute @DEFAULT_SINK@ 2>/dev/null | grep -q yes && echo true || echo false)
        printf '{"niveau":%s,"muet":%s}\n' "${v:-0}" "$m"
    }
    emit
    LC_ALL=C pactl subscribe | grep --line-buffered -E "'change' on (sink|server)" | while read -r _; do emit; done
)

# ════════ lumi — luminosité, pour le panneau eww ════════
cmd_lumi() (
    # Envoie le pourcentage de luminosité dès qu'il change.
    # Tout en commandes internes de bash (aucun programme lancé) : relevé toutes les 0,05 s sans coût.
    dev=$(ls -d /sys/class/backlight/* 2>/dev/null | head -n1)
    [ -z "$dev" ] && { echo 0; exec sleep infinity; }
    read -r max < "$dev/max_brightness"
    exec {pause}<> <(:)
    prev=""
    while :; do
        read -r b < "$dev/brightness"
        v=$(( (b * 100 + max / 2) / max ))
        [[ $v != "$prev" ]] && { echo "$v"; prev=$v; }
        read -rt 0.05 -u "$pause" || true
    done
)

# ════════ musique — lecteur en cours, pour le panneau eww ════════
cmd_musique() (
    # Suit le lecteur en cours (playerctl) et sort une ligne JSON à chaque changement :
    #   {"statut":"Playing","artiste":"…","titre":"…"}
    # Les guillemets et antislashs des titres sont échappés pour garder un JSON valide.

    esc() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }

    vide='{"statut":"","artiste":"","titre":""}'
    echo "$vide"

    playerctl --follow metadata --format $'{{status}}\t{{artist}}\t{{title}}' 2>/dev/null |
    while IFS=$'\t' read -r statut artiste titre; do
        if [ -z "$titre" ]; then
            echo "$vide"
        else
            printf '{"statut":"%s","artiste":"%s","titre":"%s"}\n' \
                "$(esc "$statut")" "$(esc "$artiste")" "$(esc "$titre")"
        fi
    done
)

# ════════ barre — barre Waybar masquée façon Windows ════════
cmd_barre() (
    # montrer : affiche la barre et la bande « sortie » juste en dessous
    # cacher  : la souris a quitté la barre → on la cache tout de suite,
    #           ou dès la fermeture du menu (Wi-Fi, Son, panneau…) ou du lanceur s'il y en a un d'ouvert
    ATTENTE="/tmp/barre-attente-$USER"

    arreter_attente() {
        [ -f "$ATTENTE" ] && kill "$(cat "$ATTENTE")" 2>/dev/null
        rm -f "$ATTENTE"
    }

    menu_ouvert() {
        eww active-windows 2>/dev/null | grep -qE "^($MENUS):" \
            || pgrep -x wofi >/dev/null
    }

    case "$1" in
        montrer)
            arreter_attente
            swaymsg bar hidden_state show >/dev/null
            eww open sortie >/dev/null 2>&1 ;;
        cacher)
            arreter_attente
            eww close sortie >/dev/null 2>&1
            if menu_ouvert; then
                ( while menu_ouvert; do sleep 0.5; done
                  swaymsg bar hidden_state hide >/dev/null
                  rm -f "$ATTENTE" ) &
                echo $! > "$ATTENTE"
            else
                swaymsg bar hidden_state hide >/dev/null
            fi ;;
    esac
)

# ════════ osd — touches son / luminosité + petite notification avec le pourcentage ════════
cmd_osd() (
    # osd son+ | son- | muet | lumi+ | lumi-
    # Son : pas de 5 %, plafonné à 100 % · Luminosité : pas de 10 %, jamais sous 5 % (à 0 l'écran s'éteint)
    # La luminosité est lue directement dans /sys (aucun programme en plus) pour suivre une touche maintenue
    ID="/tmp/osd-id-$USER"
    I_SON=$(printf '\xf3\xb0\x95\xbe')
    I_MUET=$(printf '\xf3\xb0\x9d\x9f')
    I_LUMI=$(printf '\xf3\xb0\x83\xa0')

    case "$1" in
        son+)  wpctl set-mute @DEFAULT_AUDIO_SINK@ 0
               wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+ ;;
        son-)  wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- ;;
        muet)  wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle ;;
        lumi+|lumi-)
               for dev in /sys/class/backlight/*; do break; done
               [ -r "$dev/max_brightness" ] || exit 0   # pas d'écran réglable (PC fixe)
               read -r max < "$dev/max_brightness"; read -r cur < "$dev/brightness"
               v=$(( (cur * 100 + max / 2) / max ))
               if [ "$1" = lumi+ ]; then v=$(( (v + 10) / 10 * 10 )); (( v > 100 )) && v=100
               else v=$(( (v - 1) / 10 * 10 )); (( v < 5 )) && v=5; fi
               brightnessctl -q set "$v%" ;;
        *)     exit 1 ;;
    esac

    case "$1" in
        son*|muet)
            etat=$(wpctl get-volume @DEFAULT_AUDIO_SINK@)
            v=$(awk '{printf "%d", $2 * 100 + 0.5}' <<< "$etat")
            if [[ $etat == *MUTED* ]]; then texte="$I_MUET  Son coupé"; v=0
            else texte="$I_SON  Son  $v %"; fi ;;
        lumi*)
            texte="$I_LUMI  Luminosité  $v %" ;;
    esac

    # Bulle envoyée en arrière-plan : la touche suivante n'attend pas
    id=$(cat "$ID" 2>/dev/null)
    ( notify-send -p -a osd -r "${id:-0}" -t 1200 -h "int:value:$v" "$texte" > "$ID" ) &
)

# ════════ capture — captures d'écran (dossier ~/Images/Captures) ════════
cmd_capture() (
    # Sélection d'une zone à la souris, ou un clic sur un écran pour le prendre en entier (-o),
    # puis ouverture dans swappy pour annoter, copier ou enregistrer (Échap = annuler).
    # Deuxième appui pendant la sélection : tout l'écran, directement en fichier + presse-papiers.
    if pkill -x slurp; then
        while pgrep -x slurp >/dev/null; do sleep 0.05; done
        sleep 0.15   # le voile de sélection doit avoir disparu de l'écran
        mkdir -p ~/Images/Captures
        f=~/Images/Captures/ecran_"$(date +%Y-%m-%d_%H-%M-%S)".png
        grim - | tee "$f" | wl-copy
        notify-send -a capture -i "$f" "Capture de l'écran" "Copiée et enregistrée dans Images/Captures"
        exit 0
    fi
    zone=$(slurp -o -b 0e172699 -c 4cc274ff -w 2) || exit 0
    grim -g "$zone" - | swappy -f -
)

# ════════ gauche — Meta+R : fenêtre de gauche à 65 % ════════
cmd_gauche() (
    # Meta+R : la fenêtre de gauche passe à 65 % de la largeur ;
    # rappuyer la remet exactement à la largeur qu'elle avait avant (mémorisée dans /tmp).
    # Descend dans les conteneurs à un seul enfant pour trouver les fenêtres côte à côte.
    set -- $(swaymsg -t get_tree | jq -r "def d: if (.nodes | length) == 1 then (.nodes[0] | d) else . end; [.. | select(.type? == \"workspace\") | select(any(..; .focused? == true))][0] | d | select(.layout == \"splith\" and (.nodes | length) >= 2) | \"\(.nodes[0].id) \(.nodes[0].rect.width) \(.rect.width)\"")
    if [ -z "$3" ]; then notify-send -t 1500 "Meta+R" "Pas de fenêtres côte à côte"; exit 0; fi
    memoire="/tmp/meta-r-$USER"
    if read -r id_avant largeur_avant 2>/dev/null < "$memoire" \
       && [ "$id_avant" = "$1" ] && [ $(( $2 * 100 / $3 )) -ge 60 ]; then
        swaymsg "[con_id=$1] resize set width $largeur_avant px" > /dev/null
        rm -f "$memoire"
    else
        echo "$1 $2" > "$memoire"
        swaymsg "[con_id=$1] resize set width 65 ppt" > /dev/null
    fi
)

# ════════ eco — économie d'énergie automatique (PC portables) ════════
cmd_eco() (
    # eco        : sur batterie à 20 % ou moins → profil « power-saver » (si power-profiles-daemon) ;
    #              alertes à 10 % puis 5 % (urgente) ; chargeur rebranché → « balanced »
    # eco veille : mise en veille si le portable est sur batterie (appelé par swayidle après 15 min)
    # Ne fait rien sur un PC fixe (pas de batterie)
    SEUIL=20

    for bat in /sys/class/power_supply/BAT*; do break; done
    [ -r "$bat/capacity" ] || exit 0

    if [ "$1" = veille ]; then
        read -r etat < "$bat/status"
        [ "$etat" = Discharging ] && systemctl suspend
        exit 0
    fi

    ppd=0; command -v powerprofilesctl >/dev/null && ppd=1
    eco=0 alerte=100
    while true; do
        read -r niveau < "$bat/capacity"
        read -r etat   < "$bat/status"
        if [ "$etat" = Discharging ]; then
            if [ "$niveau" -le "$SEUIL" ] && [ "$eco" = 0 ] && [ "$ppd" = 1 ] && powerprofilesctl set power-saver; then
                notify-send -i battery-caution "Économie d'énergie" "Batterie à $niveau % : mode économie activé"
                eco=1
            fi
            if [ "$niveau" -le 5 ] && [ "$alerte" -gt 5 ]; then
                notify-send -u critical -i battery-empty "Batterie presque vide" "$niveau % : branche le chargeur, le PC va bientôt s'éteindre"
                alerte=5
            elif [ "$niveau" -le 10 ] && [ "$alerte" -gt 10 ]; then
                notify-send -i battery-low "Batterie faible" "$niveau % restants : pense à brancher le chargeur"
                alerte=10
            fi
        else
            alerte=100
            if [ "$eco" = 1 ]; then
                powerprofilesctl set balanced
                notify-send -i battery-good "Économie d'énergie" "Chargeur branché : mode normal rétabli"
                eco=0
            fi
        fi
        sleep 60
    done
)

# ════════ couvercle — écran du portable rabattu (bindswitch lid:on / lid:off) ════════
cmd_couvercle() (
    # ferme  : éteint l'écran du portable seulement si un autre écran est allumé
    # ouvert : le rallume
    sorties=$(swaymsg -t get_outputs -r)
    interne=$(jq -r '[.[] | select(.name | test("^(eDP|LVDS|DSI)"))][0].name // empty' <<< "$sorties")
    [ -n "$interne" ] || exit 0
    case "$1" in
        ferme)
            autres=$(jq --arg i "$interne" '[.[] | select(.name != $i and .active)] | length' <<< "$sorties")
            [ "$autres" -gt 0 ] && swaymsg output "$interne" disable ;;
        ouvert)
            swaymsg output "$interne" enable ;;
    esac
)

# ════════ usb — ouvre dans Nemo chaque clé USB ou disque monté (par udiskie) ════════
cmd_usb() (
    dossier=/run/media/$USER
    avant=$(ls -1 "$dossier" 2>/dev/null)
    while sleep 2; do
        apres=$(ls -1 "$dossier" 2>/dev/null)
        comm -13 <(sort <<< "$avant") <(sort <<< "$apres") | while IFS= read -r nom; do
            [ -n "$nom" ] && nemo "$dossier/$nom" >/dev/null 2>&1 &
        done
        avant=$apres
    done
)

# ════════ flou — fenêtres inactives translucides (flou SwayFX derrière) ════════
cmd_flou() (
    # Fenêtre active opaque. Recalculé à chaque changement de fenêtre active.
    # Exceptions : applis dont seul le fond est translucide (kitty, et les applis GTK via gtk-3.0/gtk.css)
    OPACITE=0.88
    EXCEPTIONS='^(kitty|nemo|org.pulseaudio.pavucontrol|pavucontrol|blueman-manager|nm-connection-editor|swappy)$'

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
)

# ════════ clavier — bulle au changement de disposition ════════
cmd_clavier() (
    # Affiche une petite notification à chaque changement de disposition du clavier.
    icone=$(printf '\xf3\xb0\x8c\x8c')
    prev=""
    swaymsg -t subscribe -m '["input"]' \
    | jq --unbuffered -r 'select(.change == "xkb_layout") | .input.xkb_active_layout_name // empty' \
    | while read -r nom; do
        [ "$nom" = "$prev" ] && continue
        prev=$nom
        case "$nom" in
            French*)          fr="Français" ;;
            "English (US)"*)  fr="Anglais (US)" ;;
            *)                fr="$nom" ;;
        esac
        id=$(notify-send -p -a clavier -r "${id:-0}" -t 1200 "$icone  $fr")
    done
)

# ════════ confirmer — fenêtre de confirmation au centre de l'écran (remplace swaynag) ════════
cmd_confirmer() (
    # demander : affiche l'action et attend · oui : la lance · non : annule
    # Clavier : Entrée = confirmer, Échap = annuler (mode Sway « confirmer »)
    case "$1" in
        demander)
            "$OUTILS" menus fermer
            eww update confirmer_icone="$2" confirmer_texte="$3" confirmer_cmd="$4"
            eww open confirmer
            swaymsg mode confirmer >/dev/null ;;
        oui)
            cmd=$(eww get confirmer_cmd)
            eww close confirmer
            swaymsg mode default >/dev/null
            [ -n "$cmd" ] && sh -c "$cmd" ;;
        non)
            eww close confirmer
            swaymsg mode default >/dev/null ;;
    esac
)

# ════════ Aiguillage ════════
commande="$1"; shift
case "$commande" in
    menus|wifi|bluetooth|son|presse|volume|lumi|musique|barre|osd|capture|gauche|eco|flou|clavier|confirmer|couvercle|usb) "cmd_$commande" "$@" ;;
    *) echo "Usage : $0 <commande> [arguments] — voir l'en-tête de ce fichier" >&2; exit 1 ;;
esac
