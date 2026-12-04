#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════
#  dotfiles « Feels » — installation complète en une commande
#  openSUSE Tumbleweed Slowroll · SwayFX · Waybar · kitty · wofi · Nemo
#  fish + Starship · mako · eww · palette tirée du fond d'écran
#
#  Sur une installation neuve (sans bureau), connecté en TTY :
#    curl -fsSL https://raw.githubusercontent.com/Baba-zinho/dotfiles/main/install.sh | bash
#  Une version précise (étiquette) :
#    curl -fsSL https://raw.githubusercontent.com/Baba-zinho/dotfiles/v1/install.sh | DOTFILES_REF=v1 bash
#  Ou depuis le dépôt déjà cloné :
#    cd ~/dotfiles && ./install.sh
#
#  Relançable sans risque : ce qui est déjà fait est sauté.
#  À lancer SANS sudo (il le demande lui-même quand il en a besoin).
# ═══════════════════════════════════════════════════════════════════════
set -euo pipefail

REPO_URL="${DOTFILES_REPO:-https://github.com/Baba-zinho/dotfiles.git}"
# Version à installer : main (la dernière) ou une étiquette, ex. DOTFILES_REF=v1
REF="${DOTFILES_REF:-main}"
DOTDIR="${DOTFILES_DIR:-$HOME/dotfiles}"

vert()  { printf '\033[1;32m%s\033[0m\n' "$*"; }
jaune() { printf '\033[1;33m%s\033[0m\n' "$*"; }
etape() { printf '\n\033[1;34m══ %s ══\033[0m\n' "$*"; }

# ── 0. Vérifications ────────────────────────────────────────────────────
if [ "$(id -u)" -eq 0 ]; then
    echo "✘ Ne lance pas ce script avec sudo ni en root : lance-le avec ton utilisateur."
    exit 1
fi
grep -qi opensuse /etc/os-release || { echo "✘ Ce script est prévu pour openSUSE."; exit 1; }
sudo -v

# ── 1. Récupérer le dépôt (si lancé via curl) ───────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-.}")" 2>/dev/null && pwd || echo "")"
if [ -z "$SCRIPT_DIR" ] || [ ! -d "$SCRIPT_DIR/config" ]; then
    etape "Récupération du dépôt dotfiles"
    sudo zypper --non-interactive install git
    if [ -d "$DOTDIR/.git" ]; then
        git -C "$DOTDIR" fetch --tags origin
        git -C "$DOTDIR" checkout "$REF"
        [ "$REF" = main ] && git -C "$DOTDIR" pull --ff-only
    else
        git clone --branch "$REF" "$REPO_URL" "$DOTDIR"
    fi
    exec bash "$DOTDIR/install.sh" </dev/tty
fi
DOTDIR="$SCRIPT_DIR"
cd "$DOTDIR"

# ── 2. Droits : tout ce qui est dans ~ doit t'appartenir ───────────────
etape "Droits sur ton dossier personnel"
mkdir -p "$HOME/.config" "$HOME/.local/share"
sudo chown -R "$USER:" "$HOME/.config" "$HOME/.local" "$DOTDIR"

# ── 3. Dépôts communautaires pour SwayFX + SceneFX ─────────────────────
etape "Dépôts SwayFX / SceneFX"
if grep -qi slowroll /etc/os-release; then DISTRO=openSUSE_Slowroll; else DISTRO=openSUSE_Tumbleweed; fi
ajouter_depot() {
    local alias=$1 chemin=$2
    if ! zypper lr "$alias" >/dev/null 2>&1; then
        sudo zypper --non-interactive addrepo -f \
            "https://download.opensuse.org/repositories/${chemin}/${DISTRO}/" "$alias"
    fi
}
ajouter_depot home_Chlebqowy7           "home:/Chlebqowy7"
ajouter_depot home_BRavens_Compositors  "home:/BRavens:/Compositors"
sudo zypper --non-interactive --gpg-auto-import-keys refresh

# ── 3b. Mise à jour complète du système (toujours « dup » sur Slowroll) ──
etape "Mise à jour du système"
sudo zypper --non-interactive dup --auto-agree-with-licenses \
    || jaune "⚠ Mise à jour incomplète : relance « sudo zypper dup » à la main après l'installation"

