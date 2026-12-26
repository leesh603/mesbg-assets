# Last War Band · Godot Web

Open `game/project.godot` with Godot 4.6.2. The existing root browser game and the separate JavaScript previews have independent saves and rendering code.

## Play

* 원정 opens the camp, 원정 지도 the chapter map. Choose 지휘관 변경 before the first victory. 병력 영입 and the member cards manage the squad and reserves. Filter recruits by faction with the arrows.
* On the map pick a connected node, deploy, win, take one of three spoils. Stops are 야영, 상인 and 사건. Three defeats return the band to the start of the chapter.
* In battle select a destination or enemy, then confirm by tapping again or with the action bar. Selecting an enemy shows the ground it can strike. Each hero has one heroic act per battle. Red hexes are the next boss attack. The upper-left objective pauses combat. Leaving mid-battle returns to the last camp.
* 진영 전투 opens a separate four-faction match. 도트 도감 compares the registered poses and steps through eight poses. Tap the faction title to jump to a company, or 원화 to inspect the original 19. The comparison uses the original foot or mounted Glorfindel as the scale reference.
* In deployment and battle use pinch, wheel or the side controls to zoom from 80% to 300%. Drag to pan when enlarged. Tap the percentage to reset. In portrait the game rotates the field and remaps touch coordinates. Browser fullscreen and orientation lock depend on platform support and may require a gesture.

## Art direction

The original Glorfindel on foot and horseback are the visual standard. Use five head lengths for an adult human or elf, about 75 pixels upright with a 15-pixel head, and 96 pixels for the mounted reference. Preserve species differences. Compare at native size and nearest-neighbor magnification. Match outline weight, shadow clusters and glints on metal. Check the shoulder, elbow, hand and weapon as one connected silhouette at each pose. Inspect the reins, rider seat, hooves and leg colours through both steps. Use drawn poses and avoid interpolating missing movement. The field packer checks the original two rows against the approved decoded pixels. The web build writes idle.png and attack.png from the exported sprite sheets for direct comparison.

## Data and art

Run `node last-band/import.cjs` in the repository root. The importer uses the original unit definitions, additional tables, prices, troop careers, growth, relics, stage generator and base reward formula. The map and atlas packer uses Node with `sharp`. The compiled Godot assets are checked in. Run `node last-band/draw-sprites.cjs` with `pngjs` after changing the hand-registered poses in `company-poses.cjs`. The sprite art order must match ORIGINAL in battle.gd. The images in art are source sheets. Only the indexed rectangles are exported. Edited rider and berserker sheets supersede the corresponding earlier drawings on the paired sheets.

The 510 enabled profiles include 296 good and 214 evil entries. All 38 factions use the new field sprites. There are 68 shared pose sets including the original 19. The other 491 profiles use unit and faction palettes based on the earlier artwork. Characters sharing a set also share silhouettes and weapon poses. Some special gear is represented by the closest class.

The build runs `node last-band/pack-field.cjs` (sharp and pngjs) to assemble 62 pages from the indexed source sheets in art/field and original poses. Edit field-poses.cjs for pose registration and field-kits.cjs for assignments. Keep the original Glorfindel rows intact and compare new poses beside them before release.

The 18 maps are backgrounds. Bosses, missions and the 25 relics use simplified tactical rules. The original's network modes, old saves and account state have not been ported.

Twelve one-use items live in `game/supplies.gd` (eight to a bag, 2 action points each). `game/glow.gd` with `spells.png` and `vignette.png` holds spell effects, scorch marks and weather; `python3 last-band/spells.py` redraws both sheets.

## Controls

Drag from the acting fighter to a hex or an enemy to give an order; release over the HUD to cancel. Tap twice does the same. Hold a fighter for the detail window, hold the screen during enemy turns to fast-forward, drag empty ground to pan, pinch to zoom. A step can be taken back until an attack, item, act or captured point. Desktop: 1-6 actions, Enter confirm, Space end turn, Z take back, Esc cancel, right click cancel, wheel zoom.

`node last-band/import-legacy.cjs` refreshes hero acts, bonds and gear prices from the original game. `python3 last-band/strikes.py`, `terrain.py` and `icons.py` redraw the effects, obstacles and icons.

## Verification

From the repository root, set GODOT to the 4.6.2 executable with web templates installed.

```sh
bash last-band/build.sh /tmp/warband-web
cd last-band/game
"$GODOT" --headless --script ../test.gd
"$GODOT" --headless --fixed-fps 60 --script ../check-gallery.gd
"$GODOT" --headless --script ../run-test.gd
```

Serve the resulting web directory over HTTP or HTTPS. The build script pairs the pack with the project's single-threaded web runtime in lwb2. Check the logs for script errors and the final PASS lines. The continuous test uses a fixed seed, purchases within the gold and deployment budgets, and separate QA save slots.
