#!/usr/bin/env bash
# Claude Code status line — segment-based, 3 rows by default.
#
# Layout is configured entirely through the environment; each row is a
# comma-separated segment list. Unknown segments are ignored, and a row that
# produces no output is not printed.
#
#   CCSL_ROW1   default: model,ctx_bar,limits
#   CCSL_ROW2   default: ctx,burn,tokens
#   CCSL_ROW3   default: git,diff,pr,commit
#
# Available segments:
#   model    session name, model name, effort, fast-mode, thinking-off, agent
#   ctx_bar  compact context-window bar + percentage
#   limits   5h / 7d rate-limit bars with pace and reset time
#   ctx      context detail (tokens used / window size)
#   burn     measured context growth per minute + when the window fills
#   tokens   cumulative session tokens: ▼in ▲out, plus cache write/read + hit rate
#   cache    time remaining before the warm prompt cache expires
#   git      branch, dirty marker, untracked, stashes, ahead/behind
#   diff     working-tree insertions and deletions vs HEAD
#   pr       pull request number and review state
#   commit   subject of HEAD
#   time     wall-clock time in session         (not shown by default)
#   cost     cumulative spend in USD            (not shown by default)
#   vim      vim mode, when vim bindings are active
#   worktree worktree name, when in one
#   version  Claude Code version
#
# Other knobs:
#   CCSL_BAR_WIDTH     width of all bars                  (default 6)
#   CCSL_CTX_BAR_WIDTH override just the context bar    (default: CCSL_BAR_WIDTH)
#   CCSL_GIT_TTL       seconds to cache git results       (default 2)
#   CCSL_COMMIT_LEN    max chars of the commit subject    (default 50)
#   NO_COLOR           set to any value to disable colour

set -uo pipefail

# md5 lives in /sbin; a render under a stripped PATH would get an empty hash and
# every session would share one state file.
PATH="$PATH:/sbin:/usr/sbin"

input=$(cat)

STATE_DIR="${HOME}/.claude/statusline_states"

# Every state write goes to "<file>.$$.tmp" then renames, so a crash can never
# leave a half-written state file. But a status line is killed routinely — a
# render timeout or an interrupt — and being killed between the write and the
# rename orphans the temp file. Those accumulated indefinitely.
#
# Clean up this process's own temp files on any exit, and sweep stragglers left
# by processes that took SIGKILL (which no trap can catch) at most once an hour.
trap 'rm -f "$STATE_DIR"/*.$$.tmp 2>/dev/null' EXIT INT TERM HUP

# All three bars share a width by default so the eye can compare them; the
# eighth-block partials mean even a narrow bar keeps full resolution (width 6 =
# 48 distinct steps), so this is about visual balance, not precision.
BAR_WIDTH="${CCSL_BAR_WIDTH:-6}"
CTX_BAR_WIDTH="${CCSL_CTX_BAR_WIDTH:-$BAR_WIDTH}"
GIT_TTL="${CCSL_GIT_TTL:-2}"
COMMIT_LEN="${CCSL_COMMIT_LEN:-50}"

# Unset falls back to the default; set-but-empty deliberately disables the row,
# so these use ${VAR-default} rather than ${VAR:-default}.
ROW1="${CCSL_ROW1-model,ctx_bar,limits}"
ROW2="${CCSL_ROW2-ctx,burn,tokens,cache}"
ROW3="${CCSL_ROW3-git,diff,pr,commit}"

# ── colours ───────────────────────────────────────────────────────────────────

if [ -n "${NO_COLOR:-}" ]; then
  RED= GREEN= ORANGE= YELLOW= BLUE= CYAN= MAGENTA= BOLD= DIM= FG= RESET=
else
  RED=$'\033[0;31m'
  GREEN=$'\033[0;32m'
  ORANGE=$'\033[38;5;208m'   # 16-colour yellow reads as brown; 256-colour orange does not
  YELLOW=$'\033[0;33m'
  BLUE=$'\033[0;94m'   # bright blue; plain blue (34) is unreadable on dark
  CYAN=$'\033[0;36m'
  MAGENTA=$'\033[0;35m'
  BOLD=$'\033[1m'
  DIM=$'\033[2m'
  # Terminal default foreground. Dim (2m) renders too faint to read on dark
  # backgrounds, so anything that is a number a human actually reads uses this;
  # dim is reserved for labels, separators and the commit subject.
  FG=$'\033[0;39m'
  RESET=$'\033[0m'
fi

# A thin box-drawing rule reads as structure rather than as content, which "|"
# does not once the rows are dense with glyphs.
SEP="${DIM}│${RESET}"

# ── helpers ───────────────────────────────────────────────────────────────────

# Colour for a 0-100 utilisation figure: calm until it matters.
sev_color() {
  local pct="${1:-0}"
  if   [ "$pct" -ge 90 ]; then printf '%s' "$RED"
  elif [ "$pct" -ge 75 ]; then printf '%s' "$ORANGE"
  else printf '%s' "$GREEN"
  fi
}

# Eighth-block partials give a narrow bar sub-cell resolution: at width 4, a
# whole-block bar can only render 0/25/50/75/100%, so 23% and 40% look alike.
BAR_PARTIALS=('' '▏' '▎' '▍' '▌' '▋' '▊' '▉')

bar() {
  local pct="${1:-0}" width="${2:-8}"
  [ "$pct" -lt 0 ] && pct=0
  [ "$pct" -gt 100 ] && pct=100
  local eighths=$(( pct * width * 8 / 100 ))
  local full=$(( eighths / 8 )) rem=$(( eighths % 8 ))
  local i b=''
  for ((i = 0; i < full; i++)); do b+='█'; done
  if [ "$rem" -gt 0 ] && [ "$full" -lt "$width" ]; then
    b+="${BAR_PARTIALS[$rem]}"
    full=$(( full + 1 ))
  fi
  for ((i = full; i < width; i++)); do b+='░'; done
  printf '%s' "$b"
}