# ── 4. Paquets ──────────────────────────────────────────────────────────
etape "SwayFX 0.6"
# Le paquet SwayFX 0.6 de home:Chlebqowy7 réclame des noms de paquets d'une autre distribution
# (json-c, cairo, pango…). Un petit paquet vide « json-c-compat » les fournit : les vraies
# bibliothèques (wlroots 0.20, SceneFX 0.5…) sont tirées automatiquement par leurs fichiers .so.
if ! rpm -q json-c-compat >/dev/null 2>&1; then
    sudo zypper --non-interactive install rpm-build
    COMPAT=$(mktemp -d)
    printf '%s\n' 'Name: json-c-compat' 'Version: 2' 'Release: 0' \
        'Summary: Noms de paquets attendus par SwayFX 0.6' 'License: MIT' 'BuildArch: noarch' \
        'Provides: json-c' 'Provides: cairo' 'Provides: pango' 'Provides: pcre2' \
        'Provides: wayland' 'Provides: wlroots' '%description' \
        'Paquet vide : ces bibliotheques sont fournies sous leurs noms openSUSE.' '%files' \
        > "$COMPAT/json-c-compat.spec"
    rpmbuild -bb --define "_topdir $COMPAT" "$COMPAT/json-c-compat.spec" >/dev/null
    sudo zypper --non-interactive install --allow-unsigned-rpm "$COMPAT"/RPMS/noarch/json-c-compat-*.rpm
    rm -rf "$COMPAT"
fi
# --force-resolution : remplace le paquet « sway » s'il est installé
sudo zypper --non-interactive install --force-resolution --from home_Chlebqowy7 swayfx

etape "Paquets"
PAQUETS=(
    # Bureau
    waybar kitty wofi nemo eww mako libnotify-tools
    swaybg swayidle swaylock grim slurp swappy wl-clipboard xwayland
    brightnessctl playerctl pavucontrol polkit-gnome
    # Lumière nocturne, montage auto des clés USB, réglage des écrans à la souris
    wlsunset udiskie wdisplays
    xdg-desktop-portal-wlr xdg-desktop-portal-gtk xdg-user-dirs
    # Socle absent d'une installation minimale
    pipewire pipewire-pulseaudio wireplumber
    NetworkManager NetworkManager-connection-editor bluez blueman
    Mesa-dri
    # Pour que les applis du commerce fonctionnent : XWayland (Electron, X11), Qt en Wayland,
    # icônes de notification, disques et corbeille dans Nemo,
    # emojis, son ALSA, liens web, Flatpak, zip (SpotX…)
    xdg-utils qt6-wayland libqt5-qtwayland libayatana-appindicator3-1
    udisks2 gvfs gvfs-backends pipewire-alsa noto-coloremoji-fonts zip flatpak
    # Thème
    papirus-icon-theme adwaita-icon-theme
    # Shell
    fish starship fastfetch zoxide fzf eza bat
    # Outils pour ce script
    git gh curl unzip tar xz meson jq cliphist wtype
)
if ! sudo zypper --non-interactive install "${PAQUETS[@]}"; then
    jaune "⚠ Installation groupée refusée : on réessaie un par un"
    for p in "${PAQUETS[@]}"; do
        sudo zypper --non-interactive install "$p" >/dev/null 2>&1 \
            && echo "  ✔ $p" || jaune "  ⚠ $p introuvable — ignoré"
    done
fi

# ── 4a. Pilotes graphiques selon la carte détectée (Intel, AMD, NVIDIA) ─
# Lu dans /sys (identifiant du fabricant de chaque carte) : marche aussi sur les portables hybrides
etape "Pilotes graphiques"
GPU=""
for v in /sys/class/drm/card*/device/vendor; do
    case "$(cat "$v" 2>/dev/null)" in
        0x8086) GPU="$GPU intel" ;; 0x1002) GPU="$GPU amd" ;; 0x10de) GPU="$GPU nvidia" ;;
    esac
