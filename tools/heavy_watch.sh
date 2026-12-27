#!/usr/bin/env bash
# heavy_watch.sh: the watchdog of tools/heavy.sh. heavy.sh starts it with every job; you never start it yourself.
# Why: heavy.sh only looks at memory BEFORE a job starts. On 27 Dec 2026 Linux went from 3.6 GB free to 0.4 GB within
# 97 seconds, after the start, and stood still for four hours. Linux itself never stopped anything.
# One runs for the whole PC, and it ends by itself when no heavy job is left. Every 2 seconds it reads the free memory.
#   Under HEAVY_WATCH_MB (900) twice in a row: it stops the NEWEST job heavy.sh started, with everything that job started
#   (asks first, forces after 3 seconds). A job that holds under HEAVY_WATCH_MIN_MB (50) of Linux memory is passed over:
#   stopping it frees nothing (a Windows job, for example).
#   Then it waits for the memory to come back. Still low after HEAVY_WATCH_PATIENCE (10) seconds: the next newest job goes.
# It only touches jobs written down in <queue folder>/jobs, by process number AND start time, because numbers get reused.
# What it did is in ~/.cache/gameboy-watchdog.log. It also measures each job's memory for heavy.sh, which writes the peaks down.
# The loop starts no other programs: starting one can hang when memory is gone. Replace this file with mv, never edit it in place.

