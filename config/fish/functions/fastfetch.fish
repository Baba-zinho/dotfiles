# ~/.config/fish/functions/fastfetch.fish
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
