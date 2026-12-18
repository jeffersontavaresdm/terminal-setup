#!/bin/bash
# Statusline do Claude Code em duas linhas: pasta, branch, modelo, effort e duração na primeira;
# contexto sobre a janela do modelo, barra com o ponto de compactação e tokens na segunda.
# Recebe o JSON da sessão pela entrada padrão. Requer jq, bc e uma Nerd Font no terminal.

input=$(cat)

# Extract data
DIR=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // "~"')
MODEL=$(echo "$input" | jq -r '.model.display_name // .model.id // "?"')
CTX_SIZE=$(echo "$input" | jq -r '.context_window.context_window_size // 0')
# Percentual sobre a janela do MODELO (1M), não o used_percentage do Claude Code, que desde a
# v2.1.336 é relativo à janela de auto-compact e por isso não bate com o rótulo "of 1M".
CTX_TOKENS=$(echo "$input" | jq -r '.context_window.total_input_tokens // ((.context_window.current_usage.cache_read_input_tokens // 0) + (.context_window.current_usage.input_tokens // 0) + (.context_window.current_usage.cache_creation_input_tokens // 0))')
if [ "$CTX_SIZE" -gt 0 ]; then CTX_USED=$(( CTX_TOKENS * 100 / CTX_SIZE )); else CTX_USED=0; fi
# Ponto de compactação (percentual da janela), vindo do env de ~/.claude/settings.json
COMPACT_PCT="${CLAUDE_AUTOCOMPACT_PCT_OVERRIDE:-}"
TOKENS_IN=$(echo "$input" | jq -r '(.context_window.current_usage.cache_read_input_tokens // 0) + (.context_window.current_usage.input_tokens // 0) + (.context_window.current_usage.cache_creation_input_tokens // 0)')
TOKENS_OUT=$(echo "$input" | jq -r '.context_window.current_usage.output_tokens // 0')
DURATION=$(echo "$input" | jq -r '.cost.total_duration_ms // 0')
EFFORT=$(echo "$input" | jq -r '.effort.level // empty')

# Git branch: try symbolic-ref first (works for normal branches), fallback to rev-parse
GIT_BRANCH=$(git -C "$DIR" symbolic-ref --short HEAD 2>/dev/null || git -C "$DIR" describe --tags --exact-match HEAD 2>/dev/null || git -C "$DIR" rev-parse --short HEAD 2>/dev/null)

# Shorten home path (full ~/path, no truncation)
REAL_HOME="${HOME:-/home/$(whoami)}"
case "$DIR" in
    "$REAL_HOME"|"$REAL_HOME"/*) DIR="~${DIR#"$REAL_HOME"}" ;;
esac

# Format token counts (human readable)
fmt_tokens() {
    local n=$1
    if [ "$n" -ge 1000000 ]; then
        LC_NUMERIC=C printf "%.1fM" "$(echo "$n / 1000000" | bc -l)"
    elif [ "$n" -ge 1000 ]; then
        LC_NUMERIC=C printf "%.1fk" "$(echo "$n / 1000" | bc -l)"
    else
        echo "$n"
    fi
}

# Format duration
fmt_duration() {
    local ms=$1
    local secs=$((ms / 1000))
    if [ "$secs" -ge 3600 ]; then
        printf "%dh%02dm" $((secs/3600)) $(((secs%3600)/60))
    elif [ "$secs" -ge 60 ]; then
        printf "%dm%02ds" $((secs/60)) $((secs%60))
    else
        printf "%ds" "$secs"
    fi
}

TIN=$(fmt_tokens "$TOKENS_IN")
TOUT=$(fmt_tokens "$TOKENS_OUT")
DUR=$(fmt_duration "$DURATION")

# Context window size label
if [ "$CTX_SIZE" -ge 1000000 ]; then
    CTX_LABEL="$(( CTX_SIZE / 1000000 ))M"
else
    CTX_LABEL="$(( CTX_SIZE / 1000 ))k"
fi

# Colors
R="\033[0m"
DIM="\033[38;5;243m"
BLUE="\033[38;5;75m"
GREEN="\033[38;5;114m"
YELLOW="\033[38;5;220m"
ORANGE="\033[38;5;208m"
RED="\033[38;5;196m"
CYAN="\033[38;5;116m"
MAGENTA="\033[38;5;176m"
WHITE="\033[38;5;252m"

# Estilo: minimalista com ícones da Nerd Font (FiraCode Nerd Font), sem divisores.
GAP="\033[38;5;240m  ·  \033[0m"
GREY="\033[38;5;243m"
EMPTY="\033[38;5;239m"
MARKC="\033[38;5;203m"

# Cor do contexto relativa ao ponto de compactação (85 se não houver override)
LIMIT="${COMPACT_PCT:-85}"
if [ "$CTX_USED" -lt $(( LIMIT - 35 )) ]; then CC="$GREEN"
elif [ "$CTX_USED" -lt $(( LIMIT - 15 )) ]; then CC="$YELLOW"
elif [ "$CTX_USED" -lt "$LIMIT" ]; then CC="$ORANGE"
else CC="$RED"
fi

# Barra de 15 blocos: ▰ preenchido, ▱ vazio, ▱ vermelho onde a compactação dispara
BAR_LEN=15
FILLED=$((CTX_USED * BAR_LEN / 100))
[ "$FILLED" -gt "$BAR_LEN" ] && FILLED=$BAR_LEN
MARK=-1
[ -n "$COMPACT_PCT" ] && MARK=$((COMPACT_PCT * BAR_LEN / 100))
BAR=""
for ((i=0; i<BAR_LEN; i++)); do
    if [ "$i" -lt "$FILLED" ]; then BAR+="${CC}▰"
    elif [ "$i" -eq "$MARK" ]; then BAR+="${MARKC}▱"
    else BAR+="${EMPTY}▱"
    fi
done
BAR+="${R}"

# Cor do effort por nível (max=vermelho, xhigh=laranja, high=amarelo, medium=verde, low=neutro)
case "$EFFORT" in
    max)    EC="$RED" ;;
    xhigh)  EC="$ORANGE" ;;
    high)   EC="$YELLOW" ;;
    medium) EC="$GREEN" ;;
    *)      EC="$GREY" ;;
esac

# Linha 1: pasta, branch, modelo, effort, duração da sessão
L1="${BLUE}󰉋 ${DIR}${R}"
[ -n "$GIT_BRANCH" ] && L1+="${GAP}${GREEN}󰘬 ${GIT_BRANCH}${R}"
L1+="${GAP}\033[38;5;173m✻ ${MAGENTA}${MODEL}${R}"
[ -n "$EFFORT" ] && L1+="${GAP}${EC}󰉁 ${EFFORT}${R}"
L1+="${GAP}${WHITE}󰥔 ${DUR}${R}"

# Linha 2: contexto, barra, ponto de compactação, tokens
L2="${CC}󰍛 ${CTX_USED}%${R} ${GREY}de ${CTX_LABEL}${R}  ${BAR}"
[ -n "$COMPACT_PCT" ] && L2+="  ${GREY}compacta em ${COMPACT_PCT}%${R}"
L2+="${GAP}${CYAN}↑${TIN} ↓${TOUT}${R}"

echo -e "${L1}\n${L2}"
