#!/usr/bin/env bash
# Wakes the coordinator when a background agent may be stuck.
# Usage: tools/agent_watch.sh <agent-output-file>...   (run in the background; exits with a report)
# Exits when: an agent wrote nothing for QUIET_MIN, a Godot/test process is older than HANG_MIN,
# or CHECK_MIN passed (a routine check-in). It only reports; it never stops anything.
QUIET_MIN=${QUIET_MIN:-15} HANG_MIN=${HANG_MIN:-30} CHECK_MIN=${CHECK_MIN:-30}
start=$(date +%s)
while true; do
	sleep 60
	now=$(date +%s)
	for f in "$@"; do
		# a wrong file name broke the sum below, which ended the loop without a word
		changed=$(stat -L -c %Y "$f" 2>/dev/null) || { echo "MISSING: $f"; exit 0; }
		quiet=$(( (now - changed) / 60 ))
		(( quiet >= QUIET_MIN )) && { echo "QUIET ${quiet}m: $(basename "$f" .output)"; exit 0; }
	done
	# only real Godot processes: a job waiting in line in heavy.sh is old but not hung
	hung=$(ps -eo pid,etimes,args | awk -v m=$((HANG_MIN * 60)) '$2 > m && /[G]odot_v4|[G]dUnitCmdTool/ && !/heavy\.sh|awk/')
	[[ -n $hung ]] && { printf 'LONG-RUNNING:\n%s\n' "${hung:0:600}"; exit 0; }
	(( (now - start) / 60 >= CHECK_MIN )) && { echo "CHECK-IN after ${CHECK_MIN}m: agents still writing"; exit 0; }
done