done
case "$GPU" in *intel*)
    sudo zypper --non-interactive install intel-media-driver libvdpau_va_gl1 >/dev/null 2>&1 || true
    vert "✔ Intel : décodage vidéo matériel (intel-media-driver)" ;;
esac
case "$GPU" in *amd*)
    sudo zypper --non-interactive install kernel-firmware-amdgpu Mesa-libva Mesa-vulkan-device-select libvulkan_radeon >/dev/null 2>&1 || true
    vert "✔ AMD : pilotes Mesa (radeonsi, RADV) et décodage vidéo" ;;
esac
case "$GPU" in *nvidia*)
    # Dépôt NVIDIA officiel d'openSUSE, puis « inr » installe le pilote adapté à la carte
    sudo zypper --non-interactive install "openSUSE-repos-${DISTRO#openSUSE_}-NVIDIA" >/dev/null 2>&1 \
        || zypper lr nvidia >/dev/null 2>&1 \
        || sudo zypper --non-interactive addrepo -f https://download.nvidia.com/opensuse/tumbleweed nvidia
    sudo zypper --non-interactive --gpg-auto-import-keys refresh >/dev/null 2>&1 || true
    sudo zypper --non-interactive install-new-recommends \
        && vert "✔ NVIDIA : pilote propriétaire installé (Sway lancé avec --unsupported-gpu)" \
        || jaune "⚠ Pilote NVIDIA non installé : lance « sudo zypper inr » à la main"
    ;;
esac
[ -n "$GPU" ] || jaune "⚠ Carte graphique non reconnue : seuls les pilotes Mesa de base sont installés"

# ── 4b. Codecs vidéo (Packman via opi) ─────────────────────────────────
# Indispensables pour les vidéos H.264 (Instagram, etc.) dans Firefox
etape "Codecs vidéo"
sudo zypper --non-interactive install opi >/dev/null 2>&1 || true
if zypper lr 2>/dev/null | grep -qi packman; then
    vert "✔ Packman déjà présent : codecs déjà installés"
elif command -v opi >/dev/null && opi -n codecs; then
    vert "✔ Codecs vidéo installés (Packman)"
else
    jaune "⚠ Codecs non installés : lance « opi codecs » à la main"
fi

# ── 5. Ce qui n'est pas dans les dépôts ────────────────────────────────
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT

etape "Police Maple Mono NF"
if ! fc-list | grep -i "Maple Mono NF" >/dev/null; then
    curl -fL -o "$TMP/maple.zip" \
        https://github.com/subframe7536/maple-font/releases/latest/download/MapleMono-NF-unhinted.zip
    mkdir -p "$HOME/.local/share/fonts/MapleMono-NF"
    unzip -oq "$TMP/maple.zip" -d "$HOME/.local/share/fonts/MapleMono-NF"
    fc-cache -f
fi
vert "✔ Maple Mono NF"

etape "Thème GTK adw-gtk3"
if [ ! -d /usr/share/themes/adw-gtk3-dark ] && [ ! -d "$HOME/.local/share/themes/adw-gtk3-dark" ]; then
    if ! sudo zypper --non-interactive install adw-gtk3 >/dev/null 2>&1; then
        url=$(curl -fsSL https://api.github.com/repos/lassekongo83/adw-gtk3/releases/latest \
              | grep -o 'https://[^"]*adw-gtk3v[^"]*\.tar\.xz' | sed -n 1p)
        mkdir -p "$HOME/.local/share/themes"
        curl -fL "$url" | tar -xJ -C "$HOME/.local/share/themes"
    fi
fi
vert "✔ adw-gtk3-dark"

etape "Icônes symboliques de Nemo (xsi-)"
if ! compgen -G '/usr/share/icons/hicolor/scalable/actions/xsi-*' >/dev/null; then
    git clone --depth 1 https://github.com/xapp-project/xapp-symbolic-icons "$TMP/xsi"
    ( cd "$TMP/xsi" && meson setup build --prefix=/usr && sudo meson install -C build )
    sudo gtk-update-icon-cache -f /usr/share/icons/hicolor
fi
vert "✔ icônes xsi"

