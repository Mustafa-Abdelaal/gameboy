#!/usr/bin/env bash
# From a filled shot card to an ultimate in the game. Usage (all of it: tools/ult/ult.sh --help):
#   tools/ult/ult.sh <id> card     checks every row of the card and says how to fix each fault
#   tools/ult/ult.sh <id> body     makes the body clip from the card, checks it, saves it, writes it into the skin
#   tools/ult/ult.sh <id> camera   writes the camera from the S rows
#   tools/ult/ult.sh <id> wire     writes the timeline, the effects and the skin lines from all rows (and the camera)
#   tools/ult/ult.sh <id> watch    films it in the real battle, answers yes or no, writes the picture strip
#   tools/ult/ult.sh <id> unwire   puts back what was there before
# The card is pipeline/<id>/forms/<Name>.form.md with KIND: ultimate; name it as the last word when there are two.
exec python3 "$(dirname "${BASH_SOURCE[0]}")/ult.py" "$@"
