#!/usr/bin/env bash
# ~/.config/sway/scripts/capture.sh — captures d'écran (dossier ~/Images/Captures)
# capture.sh ecran : tout l'écran → fichier + presse-papiers
# capture.sh zone  : sélection d'une zone → ouverte dans swappy pour annoter (Échap = annuler)
case "$1" in
    ecran)
        mkdir -p ~/Images/Captures
        grim - | tee ~/Images/Captures/ecran_"$(date +%Y-%m-%d_%H-%M-%S)".png | wl-copy ;;
    zone)
        zone=$(slurp -b 0e172699 -c 4cc274ff -w 2) || exit 0
        grim -g "$zone" - | swappy -f - ;;
esac