main() {
S="${HEAVY_QUEUE_DIR:-/dev/shm/gameboy-queue}"; jobs="$S/jobs"; mkdir -p "$jobs"
LIMIT=${HEAVY_WATCH_MB:-900}; MIN_MB=${HEAVY_WATCH_MIN_MB:-50}; PATIENCE=${HEAVY_WATCH_PATIENCE:-10}
MEMINFO="${HEAVY_MEMINFO:-/proc/meminfo}"; log="${HEAVY_LOG_DIR:-$HOME/.cache}/gameboy-watchdog.log"; mkdir -p "${log%/*}"
cd / || exit 1
exec 9>"$S/watch.lock"; flock -n 9 || exit 0
exec 5<> <(:)   # an empty pipe: reading it with a time limit is a pause that starts no program
shopt -s nullglob
declare -A sum=() peak=() lowest=() live=()
known=(); stopping=""; low=0; idle=0; told=0
while :; do
  mem; look; note_peaks
  if [ ${#live[@]} -eq 0 ]; then
    idle=$((idle + 1))
    if [ $idle -ge 3 ]; then
      # Let go first, then look once more: a job that starts right now either is seen here or gets its own watchdog.
      flock -u 9; look
      [ ${#live[@]} -eq 0 ] && exit 0
      flock -n 9 || exit 0
      idle=0
    fi
  else idle=0; fi
  if [ "$avail" -lt "$LIMIT" ]; then low=$((low + 1)); else low=0; told=0; fi
  [ $low -ge 2 ] && [ ${#live[@]} -gt 0 ] && stop_newest
  pause 2
done
}

pause() { read -r -t "$1" -u 5; }
say() { printf '%(%F %T)T %s\n' -1 "$1" >> "$log"; }
mem() { local k v _; while read -r k v _; do [ "$k" = MemAvailable: ] && { avail=$((v / 1024)); return; }; done < "$MEMINFO"; }
# started=<start time of process $1>, empty when it is gone
start_of() { local l="" f; started=""; read -r -d '' l < "/proc/$1/stat"; [ -n "$l" ] || return 1; f=(${l##*) }); [ "${f[0]}" != Z ] || return 1; started=${f[19]}; }

# Looks at every process once: which jobs live, which processes belong to each (member), how much memory each job holds (sum, MB).
look() {
  local d p q l f r id s
  parent=(); start=(); pages=(); root=(); member=(); live=(); sum=()
  for d in /proc/[0-9]*; do
    l=""; read -r -d '' l < "$d/stat"; [ -n "$l" ] || continue
    f=(${l##*) }); [ "${f[0]}" = Z ] && continue
    p=${d#/proc/}; parent[p]=${f[1]}; start[p]=${f[19]}; pages[p]=${f[21]}
  done
  for r in "$jobs"/*.job; do
    id=${r##*/}; id=${id%.job}; IFS=. read -r p s _ <<< "$id"
    if [ "${start[p]:-}" = "$s" ]; then live[$id]=$s; root[p]=$id; sum[$id]=0
    else   # over, or an old note whose number now belongs to something else. Its own heavy.sh tidies up, unless that died too.
      l=""; read -r q l _ < "$r"
      [ -n "$l" ] && [ "${start[q]:-}" != "$l" ] && rm -f "${jobs:?}/${id:?}.job" "${jobs:?}/${id:?}.peak" "${jobs:?}/${id:?}.stopped"
    fi
  done
  [ -n "$stopping" ] && sum[$stopping]=0
  for p in "${!parent[@]}"; do
    [ "$p" = $$ ] && continue
    q=$p; id=""
    while [ "${q:-0}" -gt 1 ]; do
      id=${root[q]:-}; [ -n "$id" ] && break
      # one we saw in a job before still belongs to it after its parent ended
      l=${known[q]:-}
      if [ -n "$l" ] && [ "${l%% *}" = "${start[q]:-}" ] && [ -n "${sum[${l#* }]:-}" ]; then id=${l#* }; break; fi
      q=${parent[q]:-0}
    done
    [ -n "$id" ] || { unset "known[p]"; continue; }
    known[p]="${start[p]} $id"; member[p]=$id; sum[$id]=$((sum[$id] + pages[p]))
  done
  for id in "${!sum[@]}"; do sum[$id]=$((sum[$id] / 256)); done   # memory comes in pages of 4 KB
}

note_peaks() {
  local id
  for id in "${!live[@]}"; do
    if [ -z "${peak[$id]:-}" ]; then
      peak[$id]=-1; lowest[$id]=$avail
      [ -f "$jobs/$id.peak" ] && read -r "peak[$id]" "lowest[$id]" < "$jobs/$id.peak"
    fi
    if [ "${sum[$id]}" -gt "${peak[$id]}" ] || [ "$avail" -lt "${lowest[$id]}" ]; then
      [ "${sum[$id]}" -gt "${peak[$id]}" ] && peak[$id]=${sum[$id]}
      [ "$avail" -lt "${lowest[$id]}" ] && lowest[$id]=$avail
      echo "${peak[$id]} ${lowest[$id]}" > "$jobs/$id.peak"
    fi
  done
}

# Sends signal $1 to every process of the job being stopped. The start time is read again just before.
signal() {
  local p n=0
  for p in "${!member[@]}"; do
    [ "${member[p]}" = "$stopping" ] || continue
    n=$((n + 1)); start_of "$p" && [ "$started" = "${start[p]}" ] && kill "-$1" "$p"
  done
  [ $n -gt 0 ]
}

stop_newest() {
  local id pick="" newest=-1 i what=""
  for id in "${!live[@]}"; do
    [ "${sum[$id]}" -ge "$MIN_MB" ] && [ "${live[$id]}" -gt "$newest" ] && { newest=${live[$id]}; pick=$id; }
  done
  if [ -z "$pick" ]; then
    [ $told = 0 ] && say "LOW $avail MB available (limit $LIMIT), but no heavy job holds $MIN_MB MB or more: nothing to stop"
    told=1; return
  fi
  read -r _ _ what < "$jobs/$pick.job"
  echo "$avail" > "$jobs/$pick.stopped"
  say "STOP $avail MB available (limit $LIMIT): stopping the newest job, process ${pick%%.*}, holding ${sum[$pick]} MB: $what"
  stopping=$pick
  for i in 1 2 3 4 5 6; do signal TERM || break; pause 0.5; look; done
  if signal KILL; then
    say "KILL process ${pick%%.*} did not end within 3 seconds, forced"
    for i in {1..50}; do pause 0.2; look; signal KILL || break; done
  fi
  rm -f "${jobs:?}/${pick:?}.stopped"   # tells the waiting heavy.sh that the whole job is gone
  stopping=""; i=0; mem
  while [ "$avail" -lt "$LIMIT" ] && [ $i -lt "$PATIENCE" ]; do pause 1; mem; i=$((i + 1)); done
  say "AFTER $avail MB available"
  low=0; told=0
}

main "$@"; exit
