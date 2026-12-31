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
#   rm -f ~/.cache/helper-N-job.done
#   ( tools/heavy.sh <command> > ~/.cache/helper-N-job.log 2>&1; echo $? > ~/.cache/helper-N-job.done ) &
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
while [ ! -s "$1" ] && [ "$(date +%s)" -lt "$end" ]; do sleep 5; done
if [ -s "$1" ]; then
  echo "DONE exit=$(cat "$1")"
else
  echo "STILL RUNNING"
fi
