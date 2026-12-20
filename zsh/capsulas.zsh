# CRISTAL DE LAS CÁPSULAS (solo en kitty). Starship escribe el prompt con cada dato entre dos
# marcas (U+E0B6 y U+E0B4); aquí se cambian por espacios y se pone debajo, con el protocolo de
# imágenes de kitty, una cápsula de cristal transparente. El fondo borroso se ve a través: el
# blur es de Hyprland. Fuera de kitty no se toca nada y salen las pastillas de color.
# Cada cápsula se dibuja entera a su ancho la primera vez y queda en ~/.cache/zsh/capsulas
# (en trozos se veían las uniones). Si cambia el dibujo, borrar esa carpeta.
_caps_dir=${XDG_CACHE_HOME:-$HOME/.cache}/zsh/capsulas
typeset -gi _caps_turno=$(( RANDOM * 3 ))            # al azar: un zsh dentro de otro no pisa sus imágenes
typeset -gA _caps_color=( '31;176;230' '#22b4ff' '143;217;46' '#9cf01c' '255;184;74' '#ffb02e' '20;86;108' '#4fd8ea' '255;107;128' '#ff5f76' )   # borde de starship.toml -> cristal
_caps_nuevo() { (( _caps_turno = (_caps_turno + 1) % 100000 )) }

# _caps_dibuja <color> <celdas> <archivo>: celda de 9 x 20; 3 líneas de alto, porque sobresale un poco
_caps_dibuja() {
    local c=$1 k; local -i W=$(( $2 * 9 )); local -F 2 r=12.2 x=2.5 w=$(( W - 5 )); local -F 2 y=$(( 30 - r )) h=$(( 2 * r )); local halo=
    for k in 0.9:.22 1.8:.12 2.5:.05; do halo+="<rect x='$(( x - ${k%:*} ))' y='$(( y - ${k%:*} ))' width='$(( w + 2 * ${k%:*} ))' height='$(( h + 2 * ${k%:*} ))' rx='$(( r + ${k%:*} ))' fill='none' stroke='$c' stroke-opacity='${k#*:}'/>"; done
    print -r -- "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 $W 60' width='$W' height='60'><defs>
<linearGradient id='v' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='$c' stop-opacity='.30'/><stop offset='.5' stop-color='$c' stop-opacity='.12'/><stop offset='1' stop-color='$c' stop-opacity='.50'/></linearGradient>
<linearGradient id='b' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#fff' stop-opacity='.36'/><stop offset='1' stop-color='$c' stop-opacity='.04'/></linearGradient>
<linearGradient id='o' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#fff' stop-opacity='.92'/><stop offset='.35' stop-color='$c' stop-opacity='.55'/><stop offset='.75' stop-color='$c' stop-opacity='.75'/><stop offset='1' stop-color='#eaffff' stop-opacity='.8'/></linearGradient></defs>
$halo<rect x='$x' y='$y' width='$w' height='$h' rx='$r' fill='#02121d' fill-opacity='.28'/><rect x='$x' y='$y' width='$w' height='$h' rx='$r' fill='url(#v)'/>
<rect x='$(( x + 2.4 ))' y='$(( y + 1.6 ))' width='$(( w - 4.8 ))' height='$(( h * .42 ))' rx='$(( h * .21 ))' fill='url(#b)'/>
<rect x='$(( x + 9 ))' y='$(( y + h - 3.2 ))' width='$(( w - 18 ))' height='1.1' rx='.55' fill='#fff' fill-opacity='.32'/>
<rect x='$x' y='$y' width='$w' height='$h' rx='$r' fill='none' stroke='url(#o)' stroke-width='1.15'/></svg>" | rsvg-convert -o $3.$$ 2>/dev/null && command mv -f $3.$$ $3
}

# _caps_vestir <prompt>: deja el resultado en REPLY
_caps_vestir() {
    emulate -L zsh; setopt EXTENDED_GLOB
    local resto=$1 salida= antes dentro limpio color png esc=$'\e' i=$'\ue0b6' d=$'\ue0b4'
    local -i n=0 ancho base=$(( 10000000 + _caps_turno * 40 ))     # un número por prompt: al redibujarlo no se acumulan
    while [[ $resto == *$i*$d* ]]; do
        antes=${resto%%$i*}; resto=${resto#*$i}; dentro=${resto%%$d*}; resto=${resto#*$d}
        color=${_caps_color[${${antes##*38;2;}%%m*}]:-#22b4ff}
        dentro=${dentro//48;2;[0-9]##;[0-9]##;[0-9]##/49}         # sin fondo: lo pone el cristal
        limpio=${dentro//\%\{[^%]#\%\}/}; limpio=${limpio//\%\%/%}; ancho=$(( ${(m)#limpio} + 2 ))
        png=$_caps_dir/${color#\#}-$ancho.png; [[ -s $png ]] || _caps_dibuja $color $ancho $png
        # una línea más arriba, porque sobresale; y vuelve
        salida+="$antes%{${esc}[A${esc}_Ga=T,q=2,f=100,t=f,z=-1,C=1,r=3,c=$ancho,i=$((base + n));$(print -rn -- $png | base64 -w0)${esc}\\${esc}[B%} $dentro "
        (( n++ ))
    done
    REPLY=$salida$resto
}
_caps_activar() {          # se llama después de `starship init zsh`
    [[ $TERM == xterm-kitty && -z $SSH_CONNECTION && -z $TMUX ]] && (( $+commands[rsvg-convert] )) && mkdir -p $_caps_dir || return
    autoload -Uz add-zsh-hook; add-zsh-hook precmd _caps_nuevo
    _caps_orden=$PROMPT
    _caps_prompt() { local p=${(e)_caps_orden} REPLY; _caps_vestir "$p"; print -rn -- "$REPLY" }
    PROMPT='$(_caps_prompt)'
}
