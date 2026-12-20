# FUNCIONES DE LA TERMINAL. Idea: cada atajo enseña el comando real que lanza (línea "$ ..."),
# para ir aprendiéndolo. `chuleta` los lista todos. Los programas opcionales (fzf, zoxide, eza,
# bat, fd) se usan solo si están instalados; sin ellos todo lo demás funciona igual.

# ---- Moverse por carpetas ----
setopt AUTO_CD                                    # escribir solo el nombre de la carpeta entra en ella
setopt AUTO_PUSHD PUSHD_IGNORE_DUPS PUSHD_SILENT  # cd recuerda por dónde pasaste: `d` y luego `1`, `2`...
DIRSTACKSIZE=12
d() { dirs -v | head -10 }
for _i in {1..9}; do alias "$_i"="cd +$_i"; done; unset _i
alias ..='cd ..' ...='cd ../..' ....='cd ../../..'
alias -- -='cd -'
mkcd() { mkdir -p -- "$1" && cd -- "$1" }
# Al entrar en una carpeta enseña lo que hay, si no es enorme
_ver_al_entrar() {
    [[ -o interactive && $ZSH_SUBSHELL -eq 0 ]] || return
    local -a x; x=(*(N)); (( $#x == 0 )) && return
    if (( $#x <= 60 )); then eval "${aliases[ls]:-ls}"; else print -P "%F{12}$#x cosas aquí%f (ls para verlas)"; fi
}
autoload -Uz add-zsh-hook; add-zsh-hook chpwd _ver_al_entrar

# ---- Teclas para editar la línea ----
autoload -Uz edit-command-line; zle -N edit-command-line
bindkey '^X^E' edit-command-line                  # Ctrl+X Ctrl+E: escribir el comando en el editor
bindkey '^H' backward-kill-word                   # Ctrl+Retroceso: borra una palabra
bindkey '^[[3;5~' kill-word                       # Ctrl+Supr: borra la siguiente
bindkey '^Z' undo
WORDCHARS=${WORDCHARS//[\/.=-]}                   # las rutas se borran carpeta a carpeta
_poner_sudo() {                                   # Esc Esc: pone o quita sudo (o recupera el último)
    [[ -z $BUFFER ]] && zle up-history
    if [[ $BUFFER == sudo\ * ]]; then BUFFER=${BUFFER#sudo }; else BUFFER="sudo $BUFFER"; fi
    zle end-of-line
}
zle -N _poner_sudo; bindkey '\e\e' _poner_sudo
(( $+commands[vim] )) && export EDITOR=${EDITOR:-vim} VISUAL=${VISUAL:-vim}

# ---- Descargas con un pez que come burbujas (pez.py): solo cambia el dibujo de la barra ----
# Sin él: `command sudo pacman ...` o `export SIN_PEZ=1`
_pez_py=${${(%):-%x}:A:h}/pez.py
_con_pez() { if [[ -t 0 && -t 1 && -z $SIN_PEZ ]] && (( $+commands[python3] )); then python3 -I $_pez_py "$@"; else command "$@"; fi }
sudo() { if [[ $1 == pacman && $2 == -[SUR]* ]]; then _con_pez sudo "$@"; else command sudo "$@"; fi }
yay()  { if (( $# == 0 )) || [[ $1 == -[SUR]* && $1 != -S[si]* ]]; then _con_pez yay "$@"; else command yay "$@"; fi }

# ---- Música en la terminal: pecera musical, o barras con la tecla b (agua.py). El cava normal: `command cava` ----
_agua_py=${${(%):-%x}:A:h}/agua.py
cava() { if (( $# == 0 )) && [[ -t 0 && -t 1 ]] && (( $+commands[python3] )); then python3 -I $_agua_py; else command cava "$@"; fi }

# ---- Enseñar y ejecutar ----
_paso() { print -P -- "\n%F{14}$1%f"; shift; print -P -- "%F{8}\$%f %F{10}${(j: :)${(q-)@}}%f"; "$@" }

# ---- Equipo ----
actualizar() {                                    # repos, AUR y flatpak; después, lo que convenga revisar
    if (( $+commands[yay] )); then _paso "Programas (Arch y AUR)" yay -Syu || return; else _paso "Programas" sudo pacman -Syu || return; fi
    (( $+commands[flatpak] )) && _paso "Flatpak" flatpak update
    revisar
}
revisar() {                                       # solo mira, no cambia nada
    local r=0; print -P -- "\n%F{14}Revisión%f"
    if [[ ! -d /usr/lib/modules/$(uname -r) ]]; then print -P "%F{11}●%f El núcleo se actualizó: conviene reiniciar  %F{8}\$ uname -r%f"; r=1; fi
    local -a x
    x=(${(f)"$(pacman -Qtdq 2>/dev/null)"}); (( $#x )) && { print -P "%F{11}●%f $#x paquetes que ya nadie necesita  %F{8}\$ pacman -Qtd%f"; r=1 }
    x=(/etc/**/*.pac(new|save)(N)); (( $#x )) && { print -P "%F{11}●%f $#x configuraciones nuevas por comparar  %F{8}\$ ls /etc/**/*.pacnew%f"; r=1 }
    x=(${(f)"$(systemctl --failed --plain --no-legend 2>/dev/null)"}); (( $#x )) && { print -P "%F{9}●%f $#x servicios fallaron  %F{8}\$ systemctl --failed%f"; r=1 }
    x=($(df -P / | tail -1)); (( ${x[5]%\%} >= 90 )) && { print -P "%F{9}●%f Disco al ${x[5]}%  %F{8}\$ df -h /%f"; r=1 }
    (( r )) || print -P "%F{10}●%f Todo en orden"
}
_puedo_salir() {                                  # cortar una actualización a medias puede romper el arranque
    [[ -e ${PACMAN_LOCK:-/var/lib/pacman/db.lck} ]] || return 0
    print -P "%F{9}●%f Pacman está trabajando (o se cortó). Espera a que acabe.  %F{8}\$ pgrep -a pacman%f"; return 1
}
apagar()    { _puedo_salir && _paso "Apagando" systemctl poweroff }
reiniciar() { _puedo_salir && _paso "Reiniciando" systemctl reboot }
fallos()    { _paso "Errores desde que encendiste" journalctl -b -p 3 --no-pager -n ${1:-25} }
puertos()   { _paso "Programas que escuchan en la red" ss -tulpn }
pesado()    { local d=${1:-.}; print -P -- "%F{8}\$%f %F{10}du -xh -d1 $d | sort -rh | head -15%f"; du -xh -d1 -- $d 2>/dev/null | sort -rh | head -15 }
dequien()   { local p=${commands[$1]:-$1}; _paso "¿De qué paquete es?" pacman -Qo -- $p }
tirar()     { _paso "A la papelera" gio trash -- "$@" }       # como rm, pero se puede recuperar
extraer()   { _paso "Extrayendo" bsdtar -xvf "$1" }
# Si un programa no existe, dice qué paquete lo trae (necesita una vez: sudo pacman -Fy)
command_not_found_handler() {
    print -P -- "%F{9}$1%f: no existe ese comando" >&2
    local -a x; x=(${(f)"$(pacman -Fq -- /usr/bin/$1 2>/dev/null)"})
    (( $#x )) && print -P -- "  Lo trae: %F{14}${(j:, :)x}%f   %F{8}\$ sudo pacman -S ${x[1]#*/}%f" >&2
    local -a bd; bd=(/var/lib/pacman/sync/*.files(N)); (( $#bd )) || print -P -- "  Para que te diga qué paquete lo trae, una vez: %F{8}\$ sudo pacman -Fy%f" >&2
    return 127
}

# ---- Git: los de siempre, cortos ----
alias gs='git status -sb' ga='git add' gc='git commit -m' gd='git diff' gds='git diff --staged'
alias gl="git log --graph --date=relative --format='%C(yellow)%h%Creset %s %C(cyan)%ad%Creset %C(green)%d%Creset' -20"

# ---- Programas opcionales ----
if (( $+commands[eza] )); then
    alias ls='eza --icons --group-directories-first' ll='eza -la --icons --git --group-directories-first' arbol='eza --tree --level=2 --icons'
else
    alias arbol='find . -maxdepth 2 -not -path "./.git*"'
fi
if (( $+commands[bat] )); then
    export BAT_THEME=ansi; alias cat='bat --paging=never --style=plain'
    (( $+commands[man] )) && export MANPAGER="sh -c 'col -bx | bat -l man -p'" MANROFFOPT=-c
fi
if (( $+commands[fzf] )); then
    export FZF_DEFAULT_OPTS="--height=55% --layout=reverse --border=rounded --info=inline-right --prompt='❯ ' --pointer='●' --marker='✓' --color=bg+:#0a5585,fg:#dff4fa,fg+:#ffffff,hl:#b6f04a,hl+:#b6f04a,border:#19c9dc,prompt:#5df0ff,pointer:#b6f04a,marker:#b6f04a,info:#7ba7b3,spinner:#5df0ff,header:#a9dbe6"
    (( $+commands[fd] )) && export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git' FZF_CTRL_T_COMMAND='fd --hidden --exclude .git' FZF_ALT_C_COMMAND='fd --type d --hidden --exclude .git'
    (( $+commands[bat] )) && export FZF_CTRL_T_OPTS="--preview 'bat --color=always --style=numbers --line-range=:200 {} 2>/dev/null || ls {}'"
    export FZF_ALT_C_OPTS="--preview 'ls --color=always {}'"
    source <(fzf --zsh)                           # Ctrl+R historial, Ctrl+T archivos, Alt+C carpetas
    # Buscar un paquete viendo su ficha e instalarlo (Tab marca varios)
    instalar() {
        local -a p; p=(${(f)"$(pacman -Slq | fzf -m --query="$*" --preview 'pacman -Si {}' --header 'Tab marca, Enter instala, Esc sale')"})
        (( $#p )) && _paso "Instalando" sudo pacman -S -- $p
    }
    desinstalar() {
        local -a p; p=(${(f)"$(pacman -Qeq | fzf -m --query="$*" --preview 'pacman -Qi {}' --header 'Tab marca, Enter quita, Esc sale')"})
        (( $#p )) && _paso "Quitando (y lo que solo usaba él)" sudo pacman -Rns -- $p
    }
fi
(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"     # z trozo: salta a la carpeta que más usas; zi: elegir

# ---- Chuleta: lista de comandos por temas; el elegido queda escrito, sin ejecutarse ----
_chuleta_txt=${${(%):-%x}:A:h}/chuleta.txt
chuleta() {
    setopt LOCAL_OPTIONS EXTENDED_GLOB
    local -a l; l=(${(f)"$(grep -v -E '^(#|$)' $_chuleta_txt)"})
    if (( $+commands[fzf] )); then
        local s; s=$(for x in $l; do local p=("${(@s:|:)x}"); printf '\e[36m%-11s\e[0m \e[1;92m%-34s\e[0m %s\n' ${${p[1]}%% #} "${${p[2]## #}%% #}" "${p[3]## #}"; done | fzf --ansi --query="$*" --header 'Enter: lo deja escrito para que lo edites') || return
        s=${s[13,-1]}; s=${s[1,34]}; print -z -- "${s%% #} "
    else
        local tema= x; for x in $l; do local p=("${(@s:|:)x}"); local t=${p[1]%% #} c=${${p[2]## #}%% #} e=${p[3]## #}
            [[ -n $1 && ${(L)x} != *${(L)1}* ]] && continue
            [[ $t != $tema ]] && { print -P -- "\n%F{14}%B$t%b%f"; tema=$t }
            print -r -- "  "$'\e[92m'"${(r:34:)c}"$'\e[0m'" $e"; done; print
    fi
}
