#!/usr/bin/env bash
# Claude Code custom statusline
# Line 1: model (ctx) | context bar | session time | 5h/7d rate limits + reset | caveman badge
# Line 2: project path
# Requires: jq    (brew install jq  /  apt install jq)
# Works on macOS (BSD) and Linux (GNU) — date/stat are abstracted below.

input=$(cat)

# --- Cross-platform helpers (macOS BSD vs Linux GNU) ---
# fmt_epoch <unix_epoch> <strftime_fmt>  -> formatted local time
fmt_epoch() {
  if date -r 0 '+%s' >/dev/null 2>&1; then
    date -r "$1" "$2"        # BSD/macOS
  else
    date -d "@$1" "$2"       # GNU/Linux
  fi
}
# birth_time <file> -> creation epoch (falls back to 0 if unavailable)
birth_time() {
  local b
  b=$(stat -f %B "$1" 2>/dev/null) && { echo "$b"; return; }   # BSD/macOS
  b=$(stat -c %W "$1" 2>/dev/null) && [ "$b" != "0" ] && { echo "$b"; return; }  # GNU (if fs supports)
  stat -c %Y "$1" 2>/dev/null || echo 0   # GNU fallback: mtime
}

# ANSI helpers
RESET='\033[0m'
BRIGHT_YELLOW='\033[1;93m'
GREEN='\033[0;32m'
DIM='\033[2m'
WHITE='\033[0;37m'

SEP="${DIM} | ${RESET}"

# --- Model + context size ---
model=$(echo "$input" | jq -r '.model.display_name // ""')
ctx_size=$(echo "$input" | jq -r '.context_window.context_window_size // 0')

if [ "$ctx_size" -ge 1000000 ] 2>/dev/null; then
  ctx_label="$(( ctx_size / 1000000 ))M context"
elif [ "$ctx_size" -ge 1000 ] 2>/dev/null; then
  ctx_label="$(( ctx_size / 1000 ))K context"
else
  ctx_label="${ctx_size} context"
fi

# display_name may already include "(... context)" — don't double it
case "$model" in
  *context*) model_str="${BRIGHT_YELLOW}${model}${RESET}" ;;
  *)         model_str="${BRIGHT_YELLOW}${model} (${ctx_label})${RESET}" ;;
esac

# --- Context progress bar ---
used_pct=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
if [ -n "$used_pct" ]; then
  used_int=$(printf '%.0f' "$used_pct")
  filled=$(( used_int * 12 / 100 ))
  [ "$filled" -gt 12 ] && filled=12
  empty=$(( 12 - filled ))
  bar=""
  for (( i=0; i<filled; i++ )); do bar="${bar}█"; done
  for (( i=0; i<empty;  i++ )); do bar="${bar}░"; done
  bar_str="${GREEN}[${bar}] ctx:${used_int}%${RESET}"
else
  bar_str="${DIM}[░░░░░░░░░░░░] ctx:-${RESET}"
fi

# --- Rate limits ---
five_pct=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
seven_pct=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')
five_reset=$(echo "$input" | jq -r '.rate_limits.five_hour.resets_at // empty')
seven_reset=$(echo "$input" | jq -r '.rate_limits.seven_day.resets_at // empty')

rate_parts=""
if [ -n "$five_pct" ]; then
  five_str="${GREEN}5h:$(printf '%.0f' "$five_pct")%"
  if [ -n "$five_reset" ]; then
    five_str="${five_str}${DIM} ↻$(fmt_epoch "$five_reset" '+%-I:%M%p')"
  fi
  rate_parts="${five_str}${RESET}"
fi
if [ -n "$seven_pct" ]; then
  seven_str="${GREEN}7d:$(printf '%.0f' "$seven_pct")%"
  if [ -n "$seven_reset" ]; then
    seven_str="${seven_str}${DIM} ↻$(fmt_epoch "$seven_reset" '+%b%-d·%-I%p')"
  fi
  seven_str="${seven_str}${RESET}"
  if [ -n "$rate_parts" ]; then
    rate_parts="${rate_parts}${SEP}${seven_str}"
  else
    rate_parts="$seven_str"
  fi
fi

# --- Session elapsed time ---
transcript=$(echo "$input" | jq -r '.transcript_path // empty')
elapsed_str="${DIM}0m${RESET}"
if [ -n "$transcript" ] && [ -f "$transcript" ]; then
  now=$(date +%s)
  btime=$(birth_time "$transcript")
  if [ -n "$btime" ] && [ "$btime" -gt 0 ] 2>/dev/null; then
    diff=$(( now - btime ))
  else
    diff=0
  fi
  if [ "$diff" -ge 3600 ]; then
    hours=$(( diff / 3600 ))
    mins=$(( (diff % 3600) / 60 ))
    elapsed_str="${DIM}${hours}h${mins}m${RESET}"
  elif [ "$diff" -ge 60 ]; then
    elapsed_str="${DIM}$(( diff / 60 ))m${RESET}"
  fi
fi

# --- Experiments / output-style label ---
style=$(echo "$input" | jq -r '.output_style.name // ""')
exp_str=""
if [ -n "$style" ] && [ "$style" != "default" ] && [ "$style" != "Default" ]; then
  exp_str="${SEP}${DIM}${style}${RESET}"
fi

# --- Caveman badge (optional; shows only if ~/.claude/.caveman-active exists) ---
caveman_str=""
FLAG="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/.caveman-active"
if [ -f "$FLAG" ] && [ ! -L "$FLAG" ]; then
  MODE=$(head -c 64 "$FLAG" 2>/dev/null | tr -d '\n\r' | tr '[:upper:]' '[:lower:]')
  MODE=$(printf '%s' "$MODE" | tr -cd 'a-z0-9-')
  case "$MODE" in
    off) ;;
    lite|full|ultra|wenyan-lite|wenyan|wenyan-full|wenyan-ultra|commit|review|compress)
      if [ -z "$MODE" ] || [ "$MODE" = "full" ]; then
        caveman_str="caveman"
      else
        caveman_str="caveman $MODE"
      fi
      ;;
  esac
fi

# --- Assemble line 1 ---
line="${model_str}${SEP}${bar_str}${SEP}${elapsed_str}"
if [ -n "$rate_parts" ]; then
  line="${line}${SEP}${rate_parts}"
fi
line="${line}${exp_str}"
if [ -n "$caveman_str" ]; then
  line="${line}${SEP}${caveman_str}"
fi

# --- Line 2: project path ---
project=$(echo "$input" | jq -r '.project_path // .cwd // empty' 2>/dev/null)
if [ -z "$project" ]; then
  tp=$(echo "$input" | jq -r '.transcript_path // empty' 2>/dev/null)
  [ -n "$tp" ] && project=$(dirname "$tp")
fi
if [ -z "$project" ]; then
  project=$(pwd)
fi
line2="${DIM}project:${RESET}${WHITE}${project}${RESET}"

printf "%b\n%b\n" "$line" "$line2"