# Token counts: 950, 5.3K, 37K, 1.2M. Keeps a decimal below 10K, where the
# difference between 5.3K and 5.9K is still worth seeing.
fmt_tokens() {
  local n="${1:-0}"
  if [ "$n" -ge 1000000000 ]; then
    printf '%d.%dB' "$(( n / 1000000000 ))" "$(( (n % 1000000000) / 100000000 ))"
  elif [ "$n" -ge 1000000 ]; then
    printf '%d.%dM' "$(( n / 1000000 ))" "$(( (n % 1000000) / 100000 ))"
  elif [ "$n" -ge 10000 ]; then
    printf '%dK' "$(( n / 1000 ))"
  elif [ "$n" -ge 1000 ]; then
    printf '%d.%dK' "$(( n / 1000 ))" "$(( (n % 1000) / 100 ))"
  else
    printf '%d' "$n"
  fi
}

# Durations to two units: 2h57m, 4d3h, 45m. A single floored unit was actively
# misleading — 2h57m displayed as "2h", so a window about to reset looked like it
# had an hour left.
fmt_time() {
  local secs="${1:-0}" prefix="${2:-}" a b
  [ "$secs" -le 0 ] && { printf 'now'; return; }

  a=$(( secs / 86400 ))
  if [ "$a" -gt 0 ]; then
    b=$(( (secs % 86400) / 3600 ))
    if [ "$b" -gt 0 ]; then printf '%s%dd%dh' "$prefix" "$a" "$b"
    else printf '%s%dd' "$prefix" "$a"; fi
    return
  fi

  a=$(( secs / 3600 ))
  if [ "$a" -gt 0 ]; then
    b=$(( (secs % 3600) / 60 ))
    if [ "$b" -gt 0 ]; then printf '%s%dh%dm' "$prefix" "$a" "$b"
    else printf '%s%dh' "$prefix" "$a"; fi
    return
  fi

  a=$(( secs / 60 ))
  if [ "$a" -gt 0 ]; then printf '%s%dm' "$prefix" "$a"; return; fi
  printf '%s%ds' "$prefix" "$secs"
}

# Round a possibly-fractional number to an integer without invoking bc.
to_int() {
  local v="${1:-0}"
  [ -z "$v" ] && v=0
  printf '%.0f' "$v" 2>/dev/null || printf '0'
}

hash_str() {
  if command -v md5 >/dev/null 2>&1; then
    printf '%s' "$1" | md5
  else
    printf '%s' "$1" | md5sum | cut -d' ' -f1
  fi
}

mtime_of() {
  stat -f %m "$1" 2>/dev/null || stat -c %Y "$1" 2>/dev/null || printf '0'
}

# ── parse payload (single jq pass) ────────────────────────────────────────────
# Emits shell assignments with @sh-quoted values, so no payload content can
# escape into the eval.