etape "Dossiers Papirus en vert"
curl -fsSL -o "$TMP/papirus-folders" \
    https://raw.githubusercontent.com/PapirusDevelopmentTeam/papirus-folders/master/papirus-folders
chmod +x "$TMP/papirus-folders"
sudo "$TMP/papirus-folders" -C green --theme Papirus-Dark || jaune "⚠ recoloration ignorée"

etape "Curseur Bibata"
if [ ! -d "$HOME/.local/share/icons/Bibata-Modern-Classic" ]; then
    mkdir -p "$HOME/.local/share/icons"
    curl -fL https://github.com/ful1e5/Bibata_Cursor/releases/latest/download/Bibata-Modern-Classic.tar.xz \
        | tar -xJ -C "$HOME/.local/share/icons"
fi
mkdir -p "$HOME/.local/share/icons/default"
printf '[Icon Theme]\nInherits=Bibata-Modern-Classic\n' > "$HOME/.local/share/icons/default/index.theme"
vert "✔ Bibata-Modern-Classic"

# ── 5b. Firefox : préférences et extensions (firefox/policies.json) ─────
etape "Firefox"
sudo zypper --non-interactive install MozillaFirefox >/dev/null 2>&1 || true
sudo install -Dm644 "$DOTDIR/firefox/policies.json" /etc/firefox/policies/policies.json
vert "✔ Firefox configuré (vérifiable dans about:policies)"

# ── 5c. Aide-mémoires (PDF) dans Téléchargements ──────────────────────
# Raccourcis Sway (Raccourcis-Sway.pdf du dépôt) + commandes openSUSE
# (ce dernier téléchargé depuis le site de son auteur, linuxsimply.com)
etape "Aide-mémoires"
xdg-user-dirs-update >/dev/null 2>&1 || true
TELECH=$(xdg-user-dir DOWNLOAD 2>/dev/null || echo "$HOME/Téléchargements")
mkdir -p "$TELECH"
cp -f "$DOTDIR/Raccourcis-Sway.pdf" "$TELECH/" && vert "✔ Raccourcis Sway dans $TELECH"
if [ -f "$TELECH/Suse-Linux-Commands-Cheat-Sheet.pdf" ]; then
    vert "✔ Aide-mémoire déjà présent"
elif curl -fsSL -o "$TELECH/Suse-Linux-Commands-Cheat-Sheet.pdf" \
        "https://linuxsimply.com/wp-content/uploads/2023/05/Suse-Linux-Commands-Cheat-Sheet-by-Linuxsimply.pdf"; then
    vert "✔ Aide-mémoire dans $TELECH"
else
    rm -f "$TELECH/Suse-Linux-Commands-Cheat-Sheet.pdf"
    jaune "⚠ Aide-mémoire non téléchargé (pas de réseau ou lien changé)"
fi

