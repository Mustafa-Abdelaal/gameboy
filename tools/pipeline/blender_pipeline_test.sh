#!/usr/bin/env bash
# Regression test for the Blender pipeline scripts, run on the private Kiana files.
# Usage: tools/pipeline/blender_pipeline_test.sh [--keep]
# Rebuilds every intermediate in tools/pipeline/_scratch/ (never touches the real Kiana files),
# prints PASS/FAIL per check, deletes _scratch at the end unless --keep. Exit 1 if any check fails.
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1
RUN=tools/blender/run_blender.sh
ORIG=assets/characters/kiana_honkai_impact.glb
MIXAMO="assets/_extras/kiana_body (2).fbx"
S=tools/pipeline/_scratch
for f in "$ORIG" "$MIXAMO"; do [ -f "$f" ] || { echo "SKIP: missing private file $f"; exit 2; }; done
rm -rf "$S"; mkdir -p "$S"
fails=0
check() {  # check "<name>" <python expression over d, true = pass> <json file>
  if python3 -c "import json,sys; d=json.load(open(sys.argv[3])); sys.exit(0 if eval(sys.argv[2]) else 1)" "$1" "$2" "$3" 2>/dev/null
  then echo "PASS  $1"; else echo "FAIL  $1"; fails=$((fails+1)); fi
}
ok() { if [ "$2" = 0 ]; then echo "PASS  $1"; else echo "FAIL  $1"; fails=$((fails+1)); fi; }

$RUN tools/blender/inspect_model.py "$ORIG" $S/insp.json --render-dir $S/r > $S/insp.log 2>&1; ok "inspect runs" $?
check "inspect: 7 far pieces (wings, cloak, hair)" "len(d['far_pieces'])==7" $S/insp.json
check "inspect: floating tail below the feet" "len(d['below_feet_pieces'])>=1" $S/insp.json
check "inspect: verdict needs_body_only" "d['verdict']['status']=='needs_body_only'" $S/insp.json
[ -f $S/r/front.png ] && [ -f $S/r/side.png ]; ok "inspect: front and side renders exist" $?

$RUN tools/blender/prep_for_mixamo.py "$ORIG" $S/kiana_body.fbx --body-only auto > $S/prep.log 2>&1; ok "prep runs" $?
check "prep: dropped 7, kept 29" "len(d['dropped'])==7 and len(d['kept'])==29" $S/kiana_body.prep.json
check "prep: height 1.8" "abs(d['final_height']-1.8)<0.01" $S/kiana_body.prep.json

# Mixamo's answer (made earlier by hand) is named like Mixamo names downloads: "<upload> (2).fbx"
cp "$MIXAMO" "$S/kiana_body (2).fbx"
$RUN tools/blender/attach_extras_to_rig.py "$ORIG" "$S/kiana_body (2).fbx" $S/out.glb > $S/attach.log 2>&1; ok "attach runs" $?
check "attach: 65 bones, 7 extras bound" "d['total_bones']==65 and d['extras_bound']==7 and d['ok']" $S/out.report.json
check "attach: found the prep sidecar by itself" "bool(d['prep_sidecar'])" $S/out.report.json
[ -s $S/out.glb ]; ok "attach: output glb exists" $?

$RUN tools/blender/inspect_model.py $S/out.glb $S/back.json > $S/back.log 2>&1; ok "output glb loads back in Blender" $?
check "output glb: rigged, 65 mixamo bones" "d['verdict']['status']=='already_rigged' and d['bone_count']==65 and d['bone_naming']=='mixamo'" $S/back.json

echo '{"5": "NoSuchBone"}' > $S/bad.json
$RUN tools/blender/attach_extras_to_rig.py "$ORIG" "$S/kiana_body (2).fbx" $S/bad.glb --overrides $S/bad.json > $S/bad.log 2>&1
[ $? -ne 0 ] && [ ! -f $S/bad.glb ]; ok "attach: a bad override bone fails with non-zero exit and no output" $?
$RUN tools/blender/inspect_model.py nothing.glb $S/x.json > $S/x.log 2>&1
[ $? -ne 0 ]; ok "inspect: missing file gives non-zero exit" $?

if [ "${1:-}" = "--keep" ]; then echo "(kept $S)"; else rm -rf "$S"; fi
[ $fails -eq 0 ] && echo "ALL PASSED" || echo "$fails CHECK(S) FAILED"
exit $((fails>0))