eval "$(printf '%s' "$input" | jq -r '
  def n: if . == null then 0 else . end;
  [
    ["model",        (.model.display_name // .model.id // "Unknown")],
    ["effort",       (.effort.level // "")],
    ["fast",         (if .fast_mode then "1" else "" end)],
    ["thinking",     (if .thinking.enabled == false then "off" else "" end)],
    ["agent",        (.agent.name // "")],
    ["session_id",   (.session_id // "")],
    ["transcript",   (.transcript_path // "")],
    ["version",      (.version // "")],
    ["vim",          (.vim.mode // "")],
    ["cwd",          (.cwd // .workspace.current_dir // "")],
    ["worktree",     (.worktree.name // "")],

    ["ctx_size",     (.context_window.context_window_size | n)],
    ["ctx_used",     (.context_window.total_input_tokens  | n)],
    ["ctx_pct",      (.context_window.used_percentage // "")],
    ["over200k",     (if .exceeds_200k_tokens then "1" else "" end)],

    ["five_pct",     (.rate_limits.five_hour.used_percentage // "")],
    ["five_reset",   (.rate_limits.five_hour.resets_at // "")],
    ["seven_pct",    (.rate_limits.seven_day.used_percentage // "")],
    ["seven_reset",  (.rate_limits.seven_day.resets_at // "")],

    ["cost_usd",     (.cost.total_cost_usd | n)],
    ["dur_ms",       (.cost.total_duration_ms | n)],
    ["cache_exp",    (.prompt_cache.expires_at // "")],

    ["pr_num",       (.pr.number // "")],
    ["pr_state",     (.pr.review_state // "")]
  ]
  | .[]
  | "P_" + .[0] + "=" + (.[1] | tostring | @sh)
' 2>/dev/null)" 2>/dev/null || true

# Guard against a malformed payload leaving anything unset.
: "${P_model:=Unknown}"      ; : "${P_effort:=}"      ; : "${P_fast:=}"
: "${P_thinking:=}"          ; : "${P_agent:=}"
: "${P_session_id:=}"        ; : "${P_transcript:=}"  ; : "${P_version:=}"
: "${P_vim:=}"               ; : "${P_cwd:=}"         ; : "${P_worktree:=}"
: "${P_ctx_size:=0}"         ; : "${P_ctx_used:=0}"   ; : "${P_ctx_pct:=}"
: "${P_over200k:=}"          ; : "${P_five_pct:=}"    ; : "${P_five_reset:=}"
: "${P_seven_pct:=}"         ; : "${P_seven_reset:=}" ; : "${P_cost_usd:=0}"
: "${P_dur_ms:=0}"           ; : "${P_pr_num:=}"
: "${P_pr_state:=}"          ; : "${P_cache_exp:=}"

[ -z "$P_cwd" ] && P_cwd="$PWD"
now=$(date +%s)
mkdir -p "$STATE_DIR" 2>/dev/null

# Hourly sweep of temp files orphaned by SIGKILLed renders. Gated on a marker's
# mtime so the find runs once an hour, not on every render.
sweep_marker="${STATE_DIR}/.last-sweep"
if [ "$(( now - $(mtime_of "$sweep_marker") ))" -ge 3600 ]; then
  : > "$sweep_marker" 2>/dev/null
  find "$STATE_DIR" -maxdepth 1 -name '*.tmp' -mmin +60 -delete 2>/dev/null &
fi

# ── cumulative session tokens ─────────────────────────────────────────────────
# Read from the transcript, which is the only place true cumulative usage lives:
# the payload's context_window reflects the latest assistant turn only.
#
# Mirrors Claude's own accounting — dedup by message.id (ids repeat while a
# response streams) and skip synthetic messages. Parsing is incremental: state
# records how many complete lines were consumed, and only newer lines are read.
# wc -l counts newline-terminated lines only, so a half-written final line is
# naturally deferred to the next render.
#
# A background/forked subagent gets its own sidecar transcript file under
# "<session>/subagents/", but Claude Code stamps it with the *same* session_id
# as its parent — session_id is not a 1:1 key for a single growing file. Keying
# incremental state by session_id let a subagent's render, with its own much
# shorter transcript, look like "the session's transcript shrank" and reset —
# discarding — the parent's accumulated totals. Keying by each transcript's own
# path instead means every file gets an isolated, never-colliding parse state.

accumulate_transcript() {
  local transcript="$1"
  [ -f "$transcript" ] || return

  local tstate="${STATE_DIR}/$(hash_str "$transcript").json"
  local prev_lines=0 prev_bytes=-1 prev_inp=0 prev_cc=0 prev_cr=0 prev_out=0 prev_msgs=0 prev_seen='[]'
  if [ -f "$tstate" ]; then
    eval "$(jq -r '
      [ ["lines", (.lines // 0)], ["bytes", (.bytes // -1)], ["inp", (.inp // 0)], ["cc", (.cc // 0)],
        ["cr", (.cr // 0)], ["out", (.out // 0)], ["msgs", (.msgs // 0)] ]
      | .[] | "prev_" + .[0] + "=" + (.[1] | tostring | @sh)
    ' "$tstate" 2>/dev/null)" 2>/dev/null || true
    prev_seen=$(jq -c '.seen // []' "$tstate" 2>/dev/null || printf '[]')
    [ -z "$prev_seen" ] && prev_seen='[]'
  fi
  # Totals before this call, so a caller holding a cached sum can apply the delta.
  local o_inp=$prev_inp o_cc=$prev_cc o_cr=$prev_cr o_out=$prev_out o_msgs=$prev_msgs

  # Byte offsets, not line counts: BSD `tail -n +N` walks the whole file to skip
  # N lines (16s on a 1GB transcript) while `tail -c +N` seeks.
  local cur_bytes
  cur_bytes=$(wc -c < "$transcript" 2>/dev/null | tr -d ' ')
  : "${cur_bytes:=0}"

  # State written before offsets existed: locate the end of its last line once.
  if [ "$prev_bytes" -lt 0 ]; then
    prev_bytes=0
    [ "$prev_lines" -gt 0 ] && prev_bytes=$(head -n "$prev_lines" "$transcript" 2>/dev/null | wc -c | tr -d ' ')
    [ -f "$tstate" ] && jq -c --argjson bytes "$prev_bytes" '. + {bytes: $bytes}' "$tstate" \
      > "${tstate}.$$.tmp" 2>/dev/null && mv -f "${tstate}.$$.tmp" "$tstate" 2>/dev/null
  fi

  # A shorter file means it was replaced or rewritten: start over.
  if [ "$cur_bytes" -lt "$prev_bytes" ]; then
    prev_bytes=0 prev_inp=0 prev_cc=0 prev_cr=0 prev_out=0 prev_msgs=0
    prev_seen='[]'
  fi

  if [ "$cur_bytes" -gt "$prev_bytes" ]; then
    local new_state='' chunk="${tstate}.chunk.$$.tmp" take
    tail -c "+$(( prev_bytes + 1 ))" "$transcript" 2>/dev/null \
      | head -c "$(( cur_bytes - prev_bytes ))" > "$chunk"
    take=$(wc -c < "$chunk" | tr -d ' ')
    # A half-written final line is deferred to the next render.
    if [ "$(tail -c 1 "$chunk" | od -An -tx1 | tr -d ' \n')" != "0a" ]; then
      take=$(( take - $(tail -n 1 "$chunk" | wc -c | tr -d ' ') ))
    fi
    if [ "$take" -gt 0 ]; then
      new_state=$(head -c "$take" "$chunk" \
      | jq -R -s --argjson seen "$prev_seen" \
            --argjson base "{\"inp\":$prev_inp,\"cc\":$prev_cc,\"cr\":$prev_cr,\"out\":$prev_out,\"msgs\":$prev_msgs}" '
          ($seen | map({key: ., value: true}) | from_entries) as $seenmap
          | [ split("\n")[]
              | select(length > 0)
              | (fromjson? // empty)
              | select(.type == "assistant")
              | select(.message.model != "<synthetic>")
              | select(.message.usage != null)
              | select(.message.id != null)
              | select($seenmap[.message.id] | not) ]
          # Streamed records repeat a message.id with output_tokens still
          # growing; the first copy is partial, so keep the largest one.
          | group_by(.message.id) | map(max_by(.message.usage.output_tokens // 0)) as $new
          | {
              inp:  ($base.inp  + ([$new[].message.usage.input_tokens // 0]              | add // 0)),
              cc:   ($base.cc   + ([$new[].message.usage.cache_creation_input_tokens // 0] | add // 0)),
              cr:   ($base.cr   + ([$new[].message.usage.cache_read_input_tokens // 0]     | add // 0)),
              out:  ($base.out  + ([$new[].message.usage.output_tokens // 0]              | add // 0)),
              msgs: ($base.msgs + ($new | length)),
              seen: (($seen + [$new[].message.id]) | .[-64:])
            }
        ' 2>/dev/null)
    fi
    rm -f "$chunk"

    if [ -n "$new_state" ]; then
      printf '%s' "$new_state" | jq -c --argjson bytes "$(( prev_bytes + take ))" '. + {bytes: $bytes}' \
        > "${tstate}.$$.tmp" 2>/dev/null && mv -f "${tstate}.$$.tmp" "$tstate" 2>/dev/null
    fi
  fi

  if [ -f "$tstate" ]; then
    local f_inp=0 f_cc=0 f_cr=0 f_out=0 f_msgs=0
    eval "$(jq -r '
      [ ["inp", (.inp // 0)], ["cc", (.cc // 0)], ["cr", (.cr // 0)],
        ["out", (.out // 0)], ["msgs", (.msgs // 0)] ]
      | .[] | "f_" + .[0] + "=" + (.[1] | tostring | @sh)
    ' "$tstate" 2>/dev/null)" 2>/dev/null || true
    A_inp=$f_inp A_cc=$f_cc A_cr=$f_cr A_out=$f_out A_msgs=$f_msgs
    AD_inp=$(( f_inp - o_inp )) AD_cc=$(( f_cc - o_cc )) AD_cr=$(( f_cr - o_cr ))
    AD_out=$(( f_out - o_out )) AD_msgs=$(( f_msgs - o_msgs ))
  fi
}

S_inp=0 S_cc=0 S_cr=0 S_out=0 S_msgs=0 S_sub=0
A_inp=0 A_cc=0 A_cr=0 A_out=0 A_msgs=0 AD_inp=0 AD_cc=0 AD_cr=0 AD_out=0 AD_msgs=0

if [ -n "$P_transcript" ]; then
  accumulate_transcript "$P_transcript"
  S_inp=$A_inp S_cc=$A_cc S_cr=$A_cr S_out=$A_out S_msgs=$A_msgs

  # Fold in every subagent/fork spawned from this session, so their token use
  # counts toward the session total instead of vanishing into a sidecar file
  # nobody adds up. Skip this when the current render *is* a subagent's own
  # transcript (path contains "/subagents/") — otherwise a fork rendering its
  # own statusline would walk its siblings too and double-count them once the
  # parent's next render folds the same files in again.
  case "$P_transcript" in
    */subagents/*) : ;;
    *.jsonl)
      subdir="${P_transcript%.jsonl}/subagents"
      if [ -d "$subdir" ]; then
        # A long session has hundreds of subagent transcripts; walking them all
        # took ~20s per render. Cache their summed totals and, per render, parse
        # only the files modified since the cache was written (their delta).
        # The marker is taken before the scan so a write during it is seen next time.
        subcache="${STATE_DIR}/sub-$(hash_str "$subdir").tsv"
        submark="${STATE_DIR}/submark.$$.tmp"
        : > "$submark" 2>/dev/null
        c_inp=0 c_cc=0 c_cr=0 c_out=0 c_msgs=0
        find_args=("$subdir" -maxdepth 1 -name '*.jsonl')
        if [ -f "$subcache" ]; then
          read -r c_inp c_cc c_cr c_out c_msgs < "$subcache" 2>/dev/null || true
          find_args+=(-newer "$subcache")
        fi
        while IFS= read -r sf; do
          A_inp=0 A_cc=0 A_cr=0 A_out=0 A_msgs=0 AD_inp=0 AD_cc=0 AD_cr=0 AD_out=0 AD_msgs=0
          accumulate_transcript "$sf"
          if [ -f "$subcache" ]; then
            c_inp=$(( c_inp + AD_inp )) ; c_cc=$(( c_cc + AD_cc )) ; c_cr=$(( c_cr + AD_cr ))
            c_out=$(( c_out + AD_out )) ; c_msgs=$(( c_msgs + AD_msgs ))
          else
            c_inp=$(( c_inp + A_inp )) ; c_cc=$(( c_cc + A_cc )) ; c_cr=$(( c_cr + A_cr ))
            c_out=$(( c_out + A_out )) ; c_msgs=$(( c_msgs + A_msgs ))
          fi
        done < <(find "${find_args[@]}" 2>/dev/null)
        printf '%d %d %d %d %d\n' "$c_inp" "$c_cc" "$c_cr" "$c_out" "$c_msgs" \
          > "${subcache}.$$.tmp" 2>/dev/null \
          && mv -f "${subcache}.$$.tmp" "$subcache" 2>/dev/null \
          && touch -r "$submark" "$subcache" 2>/dev/null
        rm -f "$submark"
        S_inp=$(( S_inp + c_inp )) ; S_cc=$(( S_cc + c_cc )) ; S_cr=$(( S_cr + c_cr ))
        S_out=$(( S_out + c_out )) ; S_msgs=$(( S_msgs + c_msgs ))
        [ "$c_msgs" -gt 0 ] && S_sub=1
      fi
      ;;
  esac
fi
: "${S_inp:=0}" ; : "${S_cc:=0}" ; : "${S_cr:=0}" ; : "${S_out:=0}" ; : "${S_msgs:=0}"

# ── git (single status call, TTL-cached) ──────────────────────────────────────
# porcelain=v2 --branch --show-stash yields branch, upstream divergence, stash
# count and per-file state in one invocation, replacing four separate ones.

G_branch='' G_dirty='' G_untracked=0 G_stash=0 G_ahead=0 G_behind=0
G_ins='' G_del='' G_commit='' G_isrepo=''

git_collect() {
  local g=(git -C "$P_cwd" -c core.fsmonitor=false --no-optional-locks)
  "${g[@]}" rev-parse --git-dir >/dev/null 2>&1 || return 1

  printf 'STATUS\n'
  "${g[@]}" status --porcelain=v2 --branch --show-stash 2>/dev/null
  printf 'DIFF\n'
  "${g[@]}" diff --shortstat HEAD 2>/dev/null
  printf 'COMMIT\n'
  "${g[@]}" log -1 --pretty=format:%s 2>/dev/null | tr -d '\n'
  printf '\n'
}

gcache="${STATE_DIR}/git-$(hash_str "$P_cwd").cache"
graw=''
if [ -f "$gcache" ] && [ "$(( now - $(mtime_of "$gcache") ))" -lt "$GIT_TTL" ]; then
  graw=$(cat "$gcache" 2>/dev/null)
else
  if graw=$(git_collect); then
    printf '%s' "$graw" > "${gcache}.$$.tmp" 2>/dev/null && mv -f "${gcache}.$$.tmp" "$gcache" 2>/dev/null
  else
    graw=''
    rm -f "$gcache" 2>/dev/null
  fi
fi

if [ -n "$graw" ]; then
  G_isrepo=1
  # One awk pass over the combined output.
  eval "$(printf '%s\n' "$graw" | awk '
    function shq(s) { gsub(/\047/, "\047\\\047\047", s); return "\047" s "\047" }
    /^STATUS$/ { sec = "s"; next }
    /^DIFF$/   { sec = "d"; next }
    /^COMMIT$/ { sec = "c"; next }
    sec == "s" {
      if ($1 == "#") {
        if ($2 == "branch.head")     { head = $3 }
        else if ($2 == "branch.oid") { oid = substr($3, 1, 7) }
        else if ($2 == "stash")      { stash = $3 + 0 }
        else if ($2 == "branch.ab")  { ahead = $3 + 0; behind = -($4 + 0) }
      }
      else if ($1 == "?")                    { untracked++ ; dirty = 1 }
      else if ($1 == "1" || $1 == "2")       { dirty = 1 }
      else if ($1 == "u")                    { dirty = 1; conflict++ }
      next
    }
    sec == "d" {
      if (match($0, /[0-9]+ insertion/)) { ins = substr($0, RSTART, RLENGTH); sub(/ .*/, "", ins) }
      if (match($0, /[0-9]+ deletion/))  { del = substr($0, RSTART, RLENGTH); sub(/ .*/, "", del) }
      next
    }
    sec == "c" { commit = (commit == "" ? $0 : commit " " $0); next }
    END {
      br = (head == "" || head == "(detached)") ? oid : head
      printf "G_branch=%s\n",    shq(br)
      printf "G_dirty=%s\n",     shq(dirty ? "1" : "")
      printf "G_untracked=%d\n", untracked + 0
      printf "G_stash=%d\n",     stash + 0
      printf "G_ahead=%d\n",     ahead + 0
      printf "G_behind=%d\n",    behind + 0
      printf "G_conflict=%d\n",  conflict + 0
      printf "G_ins=%s\n",       shq(ins)
      printf "G_del=%s\n",       shq(del)
      printf "G_commit=%s\n",    shq(commit)
    }
  ')" 2>/dev/null || true
fi
: "${G_conflict:=0}"

# ── context burn rate ─────────────────────────────────────────────────────────
# Sampled across renders rather than guessed from a single response: each render
# appends (time, context_used) and the rate is measured against the oldest
# sample still inside a 10-minute window. That keeps it responsive to the
# current stretch of work instead of averaging over the whole session, and a
# compaction simply shows no rate until fresh samples accumulate.
#
# B_rate is tokens/min (0 = not yet known); B_eta is seconds until the window
# fills (-1 = unknown). A value needs two samples at least 45s apart.

B_rate=0 B_eta=-1

if [ -n "$P_ctx_pct" ] && [ "$P_ctx_pct" != "null" ] && [ "$P_ctx_used" -gt 0 ]; then
  csamp="${STATE_DIR}/ctx-$(hash_str "${P_session_id:-$P_cwd}").tsv"
  ctmp="${csamp}.$$.tmp"
  eval "$({ cat "$csamp" 2>/dev/null || true; } | awk \
      -v now="$now" -v cur="$P_ctx_used" -v size="$P_ctx_size" -v out="$ctmp" '
    BEGIN { win = 600; n = 0 }
    # Drop samples older than the window, and any with a future timestamp (clock
    # changes would otherwise produce a negative span).
    { if ($1 + 0 >= now - win && $1 + 0 <= now) { t[n] = $1 + 0; c[n] = $2 + 0; n++ } }
    END {
      start = (n > 29) ? n - 29 : 0
      for (i = start; i < n; i++) printf "%d %d\n", t[i], c[i] > out
      printf "%d %d\n", now, cur > out
      close(out)

      rate = 0; eta = -1
      if (n > start) {
        span = now - t[start]
        grew = cur - c[start]
        if (span >= 45 && grew > 0) {
          rate = grew * 60 / span
          rem = size - cur
          if (rem > 0) eta = rem * span / grew
        }
      }
      printf "B_rate=%d\nB_eta=%d\n", rate, eta
    }
  ' 2>/dev/null)" 2>/dev/null || true
  mv -f "$ctmp" "$csamp" 2>/dev/null
fi
: "${B_rate:=0}" ; : "${B_eta:=-1}"

# ── rate-limit pace sampling ──────────────────────────────────────────────────
# The payload gives a cumulative percentage, not a time series, so a projection
# built from it alone can only describe the window average — it cannot tell a
# heavy recent stretch from a quiet one. Sampling the percentages across renders
# fixes that, the same way the burn rate samples context growth.
#
# Samples live in one account-wide file, not a per-session one: rate limits are
# shared across every session, so a session that just started can still project
# from pace observed minutes ago in another window.
#
# Per limit: L*_known (1 = usable), L*_cap (seconds to 100%, -1 = won't cap at
# this pace), L*_end (projected % at reset). Unknown falls back to the window
# average in fmt_rate, so this can only improve the estimate, never remove it.

L5_known=0 L5_cap=-1 L5_end=0
L7_known=0 L7_cap=-1 L7_end=0 L7_safe=0

if [ -n "$P_five_pct" ] && [ "$P_five_pct" != "null" ]; then
  lsamp="${STATE_DIR}/limits.tsv"
  ltmp="${lsamp}.$$.tmp"
  eval "$({ cat "$lsamp" 2>/dev/null || true; } | awk \
      -v now="$now" \
      -v f5="$(to_int "${P_five_pct:-0}")"  -v r5="$(( ${P_five_reset:-0}  > now ? ${P_five_reset:-0}  - now : 0 ))" \
      -v f7="$(to_int "${P_seven_pct:-0}")" -v r7="$(( ${P_seven_reset:-0} > now ? ${P_seven_reset:-0} - now : 0 ))" \
      -v out="$ltmp" '
    # 5h moves fast enough to read over 30 minutes; 7d needs hours before a
    # single percentage point shifts, so it gets a much longer baseline.
    BEGIN { W5 = 1800; W7 = 21600; KEEP = 21600; n = 0 }
    {
      t = $1 + 0
      if (t > now || t < now - KEEP) next
      n++; T[n] = t; A[n] = $2 + 0; B[n] = $3 + 0
    }
    END {
      n++; T[n] = now; A[n] = f5; B[n] = f7

      # Thin to one sample per minute so a 6h baseline stays ~360 lines however
      # often the status line renders.
      for (i = 1; i <= n; i++) {
        bk = int(T[i] / 60)
        if (!(bk in seen)) { seen[bk] = 1; printf "%d %d %d\n", T[i], A[i], B[i] > out }
      }
      close(out)

      # Oldest sample inside each baseline that is not above the current value;
      # a lower bound elsewhere means the window rolled over since.
      i5 = 0; for (i = 1; i <= n; i++) if (T[i] >= now - W5 && A[i] <= f5) { i5 = i; break }
      i7 = 0; for (i = 1; i <= n; i++) if (T[i] >= now - W7 && B[i] <= f7) { i7 = i; break }

      k5 = 0; c5 = -1; e5 = 0
      if (i5 > 0) {
        span = now - T[i5]; grew = f5 - A[i5]
        if (span >= 300) {
          k5 = 1
          if (grew > 0) { rate = grew / span; c5 = (100 - f5) / rate; e5 = f5 + rate * r5 }
          else          { c5 = -1; e5 = f5 }   # flat: idle, will not cap
        }
      }
      k7 = 0; c7 = -1; e7 = 0
      if (i7 > 0) {
        span = now - T[i7]; grew = f7 - B[i7]
        if (span >= 300) {
          k7 = 1
          if (grew > 0) { rate = grew / span; c7 = (100 - f7) / rate; e7 = f7 + rate * r7 }
          else          { c7 = -1; e7 = f7 }
        }
      }

      # A straight-line 7d projection assumes consumption the 5h window forbids:
      # once 5h caps you, you are idle until it resets, so the 7d rate is not
      # sustainable. Bound 7d by what the 5h cycle actually permits.
      #
      # The exchange rate between the windows comes from the samples: sum the
      # positive step-to-step deltas of each series (skipping the negative steps
      # where a window rolled over) and divide. That survives the 5h sawtooth,
      # which a single start-to-end delta would not.
      sum5 = 0; sum7 = 0
      for (i = 2; i <= n; i++) {
        d = A[i] - A[i-1]; if (d > 0) sum5 += d
        d = B[i] - B[i-1]; if (d > 0) sum7 += d
      }
      safe7 = 0
      if (sum5 > 0) {
        ratio = sum7 / sum5                      # 7d points per 5h point

        # 5h budget reachable before the 7d window resets: what is left of the
        # current window, plus every window that starts before the 7d reset.
        wins = 0
        if (r7 > r5) wins = int((r7 - r5) / 18000) + 1
        max5 = (100 - f5) + wins * 100

        ceil7 = f7 + max5 * ratio
        if (ceil7 < 100) { safe7 = 1; c7 = -1 }  # 7d cannot be exhausted
        else if (e7 > ceil7) e7 = ceil7          # clamp to the reachable ceiling
      }

      printf "L5_known=%d\nL5_cap=%d\nL5_end=%d\n", k5, c5, e5
      printf "L7_known=%d\nL7_cap=%d\nL7_end=%d\nL7_safe=%d\n", k7, c7, e7, safe7
    }
  ' 2>/dev/null)" 2>/dev/null || true
  mv -f "$ltmp" "$lsamp" 2>/dev/null
fi
: "${L5_known:=0}" ; : "${L5_cap:=-1}" ; : "${L5_end:=0}"
: "${L7_known:=0}" ; : "${L7_cap:=-1}" ; : "${L7_end:=0}" ; : "${L7_safe:=0}"

# ── rate-limit segment ────────────────────────────────────────────────────────

fmt_rate() {
  local label="$1" pct="$2" resets_at="$3" window="$4"
  local known="${5:-0}" m_cap="${6:--1}" m_end="${7:-0}" safe="${8:-0}"
  { [ -z "$pct" ] || [ "$pct" = "null" ]; } && return

  local p; p=$(to_int "$pct")
  local col; col=$(sev_color "$p")
  local out; out="${DIM}${label}${RESET} ${col}$(bar "$p" "$BAR_WIDTH") ${p}%${RESET}"

  if [ -n "$resets_at" ] && [ "$resets_at" != "null" ]; then
    local reset_in=$(( resets_at - now ))
    [ "$reset_in" -lt 0 ] && reset_in=0

    # One derived figure, never two. The old output showed both a pace delta and
    # a projection, which are two ways of saying the same thing, leaving three
    # unlabelled percentages in a row. Everything here is labelled, and which
    # figure appears depends on whether there is a problem:
    #
    #   on track  →  "end 68%"   where the window lands at this pace
    #   over      →  "cap 31m"   when you hit the limit; the end figure is
    #                            useless once it exceeds 100%
    if [ "$p" -ge 100 ]; then
      out+=" ${RED}capped${RESET}"

    elif [ "$safe" -eq 1 ]; then
      : # cannot be exhausted before it resets; a projection would be noise

    elif [ "$known" -eq 1 ]; then
      # Measured recent pace.
      if [ "$m_cap" -ge 0 ] && [ "$m_cap" -lt "$reset_in" ]; then
        out+=" ${DIM}cap${RESET} ${RED}$(fmt_time "$m_cap")${RESET}"
      else
        local e="$m_end"; [ "$e" -gt 100 ] && e=100
        local pcol="$FG"; [ "$e" -ge 85 ] && pcol="$ORANGE"
        out+=" ${DIM}end${RESET} ${pcol}${e}%${RESET}"
      fi

    elif [ "$window" -gt 0 ] && [ "$reset_in" -gt 0 ] && [ "$p" -gt 0 ]; then
      # Fallback: window average, until enough samples exist. Skipped in the
      # first 5% of a window, where dividing by a tiny elapsed time extrapolates
      # noise into confident-looking three-digit figures.
      local elapsed=$(( window - reset_in ))
      if [ "$elapsed" -ge $(( window / 20 )) ] && [ "$elapsed" -gt 0 ]; then
        local proj=$(( p * window / elapsed ))
        if [ "$proj" -gt 100 ]; then
          out+=" ${DIM}cap${RESET} ${RED}$(fmt_time "$(( (100 - p) * elapsed / p ))")${RESET}"
        else
          local pcol="$FG"; [ "$proj" -ge 85 ] && pcol="$ORANGE"
          out+=" ${DIM}end${RESET} ${pcol}${proj}%${RESET}"
        fi
      fi
    fi
    out+=" ${DIM}rst${RESET} ${FG}$(fmt_time "$reset_in")${RESET}"
  fi
  printf '%s' "$out"
}

# ── segments ──────────────────────────────────────────────────────────────────
# Each seg_* function prints its content, or nothing to be omitted.

# This session's peer name — the handle other sessions use to message it (what
# /agents and ListAgents print). Claude Code keeps one small JSON registry file
# per live session under ~/.claude/sessions, keyed by pid, so find the one whose
# sessionId matches this render. Parsed with bash pattern ops rather than jq: the
# files are single-line and this runs on every render.
session_name() {
  [ -n "$P_session_id" ] || return
  local f body rest
  for f in "$HOME"/.claude/sessions/*.json; do
    [ -f "$f" ] || continue
    body=$(<"$f") || continue
    case "$body" in
      *"\"sessionId\":\"$P_session_id\""*) ;;
      *) continue ;;
    esac
    case "$body" in
      *'"name":"'*)
        rest="${body#*\"name\":\"}"
        printf '%s' "${rest%%\"*}"
        return
        ;;
    esac
  done
}

seg_model() {
  local out='' name="$P_model" qual=''
  # "Opus 5 (1M context)" carries its variant in a parenthetical that costs a
  # lot of width; lift it out and dim it: "Opus 5 1M".
  case "$name" in
    *' ('*')')
      qual="${name##*(}"; qual="${qual%)}"
      name="${name% (*}"
      qual="${qual% context}"
      ;;
  esac
  local sname; sname=$(session_name)
  [ -n "$sname" ]   && out+="${CYAN}${sname}${RESET} "
  [ -n "$P_agent" ] && out+="${MAGENTA}${P_agent}${RESET} "
  out+="${BOLD}${name}${RESET}"
  [ -n "$qual" ]            && out+="${DIM}·${qual}${RESET}"
  [ -n "$P_effort" ]        && out+=" ${DIM}${P_effort}${RESET}"
  [ -n "$P_fast" ]          && out+=" ${YELLOW}⚡${RESET}"
  [ "$P_thinking" = "off" ] && out+=" ${DIM}no-think${RESET}"
  printf '%s' "$out"
}

seg_ctx_bar() {
  { [ -z "$P_ctx_pct" ] || [ "$P_ctx_pct" = "null" ]; } && return
  local p; p=$(to_int "$P_ctx_pct")
  local col; col=$(sev_color "$p")
  printf '%s' "${col}$(bar "$p" "$CTX_BAR_WIDTH") ${p}%${RESET}"
}

seg_limits() {
  local five seven out=''
  five=$(fmt_rate  '5h' "$P_five_pct"  "$P_five_reset"  18000  "$L5_known" "$L5_cap" "$L5_end")
  seven=$(fmt_rate '7d' "$P_seven_pct" "$P_seven_reset" 604800 "$L7_known" "$L7_cap" "$L7_end" "$L7_safe")
  [ -n "$five" ]  && out+="$five"
  [ -n "$seven" ] && { [ -n "$out" ] && out+=" $SEP "; out+="$seven"; }
  printf '%s' "$out"
}

seg_ctx() {
  { [ -z "$P_ctx_pct" ] || [ "$P_ctx_pct" = "null" ]; } && return
  local d="${FG}$(fmt_tokens "$P_ctx_used")${RESET}${DIM}/${RESET}${FG}$(fmt_tokens "$P_ctx_size")${RESET}"
  [ -n "$P_over200k" ] && d+=" ${YELLOW}!${RESET}"
  printf '%s' "${DIM}ctx${RESET} ${d}"
}

# Cumulative tokens, one glyph per class so all four fit where three words did:
#   ▼ fresh input   ▲ output   ✎ cache write   ↻ cache read
# Cache write and read are split out because they behave differently: a write is
# a one-off cost, a read is the cheap reuse that write bought.
#
# Triangles rather than ↑/↓ deliberately — the status line already spends ↑/↓ on
# git divergence and ⇡/⇣ on rate-limit pace, so each meaning keeps its own glyph.
# Measured context growth and, from it, when the window fills. Silent until two
# samples 45s apart exist, and silent again after a compaction resets growth.
seg_burn() {
  [ "$B_rate" -le 0 ] && return
  local out="${FG}$(fmt_tokens "$B_rate")/m${RESET}"
  if [ "$B_eta" -ge 0 ]; then
    local col="$FG"
    if   [ "$B_eta" -lt 600 ];  then col="$RED"
    elif [ "$B_eta" -lt 1800 ]; then col="$YELLOW"
    fi
    out+=" ${DIM}full${RESET} ${col}$(fmt_time "$B_eta" '~')${RESET}"
  fi
  printf '%s' "$out"
}

seg_tokens() {
  [ "$S_out" -eq 0 ] && [ "$S_inp" -eq 0 ] && [ "$S_cc" -eq 0 ] && return
  local out="${CYAN}▼$(fmt_tokens "$S_inp")${RESET}"
  out+=" ${GREEN}▲$(fmt_tokens "$S_out")${RESET}"

  # Cache gets its own labelled group: a written/read pair, then the hit rate —
  # the share of all input served from cache, which is the number that actually
  # tells you whether caching is doing its job.
  if [ "$S_cc" -gt 0 ] || [ "$S_cr" -gt 0 ]; then
    out+=" $SEP ${DIM}cache${RESET}"
    out+=" ${YELLOW}$(fmt_tokens "$S_cc")${RESET}${DIM}/${RESET}${BLUE}$(fmt_tokens "$S_cr")${RESET}"
    local total=$(( S_inp + S_cc + S_cr ))
    [ "$total" -gt 0 ] && out+=" ${BLUE}$(( S_cr * 100 / total ))%${RESET}"
  fi
  # Subagent transcripts are folded in; say so, since the parent's own
  # transcript alone would give a smaller figure.
  [ "$S_sub" -eq 1 ] && out+=" ${DIM}+sub${RESET}"
  printf '%s' "$out"
}

# Retained as an alias so an existing CCSL_ROW* referring to "session" still works.
seg_session() { seg_tokens; }

# How much longer the warm prompt cache has left. expires_at is a fixed point in
# time set by the last cache-touching request, not something that resets on its
# own — so with statusLine.refreshInterval configured, this segment counts down
# even while the session sits idle, and flips to "cold" once it lapses.
seg_cache() {
  { [ -z "$P_cache_exp" ] || [ "$P_cache_exp" = "null" ]; } && return
  local remain=$(( P_cache_exp - now ))
  if [ "$remain" -le 0 ]; then
    printf '%s' "${DIM}⏱ cold${RESET}"
    return
  fi
  local col="$GREEN"
  if   [ "$remain" -lt 120 ]; then col="$RED"
  elif [ "$remain" -lt 600 ]; then col="$YELLOW"
  fi
  printf '%s' "${DIM}⏱${RESET} ${col}$(fmt_time "$remain")${RESET}"
}

# Wall-clock time in session, without the cost figures.
seg_time() {
  [ "$P_dur_ms" -le 0 ] && return
  printf '%s' "${FG}$(fmt_time "$(( P_dur_ms / 1000 ))")${RESET}"
}

# Not in the default rows; add "cost" to a CCSL_ROW* to show spend.
seg_cost() {
  awk -v c="$P_cost_usd" 'BEGIN { exit !(c >= 0.005) }' 2>/dev/null || return
  printf '%s' "${GREEN}$(printf '$%.2f' "$P_cost_usd")${RESET}"
}

seg_git() {
  [ -z "$G_isrepo" ] && return
  [ -z "$G_branch" ] && return
  # "⎇ main*" instead of "git:(main*)" — same information, six fewer columns.
  local out="${DIM}⎇${RESET} ${CYAN}${G_branch}${RESET}"
  [ -n "$G_dirty" ] && out+="${YELLOW}*${RESET}"
  [ "$G_conflict"  -gt 0 ] && out+=" ${RED}!${G_conflict}${RESET}"
  [ "$G_untracked" -gt 0 ] && out+=" ${FG}?${G_untracked}${RESET}"
  [ "$G_stash"     -gt 0 ] && out+=" ${MAGENTA}~${G_stash}${RESET}"
  [ "$G_ahead"     -gt 0 ] && out+=" ${GREEN}↑${G_ahead}${RESET}"
  [ "$G_behind"    -gt 0 ] && out+=" ${RED}↓${G_behind}${RESET}"
  printf '%s' "$out"
}

seg_diff() {
  [ -z "$G_isrepo" ] && return
  local out=''
  [ -n "$G_ins" ] && out+="${GREEN}+${G_ins}${RESET}"
  [ -n "$G_del" ] && { [ -n "$out" ] && out+=' '; out+="${RED}-${G_del}${RESET}"; }
  printf '%s' "$out"
}

seg_pr() {
  [ -z "$P_pr_num" ] && return
  local out="${MAGENTA}PR #${P_pr_num}${RESET}"
  case "$P_pr_state" in
    APPROVED)          out+=" ${GREEN}✓${RESET}" ;;
    CHANGES_REQUESTED) out+=" ${RED}✗${RESET}" ;;
    REVIEW_REQUIRED)   out+=" ${YELLOW}…${RESET}" ;;
  esac
  printf '%s' "$out"
}

seg_commit() {
  [ -z "$G_isrepo" ] && return
  [ -z "$G_commit" ] && return
  printf '%s' "${DIM}${G_commit:0:$COMMIT_LEN}${RESET}"
}

seg_vim() {
  [ -z "$P_vim" ] && return
  printf '%s' "${BOLD}${P_vim}${RESET}"
}

seg_worktree() {
  [ -z "$P_worktree" ] && return
  printf '%s' "${MAGENTA}⌥ ${P_worktree}${RESET}"
}

seg_version() {
  [ -z "$P_version" ] && return
  printf '%s' "${DIM}v${P_version}${RESET}"
}

# ── assemble ──────────────────────────────────────────────────────────────────

build_row() {
  local spec="$1" row='' name piece
  local IFS=','
  for name in $spec; do
    name="${name// /}"
    [ -z "$name" ] && continue
    declare -F "seg_${name}" >/dev/null 2>&1 || continue
    piece=$("seg_${name}")
    [ -z "$piece" ] && continue
    [ -n "$row" ] && row+=" $SEP "
    row+="$piece"
  done
  printf '%s' "$row"
}

for spec in "$ROW1" "$ROW2" "$ROW3"; do
  line=$(build_row "$spec")
  [ -n "$line" ] && printf '%s\n' "$line"
done

exit 0