# ── 6. Configs : un lien par élément de config/ ───────────────────────
etape "Liens des configs"
SAUVEGARDE="$HOME/.config-avant-dotfiles/$(date +%Y%m%d-%H%M%S)"
lier() {
    # lier <source dans le dépôt> <emplacement dans ~>
    local src=$1 dst=$2
    if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then return 0; fi
    if [ -e "$dst" ] || [ -L "$dst" ]; then
        mkdir -p "$SAUVEGARDE/$(dirname "${dst#"$HOME/"}")"
        mv "$dst" "$SAUVEGARDE/${dst#"$HOME/"}"
    fi
    mkdir -p "$(dirname "$dst")"
    ln -s "$src" "$dst"
    echo "  ✔ ${dst#"$HOME/"}"
}
for element in "$DOTDIR"/config/*; do
    lier "$element" "$HOME/.config/$(basename "$element")"
done
lier "$DOTDIR/wallpapers" "$HOME/.local/share/wallpapers"
if [ -d "$SAUVEGARDE" ]; then jaune "Anciennes configs mises de côté dans : $SAUVEGARDE"; fi
chmod +x "$DOTDIR"/config/sway/outils.sh

# ── 7. Réglages système et session ─────────────────────────────────────
etape "Services et session"
sudo systemctl enable --now NetworkManager >/dev/null 2>&1 || true
sudo systemctl enable bluetooth >/dev/null 2>&1 || true

# PC portable (une batterie est présente) : profils d'énergie, économie auto à 20 %
# (le passage en mode économie est fait par config/sway/outils.sh eco)
if ls /sys/class/power_supply/BAT* >/dev/null 2>&1; then
    if sudo zypper --non-interactive install power-profiles-daemon >/dev/null 2>&1; then
        sudo systemctl enable --now power-profiles-daemon >/dev/null 2>&1 || true
        vert "✔ PC portable : économie d'énergie automatique à 20 %"
    else
        jaune "⚠ power-profiles-daemon non installé : pas d'économie d'énergie automatique"
    fi
else
    vert "✔ PC fixe : pas d'économie d'énergie automatique"
fi
systemctl --user enable pipewire pipewire-pulse wireplumber >/dev/null 2>&1 || true

# Flatpak : dépôt Flathub, et applis Electron en Wayland natif (sans XWayland, texte plus net)
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo >/dev/null 2>&1 || true
flatpak override --user --socket=wayland --env=ELECTRON_OZONE_PLATFORM_HINT=auto >/dev/null 2>&1 || true

# Session Sway pour systemd : démarre graphical-session.target, dont dépend le portail
# xdg-desktop-portal (ouverture du navigateur et des fichiers depuis les applis Flatpak).
# Fichier créé ici plutôt que lié depuis le dépôt : ~/.config/systemd contient déjà d'autres réglages.
mkdir -p "$HOME/.config/systemd/user"
printf '%s\n' '[Unit]' 'Description=Session Sway (active graphical-session.target pour les portails)' \
    'BindsTo=graphical-session.target' 'Wants=graphical-session-pre.target' 'After=graphical-session-pre.target' \
    > "$HOME/.config/systemd/user/sway-session.target"
systemctl --user daemon-reload >/dev/null 2>&1 || true
mkdir -p "$HOME/Images/Captures"

# Sway démarre tout seul après connexion sur le TTY1 (bash reste le shell de connexion)
if ! grep -q "exec sway" "$HOME/.bash_profile" 2>/dev/null; then
    cat >> "$HOME/.bash_profile" <<'EOF'

# Lance Sway automatiquement en se connectant sur tty1
if [ -z "$WAYLAND_DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
    # Applis Electron (VS Code, FreeTube…) en Wayland natif quand elles le gèrent
    export ELECTRON_OZONE_PLATFORM_HINT=auto
    exec sway
fi
EOF
fi
# NVIDIA : Sway refuse de démarrer sans cette option
case "$GPU" in *nvidia*) sed -i 's/^    exec sway$/    exec sway --unsupported-gpu/' "$HOME/.bash_profile" ;; esac

# ── 8. Git : identité pour « dsave » ───────────────────────────────────
etape "Git"
git config --global user.name  >/dev/null || git config --global user.name  "Baba-zinho"
git config --global user.email >/dev/null || git config --global user.email "Baba-zinho@users.noreply.github.com"
git -C "$DOTDIR" remote set-url origin "$REPO_URL" 2>/dev/null || true
if gh auth status >/dev/null 2>&1; then
    gh auth setup-git >/dev/null 2>&1 || true
    vert "✔ GitHub déjà connecté : « dsave » est prêt"
else
    jaune "GitHub n'est pas encore connecté sur ce PC (nécessaire pour « dsave ») :"
    echo "    1. crée un jeton sur github.com/settings/tokens/new (cases repo, read:org, workflow)"
    echo "    2. echo \"ghp_TON_JETON\" | gh auth login --with-token && gh auth setup-git"
fi

# ── 9. Fin ─────────────────────────────────────────────────────────────
etape "Terminé"
vert "✔ Tout est installé."
echo "  • Redémarre (sudo reboot) puis connecte-toi sur le TTY1 : Sway se lance tout seul."
echo "  • Tes configs dans ~/.config sont des liens vers $DOTDIR/config :"
echo "    modifie-les normalement, puis « dsave » dans fish pour les envoyer sur GitHub."
