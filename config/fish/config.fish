# ~/.config/fish/config.fish  —  fish · palette « Feels »

if status is-interactive
    # Pas de message d'accueil
    set -g fish_greeting

    # ── Prompt ──
    starship init fish | source

    # ── Outils (activés seulement s'ils sont installés) ──
    # zoxide : « z proj » saute vers le dossier le plus fréquent contenant « proj »
    type -q zoxide; and zoxide init fish | source

    # fzf : Ctrl+R historique, Ctrl+T fichiers, Alt+C dossiers
    if type -q fzf
        fzf --fish | source
        set -gx FZF_DEFAULT_OPTS "\
--height=40% --layout=reverse --border=rounded --info=inline \
--color=bg+:#242424,bg:-1,fg:#b4b4b4,fg+:#e6e6e6,hl:#ececec,hl+:#ececec \
--color=border:#3a3a3a,prompt:#ececec,pointer:#d4d4d4,marker:#c4c4c4 \
--color=info:#707070,spinner:#8a8a8a,header:#9a9a9a"
    end

    # eza : ls moderne avec icônes (utilise les couleurs du terminal → palette Feels)
    if type -q eza
        alias ls 'eza --icons --group-directories-first'
        alias ll 'eza -l --icons --group-directories-first --git'
        alias la 'eza -la --icons --group-directories-first --git'
        alias lt 'eza --tree --level=2 --icons'
    end

    # bat : cat avec coloration ; le thème « ansi » reprend les couleurs du terminal
    if type -q bat
        set -gx BAT_THEME ansi
        alias cat 'bat --paging=never --style=plain'
    end

    # ── Abréviations (tapées puis développées à l'espace : tu vois la vraie commande) ──
    # Sur Tumbleweed/Slowroll, on met à jour avec « dup », jamais « up »
    abbr -a maj  'sudo zypper ref && sudo zypper dup'
    abbr -a zin  'sudo zypper in'
    abbr -a zrm  'sudo zypper rm'
    abbr -a zse  'zypper se'
    abbr -a zinfo 'zypper info'

    abbr -a g    git
    abbr -a gs   'git status'
    abbr -a ga   'git add'
    abbr -a gc   'git commit -m'
    abbr -a gp   'git push'
    abbr -a gl   'git log --oneline --graph --decorate -15'

    abbr -a rsway 'swaymsg reload'

    # Dotfiles : aller dans le dépôt / tout sauvegarder sur GitHub
    abbr -a dots  'cd ~/dotfiles'
    function dsave; git -C ~/dotfiles add -A; and git -C ~/dotfiles commit -m "maj config"; and git -C ~/dotfiles push; end

    abbr -a ..   'cd ..'
    abbr -a ...  'cd ../..'
end

# Variables d'environnement (valables aussi en mode non interactif)
set -gx EDITOR nano
fish_add_path -g ~/.local/bin
# openSUSE définit une fenêtre de mot de passe graphique qui plante sous Sway : git demande dans le terminal
set -e SSH_ASKPASS

# ── Couleurs de la coloration syntaxique ──
# Coloration syntaxique de fish — palette « Feels » (mêmes hex que sway/config)
# En "set -g" (et non -U) : tout vit dans ce fichier, donc versionnable avec tes dotfiles.

set -g fish_color_normal          e6e6e6
set -g fish_color_command         ececec            # commande valide → accent
set -g fish_color_error           cfcfcf            # commande inconnue
set -g fish_color_keyword         c4c4c4            # if, for, function…
set -g fish_color_param           b4b4b4
set -g fish_color_option          c8c8c8            # --options
set -g fish_color_quote           dedede            # "chaînes"
set -g fish_color_redirection     8a8a8a            # > | <
set -g fish_color_operator        8a8a8a            # * ~ $
set -g fish_color_end             d4d4d4            # ; && ||
set -g fish_color_escape          c4c4c4            # \n \t
set -g fish_color_comment         707070 --italics
set -g fish_color_autosuggestion  707070            # suggestion grisée
set -g fish_color_valid_path      --underline
set -g fish_color_cancel          cfcfcf
set -g fish_color_cwd             9a9a9a
set -g fish_color_user            ececec
set -g fish_color_host            9a9a9a
set -g fish_color_selection       --background=333333
set -g fish_color_search_match    --background=242424
set -g fish_color_history_current --bold

# Menu de complétion (Tab)
set -g fish_pager_color_prefix              ececec --bold --underline
set -g fish_pager_color_completion          e6e6e6
set -g fish_pager_color_description         707070 --italics
set -g fish_pager_color_progress            0a0a0a --background=ececec
set -g fish_pager_color_selected_background --background=242424

# ── fastfetch ──
# Choisit la disposition selon la taille du terminal :
# large → logo à gauche ; étroit mais haut → logo au-dessus ; petit → sans logo
function fastfetch --description "fastfetch adapté à la taille du terminal"
    if test $COLUMNS -ge 100 -a $LINES -ge 26
        command fastfetch $argv
    else if test $COLUMNS -ge 52 -a $LINES -ge 44
        command fastfetch --logo-position top $argv
    else
        command fastfetch --logo none $argv
    end
end
