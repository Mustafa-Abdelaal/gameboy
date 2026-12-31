#!/usr/bin/env bash
# Rebuild the Star Rail asset map after a game update (old block names stop existing). Run from WSL: hsr_map_build.sh <map name>
ASE=/mnt/c/Users/Mustafa/Downloads/AnimeStudio-net10-76234e9f6f5a839504f41f9612719529fe2309a5
cd "$ASE" || exit 1
./AnimeStudio.CLI.exe 'E:\Games\Star Rail\Games\StarRail_Data\StreamingAssets\Asb\Windows' 'F:\Projects\gameboy\inbox\hsr_enemies_run\_map_out' \
  --game SR --map_op AssetMap --map_type MessagePack --map_name "$1" | grep -vE "^\[?(Info|Verbose)?\]? *(Loading|Processing|\[)" | tail -40
ls -l "/mnt/f/Projects/gameboy/inbox/hsr_enemies_run/_map_out/$1.map"
