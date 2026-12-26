# Last War Band · Godot Web

Open `game/project.godot` with Godot 4.6.2. The existing root browser game and the separate JavaScript previews have independent saves and rendering code.

## Play

* 야영지 opens the saved expedition. Choose 지휘관 변경 before the first victory. 병력 영입 and the member cards manage the field squad and reserves. 구판 포함 reveals additional units with legacy art.
* 출전 배치 lets you select a friendly unit and then a blue hex. 전투 시작 confirms the formation. Select a destination or enemy, then confirm by tapping again or using the action bar. The upper-left objective pauses combat. Victory saves the next encounter. Leaving mid-battle returns to the last camp.
* 즉시 전투 opens a separate four-faction match. 도트 도감 compares the registered poses and steps through the eight source drawings for each character.

## Data and art

Run `node last-band/import.cjs` in the repository root. The importer uses the original unit definitions, additional tables, prices, troop careers, growth, relics, stage generator and base reward formula. The map and atlas packer uses Node with `sharp`. The compiled Godot assets are checked in. Run `node last-band/draw-sprites.cjs` with `pngjs` after changing the hand-registered poses in `company-poses.cjs`. The sprite art order must match SHOWCASE in battle.gd. The images in art are source sheets. Only the indexed rectangles are exported. Edited rider and berserker sheets supersede the corresponding earlier drawings on the paired sheets.

The 510 enabled profiles include 296 good and 214 evil entries. 19 have bespoke battle sprites. All four faction presets and the first ten standard encounters use these sprites. Further enemies and opt-in classic recruits can use the legacy thumbnail atlas. The 18 maps are backgrounds. Obstacles, bosses, missions, healing between encounters and the limited selection of eight relics use simplified tactical rules. The full browser inventory, story events, network modes, old saves and account state have not been ported.

## Verification

From the repository root, set GODOT to the 4.6.2 executable with web templates installed.

```sh
bash last-band/build.sh /tmp/warband-web
cd last-band/game
"$GODOT" --headless --script ../test.gd
"$GODOT" --headless --script ../run-test.gd
```

Serve the resulting web directory over HTTP or HTTPS. The build script pairs the pack with the project's single-threaded web runtime in lwb2. Check the logs for script errors and the final PASS lines. The continuous test uses a fixed seed, purchases within the gold and deployment budgets, and separate QA save slots.
