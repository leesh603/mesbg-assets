#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
timeout 10 node tools/work-session.cjs status
node last-band/check-import.cjs
node last-band/import.cjs
node last-band/preview/foot-fire.cjs
node last-band/pack-lances.cjs --check
node last-band/pack-field.cjs
node last-band/check-art.cjs
node last-band/pack-scenery.cjs --check
out=${1:-/tmp/bandweb}
mkdir -p "$out"
out=$(realpath "$out")
mkdir -p "$out/score"
cp last-band/score/*.mp3 "$out/score/"
cp last-band/game/manifest.webmanifest "$out/"
node last-band/preview.cjs "$out"
node last-band/roster.cjs "$out"
node last-band/pages.cjs "$out"
cp lwb2/index.{js,wasm,audio.position.worklet.js,audio.worklet.js} "$out/"
cd last-band/game
timeout 60 "${GODOT:-godot}" --headless --import
timeout 60 "${GODOT:-godot}" --headless --export-pack Web "$out/index.pck"
node - "$out" <<'JS'
const fs = require('fs'), dir = process.argv[2]
const cfg = JSON.parse(fs.readFileSync('../../lwb2/index.html','utf8').match(/const cfg=(.*),L=/)[1])
cfg.fileSizes['index.pck']=fs.statSync(dir+'/index.pck').size
fs.writeFileSync(dir+'/index.html',fs.readFileSync('shell.html','utf8').replace('$GODOT_CONFIG',JSON.stringify(cfg)).replace('$GODOT_HEAD_INCLUDE','').replace('$GODOT_URL','index.js'))
JS
