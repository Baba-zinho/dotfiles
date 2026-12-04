# dotfiles « Feels »

SwayFX · Waybar · kitty · wofi · Nemo · fish + Starship · mako · eww · fastfetch, sur openSUSE Tumbleweed **Slowroll**.
Palette tirée du fond d'écran : bleu nuit `#0e1726`, vert grenouille `#4cc274`, bleu `#7393ea`, orange `#e8894f`.

## Installer sur un PC neuf

1. Installer openSUSE **Slowroll** sans environnement de bureau (Btrfs + snapshots par défaut).
   En dual boot avec Windows, prévoir une partition EFI d'au moins 1 Go.
2. Se connecter sur l'écran texte, puis :

```bash
curl -fsSL https://raw.githubusercontent.com/Baba-zinho/dotfiles/main/install.sh | bash
```

3. `sudo reboot`, se reconnecter sur le TTY1 : Sway démarre tout seul.

Pour installer une version figée plutôt que la dernière (ici la **v1**) :

```bash
curl -fsSL https://raw.githubusercontent.com/Baba-zinho/dotfiles/v1/install.sh | DOTFILES_REF=v1 bash
```

Le script ne pose pas de question à part ton mot de passe, et on peut le relancer sans risque.
Les anciens fichiers de config éventuels sont mis de côté dans `~/.config-avant-dotfiles/`.

## Ce que fait `install.sh`

- ajoute les dépôts `home:Chlebqowy7` (SwayFX 0.6) et `home:BRavens:Compositors` (SceneFX), puis met tout le système à jour (`zypper dup`) ;
- installe SwayFX 0.6 (animations), avec un petit paquet vide `json-c-compat` qui corrige les noms de dépendances de ce paquet ;
- installe XWayland et ce qu'il faut pour que les applis fonctionnent (Qt en Wayland,
  disques dans Nemo, emojis, Flatpak avec Flathub…), les applis, le son PipeWire, NetworkManager, le Bluetooth, les pilotes graphiques (Intel, AMD ou NVIDIA détectés automatiquement), fish, Starship… ;
- sur un PC portable, installe `power-profiles-daemon` : mode économie d'énergie automatique à 20 % de batterie, mode normal dès que le chargeur est rebranché ;
- installe opi et les codecs vidéo de Packman (vidéos H.264 dans Firefox, Instagram…) ;
- télécharge ce qui n'est pas dans les dépôts : police Maple Mono NF, thème adw-gtk3, icônes xsi de Nemo, curseur Bibata, dossiers Papirus verts ;
- met dans Téléchargements deux aide-mémoires PDF : les raccourcis Sway (`Raccourcis-Sway.pdf` du dépôt) et les commandes openSUSE (de linuxsimply.com) ;
- configure Firefox (`firefox/policies.json`) : Bitwarden et uBlock Origin, restauration des onglets, Startpage, densité compacte, onglets verticaux ;
- relie chaque élément de `config/` dans `~/.config` (liens symboliques) ;
- active les services, le démarrage automatique de Sway sur le TTY1 et l'identité Git.

Après l'installation, pour pouvoir utiliser `dsave` sur ce PC, connecte-le une fois à GitHub
avec un jeton (`github.com/settings/tokens/new`, cases repo, read:org, workflow) :

```bash
echo "ghp_TON_JETON" | gh auth login --with-token && gh auth setup-git
```

## Organisation

Tout est dans **`config/`**, rangé exactement comme `~/.config` :

```
dotfiles/
├── install.sh      installe tout (une commande)
├── config/         sway  waybar  kitty  wofi  swappy  mako  eww  fish
│                   fastfetch  gtk-3.0  gtk-4.0  xdg-desktop-portal  starship.toml
├── firefox/        policies.json (préférences et extensions de Firefox)
├── wallpapers/     feels.png
└── Raccourcis-Sway.pdf   aide-mémoire des raccourcis (copié dans Téléchargements)
```

Le moins de fichiers possible :

