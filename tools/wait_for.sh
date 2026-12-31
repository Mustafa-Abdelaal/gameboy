#!/usr/bin/env bash
# wait_for.sh <done-file> [seconds]
#
# For a helper whose heavy job is running in the background. It returns when the
# done-file appears (the job wrote its exit code there), or when the time is up
# (270 seconds if not given). The helper calls it again and again instead of
# ending its turn, because a helper that stops for more than 5 minutes pays to
# have its whole conversation read in again when it wakes.
#
# Start the job like this (N is the helper's folder number):
#   rm -f ~/.cache/helper-N-job.done ~/.cache/helper-N-job.pid
#   ( echo $BASHPID > ~/.cache/helper-N-job.pid; tools/heavy.sh <command> > ~/.cache/helper-N-job.log 2>&1; echo $? > ~/.cache/helper-N-job.done ) &
# With the .pid file, an old done-file is not taken for this job's, and a job that died prints GONE (exit 1).
# Then, when no other work is left, with the Bash time limit set to 290000:
#   tools/wait_for.sh ~/.cache/helper-N-job.done 270
#
# Trial on 31 December 2026 (docs/research/2026-12-31/setup-upgrades.md, upgrade 1).
set -u
if [ $# -lt 1 ]; then
  echo "usage: tools/wait_for.sh <done-file> [seconds]" >&2
  exit 2
fi
end=$(( $(date +%s) + ${2:-270} ))
pidfile="${1%.done}.pid"
# Finished: the done-file is there and is not older than this job's pid file.
ready() { [ -s "$1" ] && ! [ "$pidfile" -nt "$1" ]; }
# Died: the job's process is gone (checked before "ready" below, as it writes the done-file first).
gone() { [ -s "$pidfile" ] && ! kill -0 "$(cat "$pidfile")" 2>/dev/null; }
while ! ready "$1" && ! gone && [ "$(date +%s)" -lt "$end" ]; do sleep 5; done
dead=0; gone && dead=1
if ready "$1"; then
  echo "DONE exit=$(cat "$1")"
elif [ $dead = 1 ]; then
  echo "GONE: the job ended without writing $1; read its log"
  exit 1
else
  echo "STILL RUNNING"
fi
