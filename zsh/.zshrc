# ZSH - True-Frutiger-Glass. Enlace: ~/.zshrc
# Prompt: starship/starship.toml (cápsulas). Bienvenida con Fede: bienvenida.zsh
_zsh_dir=${${(%):-%x}:A:h}

# ---- Historial ----
export HISTFILE=~/.zsh_history
export HISTSIZE=10000
export SAVEHIST=10000
setopt SHARE_HISTORY HIST_IGNORE_DUPS HIST_REDUCE_BLANKS

# ---- Colores de ls y del autocompletado: carpetas cian, programas lima ----
export LS_COLORS='di=1;38;2;93;240;255:ln=38;2;205;176;255:or=38;2;255;125;142:ex=1;38;2;182;240;74:*.png=38;2;116;192;255:*.jpg=38;2;116;192;255:*.jpeg=38;2;116;192;255:*.svg=38;2;116;192;255:*.webp=38;2;116;192;255:*.mp4=38;2;116;192;255:*.mp3=38;2;205;176;255:*.flac=38;2;205;176;255:*.wav=38;2;205;176;255:*.zip=38;2;255;210;122:*.gz=38;2;255;210;122:*.zst=38;2;255;210;122:*.deb=38;2;255;210;122:*.7z=38;2;255;210;122:*.md=38;2;244;253;255'

# ---- Autocompletado con Tab: menú que se recorre con las flechas ----
autoload -Uz compinit
[[ -d ~/.cache/zsh ]] || mkdir -p ~/.cache/zsh
# comprobación completa una vez al día; el resto, la copia guardada (abre antes)
if [[ -n ~/.cache/zsh/zcompdump(#qN.mh-24) ]]; then compinit -C -d ~/.cache/zsh/zcompdump; else compinit -d ~/.cache/zsh/zcompdump; touch ~/.cache/zsh/zcompdump; fi
zstyle ':completion:*' menu select
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS} 'ma=48;2;10;127;176;38;2;255;255;255;1'
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'     # minúsculas también encuentran mayúsculas

# ---- Teclas: ↑ ↓ buscan en el historial lo que empieza como lo ya escrito ----
bindkey -e
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search; zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search '^[OA' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search '^[OB' down-line-or-beginning-search
bindkey '^[[1;5C' forward-word '^[[1;5D' backward-word '^[[H' beginning-of-line '^[[F' end-of-line '^[[3~' delete-char

# ---- Aliases ----
alias ls='ls --color=auto --group-directories-first'
alias veo='ls'
alias grep='grep --color=auto'
alias ll='ls -la'
alias gp='git push -u origin main'
alias bof='fastfetch'
alias c='clear'

# ---- Moverse, equipo, git y chuleta ----
source $_zsh_dir/funciones.zsh

# ---- Sugerencias y colores al escribir ----
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#5f8fa0'
source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
ZSH_HIGHLIGHT_STYLES[command]='fg=#b6f04a,bold'
ZSH_HIGHLIGHT_STYLES[builtin]='fg=#b6f04a,bold'
ZSH_HIGHLIGHT_STYLES[alias]='fg=#b6f04a,bold'
ZSH_HIGHLIGHT_STYLES[function]='fg=#b6f04a,bold'
ZSH_HIGHLIGHT_STYLES[precommand]='fg=#ffd27a,bold'
ZSH_HIGHLIGHT_STYLES[unknown-token]='fg=#ff7d8e,bold'
ZSH_HIGHLIGHT_STYLES[path]='fg=#5df0ff'
ZSH_HIGHLIGHT_STYLES[single-quoted-argument]='fg=#ffd27a'
ZSH_HIGHLIGHT_STYLES[double-quoted-argument]='fg=#ffd27a'
ZSH_HIGHLIGHT_STYLES[single-hyphen-option]='fg=#74c0ff'
ZSH_HIGHLIGHT_STYLES[double-hyphen-option]='fg=#74c0ff'
ZSH_HIGHLIGHT_STYLES[comment]='fg=#5f8fa0'

# ---- Bienvenida y prompt ----
source $_zsh_dir/bienvenida.zsh
if (( $+commands[starship] )); then
    export STARSHIP_CONFIG=${_zsh_dir:h}/starship/starship.toml
    eval "$(starship init zsh)"
    source $_zsh_dir/capsulas.zsh; _caps_activar      # cristal debajo de cada pastilla (kitty)
else
    PROMPT='%F{cyan}%~%f ❯ '
fi
unset _zsh_dir
