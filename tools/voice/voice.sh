#!/usr/bin/env bash
# A hero's spoken lines and their mouth. Usage: tools/voice/voice.sh <hero> lines|say|check|pick|mouth|wire   (--help for all of it)
exec python3 "$(dirname "${BASH_SOURCE[0]}")/voice.py" "$@"
