# BIENVENIDA: Fede en píxeles (fede.ans, lo crea crear-fede.py) saluda y da los datos del equipo.
# Sale al abrir una terminal, solo si cabe; no en terminales dentro de otra ni por SSH.
# Todo se lee de /proc y /sys: no lanza fastfetch ni otros programas, para abrir al instante.
# Verla otra vez: `fede`. No verla: `export SIN_FEDE=1` antes de cargar .zshrc.
fede() {
    emulate -L zsh
    local dir=${${functions_source[fede]:-$HOME/True-Frutiger-Glass/zsh/x}:A:h}
    local -a dibujo; dibujo=("${(@f)$(<$dir/fede.ans)}")
    local c=$'\e[38;2;93;240;255m' l=$'\e[38;2;182;240;74m' g=$'\e[38;2;123;167;179m' w=$'\e[38;2;233;251;255m' r=$'\e[38;2;255;125;142m' z=$'\e[0m'

    zmodload -F zsh/datetime b:strftime p:EPOCHSECONDS
    local hora saludo; strftime -s hora %H $EPOCHSECONDS
    if (( 10#$hora < 6 || 10#$hora >= 19 )); then saludo="Buenas noches"; elif (( 10#$hora < 12 )); then saludo="Buenos días"; else saludo="Buenas tardes"; fi
    local frase="$saludo, $USER"

    # barra de 8 casillas: <porcentaje>; en rojo a partir de <aviso>
    barra() { local n=$(( ($1 * 8 + 50) / 100 )) col=$c; (( $1 >= $2 )) && col=$r; (( n > 8 )) && n=8
        REPLY="$col${(l:n::▰:)}$g${(l:8-n::▱:)}$z" }

    local -A m; local k v _; while read -r k v _; do m[${k%:}]=$v; done < /proc/meminfo
    local usada=$(( m[MemTotal] - m[MemAvailable] )) memoria disco bateria
    barra $(( usada * 100 / m[MemTotal] )) 90; local -F 1 a=$(( usada / 1048576. )) b=$(( m[MemTotal] / 1048576. ))
    memoria="$REPLY $w${a/./,}$g/${b/./,} GB$z"
    local libre uso; df -P -k $HOME | { read -r; read -r _ _ _ libre uso _ }; barra ${uso%\%} 90; disco="$REPLY $w$(( libre / 1048576 ))$g GB libres$z"
    local -a bat; bat=(/sys/class/power_supply/BAT*(N))
    if (( $#bat )); then
        local carga=$(<$bat[1]/capacity) est=$(<$bat[1]/status) n; n=$(( (carga * 8 + 50) / 100 ))
        local col=$l; (( carga <= 20 )) && col=$r
        bateria="$col${(l:n::▰:)}$g${(l:8-n::▱:)}$z $w$carga$g %$z"; [[ $est == Charging ]] && bateria+="$g cargando$z"
    fi
    local s tiempo; read -r s _ < /proc/uptime; s=${s%%.*}; tiempo="$(( s / 3600 )) h $(( s % 3600 / 60 )) min"
    local -a paq; paq=(/var/lib/pacman/local/*(N/))

    local raya=${(l:$(( $#frase + 2 ))::─:)}
    local -a info; info=(
        "$c ╭$raya╮$z" "$c◀│$g ${(r:$#frase:):-Fede dice:} $c│$z" "$c │$w $frase $c│$z" "$c ╰$raya╯$z"
        "$c 󰣇 $g Sistema   ${w}Arch Linux$z"
        "$c 󱂬 $g Escrit.   ${w}${XDG_CURRENT_DESKTOP:-consola}$z"
        "$c 󰏗 $g Paquetes  $w$#paq$z"
        "$c 󰅐 $g Encendido $w$tiempo$z"
        "$c 󰍛 $g Memoria   $memoria"
        "$c 󰋊 $g Disco     $disco" )
    [[ -n $bateria ]] && info+=("$l 󰁹 $g Batería   $bateria")
    local puntos=" "; for k in 9 10 11 14 12 13; do puntos+=$'\e[38;5;'$k'm● '; done
    info+=("" "$puntos$z")
    local i; print; for (( i = 1; i <= $#dibujo; i++ )); do print -r -- " $dibujo[i]  $info[i]"; done; print
    unfunction barra
}
if [[ -o interactive && -z $SIN_FEDE && $SHLVL -le 1 && -z $SSH_CONNECTION && $TERM == xterm-kitty ]] && (( COLUMNS >= 68 && LINES >= 20 )); then fede; fi