- `config/sway/config` : toute la config Sway (palette, effets, raccourcis, modes, démarrage, thème) ;
- `config/sway/outils.sh` : tous les petits scripts (menus, barre masquée, bulles son/luminosité,
  captures, économie d'énergie…), appelés par `outils.sh <commande>` ;
- `config/eww/eww.yuck` et `eww.scss` : le panneau et tous les menus ;
- `config/fish/config.fish` : tout le shell (abréviations, couleurs, fastfetch).

Les autres fichiers restent séparés parce que leur programme l'exige (Waybar, wofi, kitty, mako…).

## Modifier et sauvegarder

Les fichiers de `~/.config` **sont** ceux du dépôt (liens) : modifie-les normalement, puis dans fish :

- `dsave` : enregistre et envoie tout sur GitHub ;
- `dots` : va dans `~/dotfiles` ;
- `fastfetch` : infos système avec le logo Pepe (s'adapte à la taille du terminal).

Pour changer une couleur partout, modifie le même code hex dans `sway/config`, `waybar/style.css`,
`wofi/style.css`, `kitty.conf`, `mako/config`, `gtk-3.0/gtk.css`, `eww.scss`, `fish/config.fish` et `starship.toml`.

## Raccourcis

| Raccourci | Action |
| --- | --- |
| Meta+Entrée | Terminal |
| Meta+D | Lanceur (Échap, clic ailleurs ou Meta+D pour fermer) |
| Haut de l'écran (souris) | Afficher la barre (elle se cache dès que la souris la quitte) |
| Meta+B | Nouvelle fenêtre Firefox |
| (automatique) | Lumière nocturne de 20 h 30 à 7 h 30 · clés USB montées et ouvertes dans Nemo · alertes batterie à 10 % et 5 % · écran rabattu avec un écran externe : l'écran du portable s'éteint · Fenêtres inactives translucides et floutées, fenêtre active opaque · kitty, Nemo, pavucontrol, Bluetooth, réseau et swappy : seul le fond est translucide, en permanence · une nouvelle fenêtre ne prend pas le focus, il reste sous la souris |
| Meta+E | Fichiers (Nemo) |
| Meta (appuyer puis relâcher seul) | Panneau : heure, calendrier, jauges, son, luminosité, musique, alimentation |
| Touches son / luminosité | Son par 5 %, luminosité par 10 %, avec une petite bulle (son ≤ 100 %, luminosité ≥ 5 %), même menu ouvert |
| Touches lecture / suivant / précédent | Contrôlent le lecteur actif (Spotify, Firefox, FreeTube…) |
| 3 doigts gauche / droite | Bureau suivant / précédent (pavé tactile) |
| Meta+V | Presse-papiers (↑↓ choisir · Entrée coller · Suppr effacer · épingler) |
| Meta+Espace | Changer la disposition du clavier (fr ↔ us) |
| Meta+Q | Fermer la fenêtre |
| Meta+F | Plein écran |
| Meta+Maj+Espace | Flottante / rangée |
| Meta+Maj+C | Recharger la config |
| Meta+Maj+E | Quitter Sway (fenêtre de confirmation au centre : Entrée confirme, Échap annule) |
| Meta+Échap | Verrouiller l'écran (automatique après 5 min, sauf vidéo en plein écran ; veille après 15 min sur batterie) |
| Meta+H/J/K/L ou flèches | Changer de fenêtre (+Maj : déplacer) |
| Meta+A | Conteneur parent |
| Meta+R | Fenêtre de gauche à 65 % (rappuyer : retour à sa largeur d'avant) |
| Meta+M | Échanger deux fenêtres (choisir la cible, Entrée ; Échap annule) |
| Meta+1…0 | Bureau 1 à 10 (+Maj : y envoyer la fenêtre) · dans la barre : un point par bureau, l'actif s'étire en pilule |
| Meta+Maj+S ou Impr | Capture d'une zone à annoter (un clic = tout l'écran) · Impr deux fois : tout l'écran, copié et enregistré directement |
| Meta+N / Meta+Maj+N | Fermer la dernière / toutes les notifications |
| Meta + clic gauche / droit | Déplacer (aperçu bleu de l'emplacement) / redimensionner à la souris |

**Menus de la barre** : clic sur l'icône Bluetooth, Wi-Fi ou Son, ou sur le logo rond à droite de la batterie (panneau).
Le Bluetooth reste dans l'état choisi dans son menu (allumé ou coupé), même après un redémarrage.
Un seul menu à la fois ; Échap ou un clic sur une fenêtre le ferme. Clic droit sur le Wi-Fi :
réglages réseau complets · clic droit sur le Son : couper le son.

## Versions

- **v1** : première version complète (barre masquée, menus eww, presse-papiers, bulles son/luminosité, Firefox, fastfetch).
- **v2** : SwayFX 0.6 avec animations, bureaux en points, fenêtres inactives translucides (fond seul pour kitty et
  les applis GTK), économie d'énergie à 20 % sur portable, Meta+R qui mémorise la largeur, aide-mémoire PDF des
  raccourcis, et le moins de fichiers possible (une config Sway, un script `outils.sh`, un eww, un fish).
- **v3** : fenêtre de confirmation au centre de l'écran (déconnexion, redémarrage, extinction), Bluetooth qui garde
  son état au redémarrage, petites corrections.

Revenir à une version sur ce PC : `git -C ~/dotfiles checkout v2 -- .` (ou `v1`, `v3`) puis `dsave`.

## Mettre à jour le système

Toujours `sudo zypper dup` (abréviation `maj` dans fish), jamais `zypper up`.
