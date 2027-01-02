# Last Warband web release — read first

For the Godot game at `/warband/`, read **PUBLIC SITE NOW RUNS THIS BRANCH** and the latest release notes below before each build. Build `last-band/` from the current `last-warband-sprites` branch. Publish only the resulting `warband/` directory on `main`. Preserve `warband/fonts/ringbearer.zip` and check the remote heads before pushing.

The older battlefield branch below belongs to a separate task. Reusing the old `web110` export would roll back the current game interface, rules and sounds.

# Battlefield task — 2026-10-23

Repository: `leesh603/mesbg-assets`. Branch: `feat/battlefield-motion-audio-20261022`.
Base main: `e34452f19f502e72d3ff055829514f5719f1d466`.
Recovered remote implementation: `eadeab33e0a509f3475f9753144c312c44db4221`.
The recovered local game, world-art module and index match this remote commit exactly.

## Implemented

- Weapon-dependent preparation, attack and recovery; planted bases and temporary painted-body motion.
- Bow release, flight and impact sounds follow their corresponding visual beats; fast play suppresses redundant flight audio.
- All 27 region profiles use cached atmosphere during terrain rebuild. Existing terrain art, collision, bridges and unit depth rules are preserved.
- Regional OST continues during movement, shooting and melee. Orthanc uses the dark-region music; boss encounters use the encounter track.
- Dry bridges no longer create shallow-water ripples.

## Verified

2026-10-23: 23 combat/audio/terrain/campaign tests passed, including all 27 regions, five progress steps and three ground-unit sizes, and full AI battles on river/chasm/forest maps. Existing online build and source are synchronized.

## Environment

The shared 32 GiB disk reached 100% usage. About 3.1 GB of obsolete partial deployment archives were removed; source trees, commits and complete deliverables were retained. Other concurrent tasks also use this machine, so free space must be checked again before a large operation.

Use `node tools/work-session.cjs status`; use online-only builds and a single browser. The optional `verify` command writes a result after every step, streams progress and bounds every child process. It exits on failures rather than silently restarting.

## Final verification checkpoint — 2026-10-23

The implementation at `793ccdc739727165e3363076f4f12d20492adc37` and its source/index Git blob hashes were verified. The online-only rebuild reproduces the remote files exactly.

- Syntax, build and 23 combat/audio/terrain/campaign checks passed.
- Headless Chromium, Phaser Canvas: 27 regions at 1280×900 and 390×844 (54 layouts), six weapon/mount/monster fixtures on each viewport (12), and four decoded regional/boss tracks through three battle phases on each viewport (24 continuity checks). Page errors and HTTP errors: zero.
- The browser fixtures exercise real engine rendering and audio; full ordinary AI battles are separately covered by the campaign tests. This is browser mobile emulation, not a physical-phone performance measurement.
- Reports and eight screenshots are in `reports/battlefield-20261023/`; reproduce with `node tests/battlefield-browser.cjs`. Playwright must be installed. `CHROMIUM_PATH` selects an existing browser. `RESUME_BROWSER=1` reuses successful checks only when the candidate fingerprint still matches.

The shared disk filled again, and an earlier browser process hit the cgroup OOM limit. Two reproducible temporary deployment archives were removed only after every regular member matched retained source files (1,700 files per archive), recovering approximately 251 MiB disk and 251 MiB shared memory. No source tree or commit was deleted. The successful browser pass uses a single browser, Canvas rendering, no persistent disk cache and the configured HTTPS proxy. Other tasks can still exhaust this shared machine.

## Next step

PR #49 already exists. Preserve these verified results on its existing branch, merge within the user's existing authorization, and verify the Pages deployment and served source.

## Remaining original scope

Newly redrawn battlefield artwork and newly composed regional music are not complete and are not part of this implementation. The earlier session recorded that new music generation required a paid provider plan; no new compositions were generated. This checkpoint restores existing regional OST routing and improves lighting/combat presentation. Do not describe the full art/music renewal as complete.


## Last War Band sprite prototype

Separate branch `last-warband-sprites` from 9e427549. Open last-band/game/project.godot in Godot 4.6.2. Run `bash last-band/build.sh` from the repository for the single-thread Web build in /tmp/bandweb. Uses the existing lwb2 engine binaries. Serve that directory over HTTP. Run `godot --headless --path last-band/game -s ../test.gd` after import.

Verified 268 game.js profiles, 50 headless duels and Chromium WebGL including touch at 844×390 through support selection and round two. Two animated leads only. The remaining profiles supply support dice. The intent cycle, support cooldown and simplified wound rolls are prototype rules. No live deployment. Next check actual iOS Safari and refine animation continuity before expanding the cast.

## Last War Band hex tactics

Continued on last-warband-sprites. The previous duel is superseded by a 12 × 8 odd-row tactical map. Five allies, six enemies, six AP per activation. Select an empty hex or an enemy twice to commit. Move costs one AP per step. Attack costs three and ends activation. Guard costs two and ends activation. The top row selects units for inspection or targeting. Two commander supports are picked from the previous roster. A support adds a duel die and may raise Fight on the first commander attack. This is a simplified adaptation. The screenshot references supplied in chat informed composition. Steam store access was blocked.

Godot 4.6.2 passed 24 seeded autoplay battles, path, occupancy, odds, AP and ranged checks. Chromium 1280×720 recorded manual and auto play. 844×390 touch simulation confirmed movement preview, two-step movement, attack confirmation and next turn. Existing build and test commands above still apply. No public deployment. Next QA on hardware should check touch targeting of overlapping units and readability of the action bar on iOS.

## Wider hex map and pixel sprites

Branch `last-warband-sprites`. The board now has 17 × 11 cells. Both maps use the same new formation. The original top-view tokens informed colors and equipment only. To regenerate the side-facing atlas with the existing pngjs dependency, run `node last-band/draw-sprites.cjs`. Rows follow the art IDs in battle.gd. Each row contains two idle frames, two walking frames, wind-up, strike, recovery, hit and guard. The large sheets remain in source history and are excluded from the Web pack.

Verified the 187 center coordinates, neighbor distances, attack paths and 24 seeded Godot 4.6.2 autoplay battles through completion. Chromium WebGL at 1280×720 and touch emulation at 844×390 confirmed movement, attack and activation handoff. Next check actual phone tap accuracy in closely spaced formations. No live deployment.

## Pixel character art and motion preview

On last-warband-sprites the 17 × 11 skirmish now uses seven new eight-pose characters. Run `node last-band/draw-sprites.cjs` to register the four sheets in last-band/art/ onto the 144 × 96 cells of game/band.png. Atlas order is idle, stride, extension, hit, guard, preparation, recovery, leap. The 16 timing steps reuse these poses. Open the lower left portrait to inspect all seven at 4× magnification. The stage pauses combat and reuses its attack and effects code.

Godot 4.6.2 checks passed for atlas dimensions, all seven stage mappings, resumption and 24 seeded battles. Chromium WebGL at 1280 × 720 recorded the stage and combat. Touch emulation at 844 × 390 opened and closed the viewer and resolved a melee turn. Next QA is on physical iOS hardware. No production deployment.

## Miniature proportions and portraits

On last-warband-sprites all 56 combat poses now follow the equipment and heraldry of the seven matching assets/mesbg/tokens designs. The figures have adult proportions and subdued weapon effects. Run `node last-band/draw-sprites.cjs` to produce both band.png and the separate 72 px portraits.png strip from the four paintings. The 17 × 11 board and combat rules are unchanged.

Godot 4.6.2 passed the atlas and portrait checks, seven viewer mappings and 24 seeded skirmishes. Chromium WebGL at 1280 × 720 recorded all seven characters and combat. At 844 × 390 touch emulation opened the viewer, selected the Witch-king, returned and completed a melee turn. Next check the new silhouettes and portrait legibility on a physical iPhone in landscape. No production deployment.

## Five-head pixel sprites

The approved character direction is five heads tall in the standing pose. Keep the source equipment, dark outlines and flat pixel clusters. Use 13 to 15 dots from skull to chin and 65 to 75 dots from skull to sole. Reserve separate space for spikes, raised weapons and flags. The atlas builder checks these proportions and uses the same limited palette for all eight poses of each character and its HUD portrait. Run `node last-band/draw-sprites.cjs` to rebuild both sprite textures.

Checked 56 cells for opaque dots, clean margins and a single connected silhouette in each. Godot 4.6.2 passed the seven viewer mappings and 24 seeded battles. The Chromium WebGL recording at 1280 × 720 covers the seven character previews and battle. At 844 × 390 touch emulation opened and closed the preview and completed a melee turn. Next check the five-head sprites on an actual iPhone in landscape. No production deployment.

## Glorfindel on foot and mounted

Both existing Rivendell profiles have eight new poses each plus separate portraits. Run `node last-band/draw-sprites.cjs` to rebuild the nine-row atlas with 160 × 120 cells and the foot pivot at (80, 114). The foot model stands 75 pixels tall. The mounted model uses the same 15 pixel head and reaches 96 pixels including the horse. The default commander is Glorfindel on foot. Before spending AP, 지휘관 선택 offers both versions and Imrahil. The lower left portrait opens the full nine-character preview. The two forms use the existing roster stats and movement rules.

Validated opaque pixels, margins and one connected silhouette in all 72 cells. Godot 4.6.2 passed all nine viewer mappings, deployment and support checks, and 24 skirmishes across the three commanders. Recorded both forms and a mounted attack on Chromium WebGL at 1280 × 720. Touch emulation at 844 × 390 selected mounted Glorfindel and resolved melee. Next check the mounted silhouette at adjacent hexes on a physical phone. No production deployment.

## Free movement and Fell Beast preview

Run `node last-band/preview/build.cjs /tmp/free-move.html` to package the standalone training ground with its own art and font. The existing Godot battle and deployment rules remain unchanged. Compare 25 mm and 25/3 mm grid spacing or hide the grid. Only the fine grid offers optional centre snapping. Circle contact is continuous. The mounted Witch-king uses the original on-foot sprite over a separate four-frame Fell Beast with a 60 mm base. The prototype lets flight cross occupied ground and requires clear landing space. It ends at contact without resolving damage.

Verified in Chromium at 1200 × 660 and touch emulation at 844 × 390. Confirmed free and snapped destinations, foot passage and cavalry obstruction at a 30 mm gap, airborne crossing, contact, and 1,500 randomized legal endpoints. Next evaluate the three grid settings on a physical phone before porting any chosen rules to Godot. No production deployment.

## Hex footprints and mounted rider

The standalone training ground now uses complete rings of small hexes, replacing the free-movement prototype. Run `node last-band/preview/build.cjs /tmp/hex-field.html`. The 25/40/60 mm profiles use 7/19/37 hexes at widths 3/5/7. The new four-frame Witch-king and Fell Beast art includes a seated rider, saddle and reins drawn together with the mount.

`node last-band/preview/test.cjs` verified footprint intersections, clearance, ground vs airborne movement, contact and 6,321 paths. Chromium mouse at 1200 × 660 and touch emulation at 844 × 390 verified infantry passage, the cavalry stop at width 3 and passage at width 5, and a legal flying landing. Next soften the visible hex grid and compare the same scenarios with overlays hidden. The Godot game and production site are unchanged.

## Forest view with optional tactical overlays

The training ground starts in 전장. Shadows and gold selection marks leave the terrain visible. Hover with a mouse or hold a touch to see the path, stopping area and blocking unit. 격자 shows all footprints with the fighters, and 점유 칸 isolates the numbered hexes. The three modes share the same movement logic.

Compared 4,112 route and endpoint results per view in Chromium with identical results. Checked hover, view changes and the four passage/landing scenarios at 1200 × 660 with mouse and 844 × 390 with touch emulation. Recorded a 16-second demo. Next check hold-to-preview and wing visibility on a physical landscape iPhone before porting the selected display and movement rules to Godot. No production deployment.

## Light chamfron and burning sword

Run `node last-band/preview/build.cjs /tmp/helm.html --fell` to open the portable training ground with the mounted Witch-king selected. Omitting the flag keeps the infantry opening. The original four-pose painting remains intact. The atlas builder shades the folded membranes and ribs in muted beige, with cool grey skin and pale wing highlights. The low-profile steel brow and nose guard follow each eye. A separate 8-frame flame layer anchors at the cutting edge in all four poses and runs independently of the wing cycle.

Verified 20 left/right flame samples in Chromium, plus contact and a legal 37-hex landing at 1200 × 660 and 844 × 390 touch emulation. Inspected the flying and extended-bite poses. All 6,321 geometry routes passed. Next check the readability of the narrow helmet and fire on a physical phone at landscape size. No Godot battle or production deployment changes.

## Flight and Glorfindel locomotion

The training ground uses height and travel curves for the Fell Beast. Short flights stay low. Long flights climb past the top edge with a moving wing shadow, then descend into a dust burst before a contact bite. Ground occupancy, 37-hex landing and combat distances are unchanged. Rebuild with `node last-band/preview/build.cjs /tmp/flight.html --fell`.

Run `node last-band/stride.cjs` after rebuilding band.png. The Godot battle, character viewer and portable demo use the same 16-frame foot and mounted gait rows. The extra mounted standing frame uses the same ivory and hoof colours as all four moving legs. Playback follows distance. Godot uses 0.62 and 0.42 seconds per hex respectively at normal speed. Other combatants retain their previous timings.

Verified the full gait and standing leg colours, 6,321 movement paths, flight height and landing, and mouse and touch orders at 1200 × 660 and 844 × 390 in Chromium. Godot 4.6.2 passed script checks, scene startup and 24 seeded skirmishes. Inspected a WebGL export recording of both forms and a mounted attack. Next check the cadence on a landscape phone and review the flying prototype before porting flight to the main game. No production deployment.

## last-band HUD — 2026-12-26

`last-band/game/hud.gd` now owns all battle panels and their touch areas (`press()`); add or move HUD there, not in `battle.gd`. HUD rects use the real screen edges `L/R/T/B` because the stretch aspect is `expand`; board coordinates stay 1280x720 and `battle.gd` offsets itself by `hud.measure()`. `test.gd` checks panel overlap, screen bounds and buttons.

In-game wording (user's rule): short game terms only, e.g. `사거리 밖`, `행동점 부족`, `이동 불가`. No conversational sentences (`~해요`, `~하세요`), no instructions the board already shows.

## Original Glorfindel art restored

The user chose the original side-by-side Glorfindel art from 1cba94b3. Verified the original art and movement against that revision. Preserved the subsequent battle HUD changes. Removed the procedural stride atlas and its generator. The preview again uses the original painted movement poses and keeps the later Fell Beast flight, armour and fire. The experimental 32-frame cycle is not used.

Godot 4.6.2 passed parse checks, scene startup and 24 skirmishes. Verified 6,321 routes, the full training demonstration and mouse/touch orders for all three forms. No deployment. Stop here. Any future Glorfindel motion changes should use individually drawn poses if requested.

## Last War Band · expedition and four-faction battles · 2026-12-26

Work branch `last-warband-sprites` on top of 749a8651. The playable Godot game starts in the camp under `last-band/game`. Open 도트 도감 for side-by-side pose inspection. Build with Godot 4.6.2 and `bash last-band/build.sh /tmp/campaign-web`. See last-band/README.md for data inputs and verification. Do not overwrite lwb2, the root game, or active work on other branches.

The importer now checks the enabled catalog including additional profile tables, career data, eight relic definitions, 510 units and all four 70-stage schedules. Faction skirmishes, deployment, promotion, training, relics, camp saves, charge, Fate, magic and impacts are connected. No mid-action save or browser-game save conversion. The 18 backgrounds are cosmetic. The remaining boss mechanics, inventory, network play and story systems are partial or absent.

Art direction from the user is the original Glorfindel foot and mounted samples. Preserve their exact pixels. No artificial in-between frames, welded hands or secondary smoothing. Register new drawings in company-poses.cjs, check limb silhouettes both at 1x and magnified in 도트 도감. Of 510 profiles, 19 currently have eight distinct poses. The original 9 rows compare byte for byte with 749a8651. Others are legacy art, available through 구판 포함 or later campaign enemies. Next work starts with `haradrim_spearman`, `haradrim_raider` and `haradrim_bow` for the next campaign stretch. Before extending the strip, paginate or scroll the gallery and keep the original art row IDs stable.

Checks passed on Godot 4.6.2 including scripts, scene startup, HUD, 24 standard battles, 16 campaign simulations, 280 stage definitions, 12 faction pairings, eight-pose inspection, resource caps, point reservations, promotion, rewards, saves, Fate and charge. The fixed-seed normal run completed 70 encounters from a fresh 35-gold camp with paid recruits, capacity, training and relics. This is one strategy, not a difficulty survey. Tested the exported single-threaded pack and self-contained shell via local HTTP in Chromium with desktop and landscape touch. No iOS hardware check or public deployment.

## Warband web release · 2026-12-26

Published the 5efe901b Godot export at https://leesh603.github.io/mesbg-assets/warband/ via main 52aaa13534a1377fcf08eaf6c673b24b7a77da19. Only the six files under warband/ changed. Root and lwb2 are intact. Matched all six remote file hashes and tested the release under the same path over local HTTP in Chromium at 844×390 with touch, recruitment, restored saves, deployment, combat and pause. GitHub Pages build 1507064482 completed and deployment 8863729411 succeeded. Direct public URL checks are blocked by the Cloud network. Next release should replace just the warband/ export on the latest main when requested. Keep source on last-warband-sprites.

## Landscape and field controls

Use Godot 4.6.2 for this branch. Warband now handles portrait through a rotated landscape transform and inverse touch coordinates. Fullscreen is requested on first gesture when automatic permission is unavailable. For iOS home screen launches the manifest uses fullscreen and landscape. Zoom from 80 to 300 percent during placement and combat with pinch, wheel or the field buttons. Drag to pan and tap the percentage to reset. The HUD stays fixed. Headless parse, startup and test.gd passed. Chromium at 390x844 and 844x390 passed orientation, first tap fullscreen, deploy and battle, pinch to 205 percent, drag, reset, wheel and rotated buttons. Real iPhone not tested. Deploy just warband/ on main. Continue with the roster and gallery.

## Full roster and faction gallery

Landscape release d37ed3bb on main succeeded in Pages deployment 8864109914. Now all 510 enabled units have eight poses from 68 sets with 491 additional profile strips on 62 pages. Preserve the original Glorfindel art. The gallery has 38 factions plus the original artwork group. Hero comparison, recruitment filters, fixed-size atlas cache, representative touch gallery, skirmish and action screens verified. Godot 4.6.2 checks passed, including 280 encounters, 12 matchups and the 70-stage run. Next integrate concurrent strikes work at c8ec0b09, repeat verification and publish the warband/ export only. Future art passes should prioritize dedicated drawings for special equipment and shared silhouettes.

Integrated c8ec0b09 with the sprite atlas lookup for all poses including hit flashes, flight and death. Gallery contact effects use the displayed character's alignment and base size. Added check-gallery.gd to draw all 510 attack frames in headless mode. Godot checks, full roster pack, 70-stage continuous run and strike regression passed. The web build includes idle.png and attack.png for side-by-side review. Confirm the final mobile browser pass and the Pages deployment next.

## Warband roster release · 2026-12-26

Source bd622f2bdbaa0729db2bb430934927058b11392e on last-warband-sprites. Published in main 75d5a4bc29d1c622fe82e389573ad3681678e60a to https://leesh603.github.io/mesbg-assets/warband/ with idle.png and attack.png in the same directory. GitHub Pages build 1507213839 built and deployment 8864541368 succeeded. Matched all nine files to GitHub. Only warband/ changed. The public URL cannot be accessed directly from this Cloud network. Chromium on the identical local export passed at 844×390 and 390×844 with touch, fullscreen, rotation, pinch, pan, reset, wheel, faction browsing, recruitment, deployment and automatic Rohan vs Isengard battle. No physical iOS test.

The reference check added after export runs during field packing. It locks the 16 Glorfindel poses in band.png, detects single-channel edits to either row, and reproduced all 62 pages without any changes. The original sheets and portraits match e1bfa125. See last-band/README.md for the art direction. The 510 entries share 68 sets of poses. The next art pass should compare special gear against the roster, starting with standards, musicians, rare mounts and swarms, registering dedicated poses where the shared set differs. Keep the foot and mounted references unchanged.

## last-band combat feel and expedition structure · 2026-12-27

Work branch `last-warband-sprites`. Character art, `companies.gd` pose sets and the gallery stay with the sprite work. This batch only corrected the faction name to 머크우드 (the user's required term). Game structure lives in these files:

* `strikes.gd` + `strikes.png` (`strikes.py`): weapon effects, hit stop, shake strength, damage numbers. New pose sets need a line in `STRIKES.KITS` only if the roster weapon does not match the drawing. `flash.gd` is the white silhouette. `battle.contact()` is the single place where a blow lands.
* `terrain.gd` + `terrain.png` (`terrain.py`): rocks block walking and sight, woods cost 2 and give cover, weather comes from the stage `modifier`. Use `spent[cell]` for action cost, never `paths[cell].size()`.
* `journey.gd` (logic) and `road.gd` (screens): 14 chapters of 5 battles + 2 stops, branching map, elite battles, spoils, trader / rest / events, morale (3 defeats send the band back to the chapter start), injuries. Saves stay version 1; missing fields are filled in and a map is generated for older saves.
* `expedition.gd`: attacks per boss (`POWERS`), 16 relics (`EFFECTS`). `battle.gd`: one heroic act per hero and battle (`feat`).

Checked with Godot 4.6.2 test.gd, check-gallery.gd and run-test.gd plus a Chromium touch run from title to the second map node at 915x412. No real phone. Not deployed: `warband/` on main still holds the earlier release.

## last-band content carried over from the original game · 2026-12-27

Work branch `last-warband-sprites`. No character art changed.

* `import-legacy.cjs` lifts 217 hero acts (291 of 293 heroes), companion bonds, gear prices and boss lines from `src/game.js` into `game/lore.json`. Run it again after editing hero designs in the original.
* `valor.gd` runs those acts from their written form ("who.verb.key.amount"), once per round, for both sides. Every temporary change goes through `lend()` and is taken back by `undo()`. Terror, shaken fighters and routing also live here.
* `rules.gd`: a duel's loser gives ground one hex; with no free hex behind him he is caught and takes double blows. Adjacent spears add a die. `battle.size_up()` must run before `RULES.attack` or the forecast.
* `company.gd`: traits, marks, 55 pieces of gear, faction ties, tactics for automatic play, side goals, rivals. `tales.gd`: 46 road events as data. 25 relics. Bosses rage at 2/3 and 1/3 health and call reinforcements.
* Music comes from `../assets/mesbg/audio/ost/*.mp3` through Web Audio in `shell.html`, so `warband/` must stay beside `assets/` on the published site. Without the files the game is silent.
* A retreat gives the band a bonus until the chapter boss falls (`state.grit`).

Checked: test.gd (all 293 acts run and expire), check-gallery.gd, run-test.gd on two seeds (130 and 162 battles for 70 stages), web export by touch in Chromium at 915x412. No real phone. Not deployed.

## Individual Warband drawings · first registration pass

Continuing on `last-warband-sprites` after 29882b04. The source art in `last-band/art/individual` is keyed by roster ID and registered to the same baseline as `band.png`. Keep the original 19 rows, in particular both Glorfindel strips. The 491 additional strips are in progress. New images are being added by action. The production atlas will switch over once all actions pass inspection. Do not publish the proof build.

Checked 510 distinct idle masks and 2,339 filled cells across the proof and original sheets. Empty action slots in this artwork checkpoint are deliberate pending drawings. The integrated working copy passed the headless test and 36 isolated trial simulations, plus a Chromium touch run through the gallery and two trials. The latest campaign and old save format are retained. Next finish the remaining poses, run the strict pack check and verify the resulting export.

## last-band items, HUD, touch control and effects · 2026-12-27

Work branch `last-warband-sprites`. No character art changed.

* `supplies.gd`: 12 one-use items, bag of eight in `state.bag`, 2 action points. Sold in the shop's second tab; also trader, spoils.
* `field_view.gd`: drag orders, pan with inertia, smooth zoom, long press, zoom buttons hidden on touch. Everything the HUD covers is declared in `hud.covers()`; add new panels there or taps fall through to the board.
* `battle.gd`: `memo` keeps steps for `take_back()`; it is emptied by attacks, items, acts and captured points. A turn that ends on a step waits `fuse` seconds so the step can still be taken back.
* `hud.gd`: six action buttons, item tray, detail window (`run.screen == "sheet"`), sliding turn order, round banner, screen wipe. Speed cycles 1-2-3.
* `glow.gd` + `spells.png` (`spells.py`): spell and item effects, ground marks, per-map air, vignette.

Checked: test.gd, check-gallery.gd, run-test.gd (102 battles for 70 stages), captures at 1280x720 and 1600x720, web export by touch in Chromium at 915x412 (shop, deployment, drag order, take back, long press, item, end turn). No real phone. Not deployed.

## Warband drawing checkpoint 2

On last-warband-sprites after 070b0c65, the source strips have two movement drawings plus windup, strike and rest for 510 units. The special drawings are stored individually under last-band/art/signals. The current proof rendered 3,159 unique filled cells including 139 orders. Recoil, parry, follow-through, order and weapon-specific revisions are still in progress. Keep the last published build live until the strict production pack passes. The new combat and inventory work was preserved when testing the integrated branch.

Godot 4.6.2 test.gd passed, including drag orders and inventory. The 36 trial simulations protected the campaign save. The proof gallery rendered all 510 contacts and special-action previews and exercised forward/back cycling and the page limits. Next complete the remaining poses, check Glorfindel in the gallery, run the 70-stage campaign test and compare the final Web export on touch and desktop.

## Warband drawing checkpoint 3

On last-warband-sprites following 899afa37. The latest intermediate pack has 510 distinct resting silhouettes and 4,719 filled cells. It includes all 508 individual orders, 336 defeat drawings, 305 follow-throughs and both live creature exceptions. The two Glorfindel rows are preserved. Swapping 48 closely matching resting guards for new weapon stances reduced the number of pairs above 90% normalized silhouette overlap from 30 to one, the two original mounted sprites.

Passed Godot 4.6.2 test.gd, check-gallery.gd (510 units, pose stepping, cache bounds), check-trials.gd (36 battles, protected progress), Web pack export and node check-art.cjs --proof --pairs. Next finish the outstanding follow-throughs and defeat frames, register the remaining stance corrections, verify the strict full pack on Web and push only warband to the site.

## Warband full roster and Web build

On last-warband-sprites following 0e608f29. All 510 IDs now have eight registered poses. Orders and defeat use 508 supplemental drawings each, with two live creature exceptions. The strict pack verified 5,096 unique stored cells. AI-assisted character plates were normalized to pixel art, then visually compared with the reference sheets. A further 121 new resting poses were retained out of 160 candidates. The foot and mounted Glorfindel originals passed the unchanged-pixel checks. Only one pair of original mounted figures exceeded 90% normalized rest overlap. The geometric tests do not assess anatomy or replace art review.

The gallery includes ten pose controls, a special action loop, a comparison view, and bookmark links. The searchable Web roster uses three lossless sheets and loads one small strip on demand per selected unit. The six trials have separate backgrounds, effects, weather and records. Keep the two source-game per-relic overrides when rebuilding. The old rarity-only importer missed the special recruitment relics at five victories.

Passed Godot 4.6.2 import, script checks, test.gd, 510 motion tests, gallery drawing at three times for each character, 36 trial simulations and a 70-stage run in 241 battles. Chromium Web checks passed for 390 × 844, 844 × 390, 960 × 540, and 1366 × 768, including roster filters, motion scrubbing, game launch, combat, zoom and the two special creatures. Tested touch emulation only. Next verify the final creature framing and landscape roster overlay, then deploy the warband directory alone and verify GitHub Pages.

The final touch checks now include the two-column landscape roster at 844 × 390, scrubbing all ten frames and returning to the game. Re-exported and recaptured the mounted Witch-king and Watcher with clear space between their wing or water effects and the gallery controls. The battlefield retains its original world scale.

## Warband release verification

The full game source is 44cf8e973a1ac91c14004cde441b763aae8a54ac on last-warband-sprites. The Web release is 6be93c2b0923c62f38e036df5f570e7a0fe486d4 on main. Only warband/ changed in that release. GitHub Pages build 1508260813 reported built and deployment 8870517338 reported success. The GitHub API matched the 13 top-level files and the tree containing 510 unit strips. The game pack is about 52.5 MiB and the engine is another 36 MiB before HTTP compression. The lightweight roster does not load the full engine until the player opens the game.

The independent check-web-art.cjs script decoded all 510 WebP strips. All 5,100 display cells matched the source art, including representative frames for four live effects slots. Chromium opened all 510 cards and exercised pose selection and the 38 filters at each of 390 × 844, 844 × 390 and 667 × 375 without dialog overflow or missing entries. Direct HTTP access to the public github.io host from this network was blocked with 403. The browser checks used the exact local release files. A physical iPhone remains untested.

Next art review should use the deployed warband/roster.html and the in-game comparison mode. Use the roster ID to make corrections directly in art/individual, art/signals or art/defeat. Keep both source and release checks in last-band/README.md. There is no outstanding release action for this build.

### Sprite palette and crown review
Compared all 510 pose strips at thumbnail scale. Replaced witchking_foot_mace command and defeat art and aligned command sparks. Applied import-poses.cjs . harmonize on 489 individual strips and side poses. check-art passed 510 silhouettes, 5096 individual cells. Compared decoded WebP against main 6be93c2b, 490 changed units / 4403 changed visible poses, no idle changes or silhouette changes outside the two redraws. Next check full-size hands, weapons and joint transitions in motion, including mounted variants. Thumbnail review alone cannot sign off on anatomy.

### Witch-king ride selection
Member and gallery now offer five forms. Camp retains progression and checks points plus equipment compatibility. Royal importer registers the idle helm on command and defeat. Inspector uses 384x320 wing cells. Godot ride save/XP/limit tests, full build, check-web-art and Chromium gallery switch + inspector passed. Next inspect helmet continuity on the other variants and campaign touch targets on hardware.

### Battle readiness
Reused each unit's own guard or wind-up on the field and during recovery. Kept live wing and water loops. Rider scale 2.68 gives 51px saddle-to-crown, preserving rules footprint. Trial rear cavalry moved to avoid a bar over the rider. Godot verified 284 brace, 224 ready, 2 animated and all 13 actors at deployment. Web art check passed, Chromium battle and paired gallery checked. Next review sustained melee overlap and ranged silhouettes on mobile.

## last-band loading, drawing cost, late game and faction battles · 2026-12-27

Work branch `last-warband-sprites`, after 1a1df35b. No sprite pixels changed.

* Web pack 54.4 MB to 10 MB: character sheets moved out of the pack to `field/*.webp` (24 MiB, fetched on demand), unused `expedition/units.webp` dropped, large backgrounds stored as lossy WebP 0.9 through their `.import` files. `build.sh` calls `pages.cjs`. **Publish `warband/field/` with every release, otherwise no character outside the original 19 appears.**
* A battle frame went from about 1050 to 150 draw calls (`floor.gd`).
* `faces.json` replaces the height-based portrait crop, which missed the head on many of the individual sprites.
* `chronicle.gd`: honours, closing screen, second and later rounds, battle of the day, faction battles. Before this the game had no screen after stage 70.
* `battle.decide()` weighs expected wounds, kills and counterblows (`appraise`). Threat view: `watch_threat()` counts enemies per tile, three per frame.
* Bosses: 5-9 wounds (11 for the last), at most 3 wounds per blow (`stout`), lords on foot start behind their line. Earlier several fell in round 1.
* Side goals are offered only when the enemy count and the band allow them.

Checked: test.gd, check-gallery.gd, check-trials.gd, check-motion.gd, run-test.gd on three seeds (133, 147 and 186 battles for 70 stages with automatic play), web export by touch in Chromium at 915x412 and 390x844 with the network throttled to 3 MB/s. No real phone. Not deployed: main 8a47ec96 still serves the previous build.

### Expedition draft and rotating recruitment
Imported the AI campaign starting purse (600), recruitment eligibility, rarity and map affinity. No automatic party. Pending drafts and quantities persist. Existing armies continue untouched. Recruits use two hero slots, four troop types, reroll costs and faction weighting. Verified check-recruitment.gd, test.gd, Web export and simulated 844x390 Chromium touch draft, hiring, reroll and reload. Includes the branch's on-demand field WebPs in deployment. Next check long-run balance with actual randomized recruits and device storage on iOS.

## last-band weapon arts, hazards and specialties · 2026-12-27

Work branch `last-warband-sprites`, after 91e195ce. No sprite pixels changed. Rules are listed in last-band/README.md.

* New: `arts.gd` + `arts.png` (`icons.py`), `perks.gd`, `tiles.png` (`tiles.py`). Changed: `battle.gd` (phase "art", `use_art`, grip, pincer, waiting, falls), `rules.gd` (height, pincer), `terrain.gd` (`FLOOR`), `hud.gd` (art button in the old move slot, spirit gauge, wait button), rules page, member screen, specialty screen in `road.gd`.
* Moving has no button any more; tapping or dragging to a tile moves. Key 1 is the weapon art, W waits.
* Models: zone of control and weapon skills from Battle Brothers, pushes into hazards and shown arrivals from Into the Breach, pincer attacks and high ground from Triangle Strategy, shared points from Wartales.

Checked: test.gd (every art, pushes, pits, grip, height, pincer, brace, waiting, arrivals, specialties), check-gallery.gd, check-trials.gd, check-motion.gd, run-test style campaigns on two seeds with specialties (113 and 133 battles for 70 stages with automatic play), web export by touch in Chromium at 915x412. No real phone. Not deployed.

## Last War Band web score
- The six original ElevenLabs tracks are in last-band/score. The web shell uses the existing music setting. Run last-band/check-score.gd with Godot 4.6.2 from the game directory to verify the selection rules.
- Tested the release based on 4ad298f with test.gd and a Chromium 915x412 playback probe. On source ca18651, the score check passed for 510 entries. The full suite printed all PASS lines and reported one dummy texture and seven resources at shutdown.
- Next publication of the weapon arts build should include score/ alongside index.html and index.pck. The separate music release keeps the currently published combat rules.
### Campaign progression, supply and battle poses
import.cjs compiles progression.json from original tables. 3 hero evolutions (100 kills), 63 base mount links, 75 promotion entries with aliases, 28 troop mounts, dedicated stable and saddle slot, buyback, ally and device screens. Adjacent foes trigger a low guard, stationary archers aim when targeting. Verified test.gd, check-quartermaster.gd, check-recruitment.gd, Web export and 844x390 Chromium touch market. Next review long campaigns and actual devices. Traps use the central hex line. Fallen cavalry remount in camp.
Merged current weapon arts and music. Fixed opposing brace stalemate, all 12 matchups pass. Godot reports resource leaks on test shutdown.

### Tabletop rules and story battles (Claude)
- Might is spent after the dice are seen (battle.settle_dice, phase `might`), priority is rolled each round (line_up), nine generic heroic actions (deeds.gd), 17 spells with Will dice and resistance (magic.gd), weapon and charge rules (rules.gd), twelve story battles (sagas.gd, screen `saga_menu`). The old pre-roll Might button and Saruman's special ranged magic are gone. Quartermaster alerts were cut to short game terms.
- Checked: test.gd 14 PASS lines, check-gallery, check-trials, check-motion, check-recruitment, check-quartermaster, check-sagas (24 battles, plus 16 per battle for balance: automatic play wins between 4 and 15 of 16), run-test.gd (70 stages in 174 battles), web export by emulated touch in Chromium at 915x412 through story list, deployment, heroic action and spell aiming. No real phone. Not deployed.
- Balance numbers come from automatic play on both sides. Amon Sul, Osgiliath and the Five Armies are the hardest.

### Painted campaign grounds
18 locations mapped to 9 painted backgrounds, 16 terrain props and 4 chasms. terrain.py now writes the legacy preview only. Field shader lifts armour edges on company pages. Replaced 10 poses each for orc_tracker and orc_sword2. pack-field + check-art passed all 510, test.gd all 12 matchups (existing shutdown resource warnings), Web export and Chromium deployment view and tracker gallery verified. Next compare more infantry silhouettes on phone and review busy woodland layouts.
### Strongholds, warbands and army rules (Claude)
- The game now reads as a tabletop skirmish turned into a defence: rampart, gate and keep (siege.gd), six standing defences (forts.gd, screen `fort_menu`), preparations between waves (prep.gd), warbands and army rules for both sides (legion.gd). Expedition `defense` stages are three-wave strongholds. New expedition moved from the title to the settings screen.
- Checked: test.gd 14 PASS lines, all check-*.gd, check-siege.gd, run-test.gd on two seeds (149 and 222 battles for 70 stages with automatic play), web export by emulated touch in Chromium at 915x412 (place works, call men, fight, automatic play through three waves). No real phone. Not deployed.
- Automatic play usually falls at wave 4 to 8, in Helm's Deep at 7 to 16. No person has played ten waves yet.

### Muster and silhouette review
Redrew 10 poses each for mt_captain, mt_swordshield, rohan_helmingas, rohan_swordshield, uruk_scout, olog_hai and cave_troll. 48 revised scale entries plus original two trolls. Anchored breathing, wings sampling, 12 Foley files and 07-muster from muster.py. check-art, test.gd (shutdown resource warnings), check-score and Chromium verified including HTTP 200 for new score. Remaining individual redraws pending. Next inspect mounted and spear sets, and rider helmet close up. Keep Glorfindel hashes intact.
Roster redraw ledger: node last-band/redraw-ledger.cjs > last-band/redraw.tsv. Update reviewed.tsv per asset. 499 pending, 9 drawn awaiting full motion review, 2 approved reference strips. Start with Gondor in roster order. Preserve the wing and watcher special paths.
### Profiles and heroic actions (Claude)
- The user asked for the profiles themselves: strongholds are one mode among others again (no guaranteed siege per chapter, no highlighted title button).
- profile.gd: 209 special rules on 510 units, following the current tabletop profiles where one exists and comparable rules elsewhere. Twelve heroic actions limited by profile, heroic charge that carries the warband, refusable challenge, Master of Battle echoes, free Might of mighty heroes, stone throwing from a standing start, shieldwall, auras. New profile window (battle, member screen, recruitment).
- Enemy hosts grow by a fifth from the third chapter on and veterans arrive every 12 stages, because heroes became stronger.
- Checked: test.gd 15 PASS lines, all check-*.gd, run-test.gd on two seeds (114 battles each for 70 stages with automatic play). Web export by emulated touch in Chromium at 915x412: heroic actions list, declaring a march, profile window. No real phone. Not deployed.

### HUD pass (Claude)
- Lists (heroic actions, spells, items), aimed actions and Might or challenge decisions moved from panels over the board into one strip at the foot of the screen (`stage()`, `mode()`, `cell(i)`, `confirm_box()` in hud.gd). Two touches: choose, then confirm; nothing is spent on the first.
- Top buttons are one group; the support button stays only in the pass skirmish and is 기록 elsewhere. The turn order ends with the number of the next round. 무르기 takes the place of 대기 after a step.
- Fixed: the support die applied silently to the first attack in faction, story and trial battles.
- Profile window: figure stands on its shadow, stat cells, larger text. Points, morale and gold show only on expedition screens.
- Checked: test.gd 15 PASS lines, all check-*.gd, captures at 1600x720 and 1280x720, web export by emulated touch in Chromium at 915x412. No real phone. Not deployed.

### Middle-earth kit and motion review, wave 1
User wants the look of Middle-earth rather than generic fantasy. Match supplied assets/mesbg/tokens/{id}.png and Glorfindel pixel style. Repainted the previous 9 plus 16 new units, 25 ten-pose strips. Replaced orc_tracker wind-up with a chest-level grip after feedback. 483 pending, 25 reviewed, 2 reference. Per-unit visual notes and SHA256 of reviewed release WebP in reviewed.tsv. After any new redraw run node last-band/redraw-ledger.cjs --verify "$out" | cmp - last-band/redraw.tsv. review-frames.cjs renders 1-10 unit IDs in action order from the release strips. Deep link roster.html?unit=orc_tracker&frame=4 (0-9 display order). Validate motion and silhouettes visually before recording review.
Tests: pack-field and check-art 5096 unique cells, headless check-motion, test.gd 15 PASS with shutdown resource warnings, check-gallery. Chromium emulated touch 960x540 game gallery for orc_tracker, cave_troll, boromir, mt_fountain_guard, 844x390 direct links, preview and close. Built on f295041e HUD and profiles. Next: pending Gondor riders, remaining heroes and infantry in redraw.tsv, keeping foot and rider signatures consistent. Ignore legacy /tmp/kit.json in future builds because it predates the corrected tracker frame.

### Interface art and console HUD (Claude)
- ui.py bakes nine-patch frames, 26 small marks and 30 icons (13 heroic, 17 spells). plate, knob, slot, metal, glyph and band in hud.gd draw every panel and button, so all menus changed together.
- Battle: one band at the top and one at the foot, card with marks for the numbers, cost badges, forecast beside a fixed confirm button, the last events while others act, pages that rise into place.
- Menus: topbar() with back at the left edge and the purse at the right, picture buttons in the camp and on the title, deployment and fort preparation use the same bands, new result screen (best fighter, facts, honours).
- Result buttons are hud.result_button(i); tests use it instead of fixed coordinates.
- Checked: test.gd 15 PASS lines, all check-*.gd, captures at 1600x720 and 1280x720, web export by emulated touch in Chromium at 915x412. No real phone. Not deployed.

### Middle-earth dress and springy buttons (Claude)
- realm.py bakes ornament for seven peoples (men, stone for Gondor and Arnor, elf, dwarf, shire, iron for the dark hosts, sun for the south and east), elder futhark runes and parchment. The interface wears the people of whoever acts, in menus of the first fielded fighter. Generic historical motifs only, no emblems from books or films.
- Parchment with ink: rules, battle log, stage panel, events, special rules in the profile. Years on the chapter map (road.gd YEARS).
- Buttons: spring, ring, sparks and runes in hud.gd (touchy, struck, draw_bursts), shake when disabled, breathing light on the main button, gate between screens, buttons step in one after another.
- Checked: test.gd 15 PASS lines, all check-*.gd, web export by emulated touch in Chromium at 915x412, frame rate equal to the previous build in the same software renderer. No real phone. Not deployed.

### Middle-earth kit and motion review, wave 2
Gondor complete (57 including 16 previously reviewed). Repainted 41 user-supplied units × 10 poses. Inspected all 410 release frames at game scale with review-frames.cjs and rechecked orc_tracker. Additional fixes include Anborn's bow during both strides and shields in mounted attacking, guard and rally frames. Mablung's five extra bow frames in game/mablung-bow.png play on ranged strikes and automatic gallery playback. The ten basic poses retain melee. No rule or save changes. Both Glorfindel rows preserved. Current total 66 reviewed, 2 reference, 442 pending. Inspect reviewed.tsv for per-unit notes.
Checks on 5214cf6b with wave 2: check-art 5096 unique, check-motion including Mablung bow cycle, test.gd 15 PASS (existing exit resource warnings), check-gallery, Chromium touch 960x540 via ?unit= for mablung, imrahil_mounted, aragorn_blackgate_mounted, pippin_citadel. Included subsequent HUD spacing change 11446d1f and reran test.gd, export and touch for orc_tracker and mablung. No hardware mobile tests. Publish warband only on main.
Next: 44 Rohan entries still pending in redraw.tsv. Compare supplied assets/mesbg/tokens against role and weapon. rohan_rider and theoden_foot are in band.png with swapped stride columns. Keep reviewed rohan_swordshield and rohan_helmingas. For changed band run preview.cjs too. Check ledger with node redraw-ledger.cjs --verify "$out" | cmp - redraw.tsv.

### Dol Amroth reference correction
User requires weapon silhouettes remain consistent between poses, especially straight sword vs curved blade. Inspect every frame for this. Remade mounted Imrahil and Dol Amroth knight using two new supplied pictures. Retain 66 reviewed (two replaced), 2 references, 442 pending. Distinct horses, caparisons, crests, and new silver armour. The same rigid wooden lance is attached to the gauntlet in each pose. Edit art/lances sources and pack-lances.cjs then node pack-lances.cjs before packing. build.sh checks these drawings for drift.
Checks: 20 release poses reviewed, node pack-lances.cjs --check, check-art, check-motion, test.gd (15 PASS, same resource warnings at exit), check-gallery, 960x540 emulated touch web gallery for both riders. No real device. Next: ongoing 44 Rohan sprite sheets, including fixes to the shield arm.
### Resume, difficulty, English names and the white box (Claude)
- White box on fighters: signals.gd kept only two pages of falls and special poses and dropped one that the same frame still showed. keep() now holds every page in use (also in companies.gd). Reproduced and checked with falls from three pages at once.
- suspend.gd: a battle survives a closed page and goes on from the same turn. README has the details.
- The four levels were hardly different (81/79/74/69% under automatic play). EDGE and levy: 91/79/69/61. Defeats thin the host a little so a chapter does not become a dead end.
- Ringbearer font from the user for short English names (speech.gd, royal in hud.gd). Keep the archive with every build, non-commercial only.
- 22 soldiers that had no rule of their own got one (217 rules). Mark over the next step in the very first battle. Interface sounds from uisounds.py.
- Checked: test.gd 15 PASS lines, all check-*.gd, web export by emulated touch at 915x412 including closing and reopening the page in battle. No real phone. Not deployed.

### Rohan redraw and weapon consistency, wave 3
44 new Rohan entries, now 46/46 Rohan and 57/57 Gondor. All 440 Rohan poses visually checked in release order, including straight blades, axe heads, horse strides, shield sides, banner tops and forearms. See reviewed.tsv for the observations per unit and redraw.tsv for remaining work. 110 reviewed, 2 Glorfindel originals preserved, 398 pending. Keep the weapon shape stable in every pose per user request. art/lances now also has eight individually drawn Rohan riders. pack-lances.cjs binds three fixed spear variants to gauntlets; node pack-lances.cjs --check verifies the results including the band row for rohan_rider. Source changes based on 9869599c.
Release scope: game from last deployed 1604206c + current band.png, field, gallery page loading guard in battle.gd, companies.gd and signals.gd cache fixes from 9869599c with their companion test.gd and check-gallery.gd. Web export in /workspace/scratch/web110/last-band keeps that combination. 9869599c mentions fonts/ringbearer.zip but the archive is missing on disk and Git (*.zip ignored). Do not publish that font or mark the unrelated UI and game changes from 9869599c as deployed without the original archive. Update the previous web export with band.png + field before running the next art checks. Source includes the other worker's code.
Tested pack-field (5096 cells), check-art, ledger, motion, test (15 PASS, existing shutdown resource warnings), check-gallery. Cold load of Gamling in the touch preview used to show no rider. Hold the preview until his primary page loads. Web QA in Chromium with touch emulation (960x540), not on actual phones. Next: 41 Mordor units pending, use provided token art plus side-facing Glorfindel style reference. Retain reviewed Mordor units. Check every pose for weapon changes, armor and anatomy before hashing.

### Dismounted Swan Knight
User reported a change of appearance on losing a mount. The mounted Swan Knight is listed under Gondor while his dismounted counterpart is under Dol Amroth. Redrew dol_amroth_knight_foot from the mounted knight in all 10 poses. Reviewed both release strips together and checked the helmet, matching silver armour, dark blue shield, white skirt plates, the straight sword and the unchanged mounted lance. Added the actual Swan Knight loss and repurchase path to check-quartermaster.gd. For further redraws follow progression.json mounts across faction boundaries. 111 reviewed, 2 protected originals, 397 remaining.
Using wave 3 deployed runtime in web110, only changed field pages, roster and PCK. Tests passed pack-lances, pack-field, check-art, verified ledger, Godot 4.6.2 motion, test (15 PASS plus existing exit resource notices), gallery, quartermaster, and local Chromium touch emulation for both knights. No real phone check. Next continue the 41 Mordor entries already in progress in /tmp/w4. Source also has e0234c8d, no new font or gameplay published.

### Fréaláf and all five eagles
Replaced both Fréaláf strips after the user spotted light remnants on the rider, hair and horse. Dark background review, individually drawn rider attack and follow-through, reduced palette. Added review-edges.cjs to flag concentrations of pale edge pixels and generate a dark background review of the 16 highest rows. A bright weapon edge may be legitimate. Compare art before deciding. Reviewed the top 16 including the Fountain Guard and inspected the Fréaláf pair (former mounted count 320, now 0). Use node review-edges.cjs "$out" /tmp/edges.png > /tmp/edge.tsv.
Repainted the five eagles using each token, checked 50 release frames at board scale. Register the breast in flight across upstroke, glide, downstroke, glide. This change to battle.gd and colossus.gd and the motion test is also applied to the wave 3 runtime in web110. 116 reviewed, 2 protected, 392 pending.
Passed 5096 unique cells, 510 motion tests and gallery checks, 15 test.gd passes with existing shutdown resource warnings. Chromium emulated touch at 960x540 on 7 units, no device tests. Initial GitHub 401 after 5d1fa3c9 was already deployed. Verify source and Pages refs and deployment before reporting these changes live. Next finish Mordor, /tmp/w4 has the working sheets and the temporary lance patch.

### Mordor, wave 4
The earlier GitHub connection recovered. Confirmed Fréaláf and eagles source 939cf452 and main 35bf1469, Pages deployment 8874990145 success. Swan Knight fix c6d31ed1 and 5d1fa3c9, Pages 8874760415 success.
Redrew and visually reviewed 41 remaining Mordor units, including the original five band rows (swap long and passing step on those rows). 46/46 Mordor, 157 reviewed, 2 protected references, 351 pending. Ten poses per unit inspected at board scale with review-frames.cjs. Reworked the spear windups, mountain troll's grip in motion, Kardush casting and rally hands, Ufthak buckler and three pale background mattes. Added two mounted lance rigs, ten anchors each. Compared Guritz on foot and mounted. The game still uses pre-existing promotion rules, including Morgul Knights dismounting to ordinary Black Númenóreans. Source strips and checksums in reviewed.tsv and redraw.tsv. Keep the existing runtime release in /workspace/scratch/web110/last-band (no missing font archive), including the eagle animation changes from 939cf452.
Verified pack-lances, 5096 distinct poses, release hashes, 10 changed atlas pages against lossless WebP and band.png in export, 510 motion and gallery checks, 15 test.gd passes with existing exit resource warnings. Chromium touch emulation 960x540, no real devices. Tested Gothmog, Sauron, mountain troll, Shelob, Kardush, Ufthak, mounted Guritz and Warg Rider. Checked Warg Rider again after cleaning inside reins. Next: Isengard 29 pending. Work folder /tmp/w5. Inspect every pose against supplied art and cross-faction mount pairings before marking reviewed, plus run review-edges.cjs on the dark background.

### Wave 5, Isengard and two elf pairs
Confirmed wave 4 source daeed6fe and main ad7b2514, Pages 8875181052 success. The user requested an upgrade of Glorfindel and matching Galadhrim dismounts. Archived e1bfa125's two original eight-pose rows unchanged in art/reference/glorfindel.png. Same hash tests in pack-field.cjs. Repainted 20 poses at twice the pixel density for the Godot pose renderer and roster detail, with board-scale previews. Reworked curved windup blades and moved the rally glint. Both upgraded Glorfindel entries are now reviewed. Match the Galadhrim warrior to his silver-haired rider and blue gold leaf cloak. One fixed lance across ten hand positions on horseback, elven sword after losing the horse. Tested the actual Galadhrim dismount and remount with check-quartermaster.gd.
Redrew Isengard 29/29, corrected Saruman's staff hand, the sapper and mounted spearman's windup, banner scale and the mounted archer's matte. Reviewed all 330 release poses on a dark background, comparing both Warg troops against the dismounted Orc Archer and Spearman. 190 reviewed, 320 pending. Passed pack-lances, 5096 cells, motion and gallery 510 each, quartermaster and 15 test.gd passes (existing shutdown resource warnings). Compared the eleven changed field pages and both HD strips with their lossless WebP pixels. Chromium touch emulation 960×540 for the four elves, Saruman, Warg Rider Bow and Isengard Troll. No hardware tests. Retained the isolated web110 runtime from wave 4 plus the detailed pose and glint changes in battle.gd and signals.gd. Continue to preserve concurrent gameplay changes.
Next wave in /tmp/w6 covers 19 pending Rivendell and Lothlorien units. Check every mount pairing across factions, including the ordinary elf infantry, and examine the source with game/progression.json. Use the upgraded Galadhrim for costume continuity, keep archival Glorfindel unchanged.
### Materials, shielding, cavalry charge, prone, automatic muster and orders (Claude)
- matter.py: materials for seven peoples, menu halls with torches, ink map of the chapter.
- Shielding when struck, cavalry charge as on the tabletop (replaces the ride-through art), prone fighters. README "Shield, charge, prone".
- Automatic muster in the camp. Preferences for heroic actions in automatic battles (settings and pause).
- New checks: check-shield, check-charge, check-muster, check-orders.
- Win rates under automatic play with the new rules: easy 86, normal 77, hard 62 (before 91/79/69; 140 battles each).
- Not deployed. No real phone.

### Wave 6, Rivendell and Lorien
Confirmed wave 5 source 782cdd49 and main 5f02eb80 on Pages 8875622675. Merged concurrent gameplay on 8e293f4d by fast-forward and reapplied the new bow handling to game/battle.gd. Redrew and reviewed 21 game units with ten poses each. 13/13 Rivendell and 10/10 Lothlorien reviewed including earlier work. Elf Knight and Elven Lancer both use the appropriate foot counterpart from the elf faction, with two separately anchored rigid lances. Corrected isolated sword and tail cutouts after inspection. Haldir has five additional bow poses for ranged attacks and automatic gallery playback. Check new dual-loadout heroes in BOW_POSES and check-motion.gd.
Reviewed 210 release drawings and the additional Haldir bow poses, including Haldir gallery playback. Nine changed field pages match WebP pixels, 5096 distinct cells, 510 motion and gallery checks, 15 test.gd passes with previously observed shutdown resource warnings. Added both elven troop dismounts and remounts and Elrond to check-quartermaster.gd. First test exceeded the army limit with Gandalf in the next scene, isolated that scene to his unit and passed. Both the merged source and the web release passed quartermaster and motion. Browser touch emulation at 960×540 covered Elrond, both troopers and all three mounted forms, Galadriel, Haldir. No device tests. Kept prior deployed runtime in web110 plus bow poses. No new gameplay features exported from 8e293f4d; missing fonts/ringbearer.zip on source branch, preserve this separation until the font archive and main deployment are resolved.
211 reviewed, 299 pending. Next work in /tmp/w7 includes 43 elf units plus Thingol mounted from Doriath. Drafts for Tauriel and both Thranduil forms have not been applied. Check weapon and stance continuity, Thranduil elk scale and matching crown. Existing references remain untouched. Keep raw generated sources and working folders out of Git.

### Wave 7, Lindir and 14 elf entries
Verified wave 6 source 5c527abc, main 334d998c, Pages success 8875986875. Reworked all ten Lindir poses after user feedback on his free arm, with a two-handed sword grip. Kept Glorfindel's current proportions by request. Repainted 14 new entries including five foot and mounted pairs. Repaired two shield faces on thrust and Maedhros's sword arm in the rally. Adjusted Thranduil's world scale on the elk. Added five separate bow poses for Tauriel, preserved both daggers for melee. Kept the web110 runtime for this sprite release as in wave 6. No other gameplay changes included on Pages.
Reviewed all 150 changed release poses, plus Tauriel bow poses and Chromium gallery playback. Compared 11 changed atlas pages pixel for pixel. Motion and quartermaster passed in both trees, gallery on all 510 and 15 test.gd passes on release, same shutdown resource warnings. Touch emulation 960x540 on Lindir, Tauriel, mounted Thranduil and Maedhros. No hardware tests.
225 reviewed, 285 pending. Next 30 elves including mounted Thingol from Doriath are in /tmp/w8. Guard against stray hands, palette drift, halo on bowstring and antlers and poses that swap armed hands. Check riders next to dismounted characters. Preserve the original references and detailed Glorfindel art. See reviewed.tsv for the revised notes.

### Wave 8, 30 elves including Thingol mounted
Wave 7 source 79180070 and main 9e25245c verified live on Pages 8876231788. Inspected 300 release drawings for 30 new units and 10 extra archery drawings. Eight mounted/foot pairs, Legolas and four elven bow units. Revised strides for Finrod, Thingol and Fingolfin, corrected Galdor, Maglor and Gwindor's arms, Gil-galad's spear, Cirdan's matte and Celebrimbor's silhouette and equipment. Celegorm now has a rigid spear with per-pose grip on horseback and two bow strips in BOW_POSES. Extended check-motion to cover every bow sheet. Release scoped to art changes on prior web110 runtime for reasons recorded under wave 6.
Eleven field pages match release pixels, all 510 motion profiles, quartermaster and gallery checks passed. Re-ran merged source motion and quartermaster. Web test.gd 15 passes, existing shutdown resource leak warnings. Chromium touch 960x540 verified gallery controls for Legolas, Celegorm foot and mounted, mounted Gil-galad, Celebrimbor, Maglor, Galdor, mounted Cirdan. No device test.
255/510 reviewed. Next 36 units in /tmp/w9 for dwarf and iron_hills. User highlights faces becoming too detailed. Preserve Glorfindel as the pixel-style reference and simplify facial features, especially when viewed enlarged. Keep world height adjusted for each dwarf. Early dwarf drafts are excluded from this release and not marked reviewed.

### Blow sounds, watch, brutal powers, omens and ambushes, grades (Claude)
- The user heard every cut ring. The old blows held one pitch (sword_armor 95% of its mid band in four peaks for 0.26 s). blows.py now makes them from noise (11%, 0.08 s), three takes each, plus falls, horns of five kinds, four beds.
- Feel: camera driven along the blow, longer holds for heavy blows, dead thrown by weight, speed lines, chips, dust ring, bystanders lifted, vibration by weight.
- Watch for archers, barge and rend beside hurl, omens told a round ahead, rear and flank ambushes, wax seal with a grade. README "Watch, brutal powers, omens, grades".
- Relics are no longer sold (user's wish).
- New check: check-omens. Win rates under automatic play: easy 86, normal 72, hard 60 (140 battles each).
- Not deployed. No real phone. Nobody has listened to the new sounds yet; they were judged by spectrum and level.

### Wave 9, one style master and 16 dwarf units

Wave 8 source 25535706, main 3c12addd, confirmed Pages 8876649980. Source now includes concurrent 95385e4a. Pages continues the released web110 gameplay plus sprite changes, for the reasons in wave 6. No deployment of the concurrent gameplay or audio work in this art release.

User selected the mounted Dáin sheet. Read last-band/art/reference/STYLE.md. Always load the original art/reference/dain_boar.png first when drawing. Glorfindel now guides human proportions only. Both originals pinned. Redrew the 13 companions, Gimli and both Dáin forms. Repaired Ori's book and knife hands and Fili's extra hand. Audited 160 release poses, high resolution and board scale. 271/510 legacy review, 16/510 against Dáin. Record independent approval in style-reviewed.tsv only after visual review. Use review-frames.cjs with --style before IDs and compare=dain in the web gallery. Run node detail-index.cjs after adding 3200×240 game/details strips. The inspector and zoomed game share the lossless strips, fetched only for the large poses with an eight-texture limit.

Motion and quartermaster passed in merged and release trees. Release gallery, test.gd 15 passes with known shutdown warnings. Cache test now allows protected entries time to expire. check-art passed 5096 registered poses, check-web-art verified 5100 display cells, five field pages pixel matched. Chromium 960×540 touch emulation on Balin, Thorin, Gimli and mounted Dáin. After excluding thumbnails from detail requests, paired Balin, Ori, mounted and dismounted Dáin fetched only the two displayed strips each. No physical phone tests.
Next 20 in /tmp/w10 for dwarves and Iron Hills. Match goat_rider against ironhills_spearshield. Other 255 previously reviewed units need a new Dáin-style pass. Keep unrelated feature deployments separate.

### Wave 10, remainder of Dwarf and Iron Hills

Wave 9 source 09d96be4, main c86c210a, Pages success 8877086375. Kept the mounted Dáin first visual reference for all 20 additional units. Compared 200 final poses. Fixed the hooked hatchet on the Guardian, the spear grip of the Vault Warden, Azaghal's two-handed axe and matte, and Thrór's switched hammer hand. Matched the goat rider with the Iron Hills spear soldier. Tested loss of the mount and return to the rider using a purchased goat in check-quartermaster. Release retains web110 gameplay as in wave 9.
All 36 Dwarf and Iron Hills variants have been compared to the master. 291/510 initial reviews, 36/510 new style reviews. check-art passed, 9 changed pages pixel matched and check-web-art verified all 5100 web cells. Motion and quartermaster passed in both trees. 15 test.gd passes on release with the same shutdown warnings. Full gallery check passed. Chromium touch at 960×540 compared both goat and foot variants, Mîm and the banner bearer. Checked the roster controls at 844×390 and 390×844. No device test.
Next compare the previously reviewed main factions against the locked master, starting with Gondor. Review each drawing independently using art/reference/STYLE.md. Do not overwrite the earlier Glorfindel or mounted Dáin references. Pending initial artwork includes Moria. Use tab separators to count redraw.tsv. Preserve custom flame, wing and ranged layers when revising artwork.

### PUBLIC SITE NOW RUNS THIS BRANCH (Claude, 27 Dec 2026)
The user asked for the full game to replace the public one. main 41692f35 carries index.pck, index.html and fonts/ringbearer.zip built from last-warband-sprites 1b0e3ac; field, moves, figures, roster and score are the ones published in c84ed83.
**Build every later release from this branch.** The earlier release tree (gameplay of 1604206c plus current art) would take the new interface, rules and sounds away again. Keep warband/fonts/ringbearer.zip, *.zip is ignored so add it with -f.
Checked before publishing: 14 test scripts on the merged source, field sheets byte for byte equal to the live ones, a save made in the old public build opened in the new one, Chromium with emulated touch at 915x412. No real phone.

### Wave 11, Gondor and dismounted Swan Knight

Wave 10 source 1b0e3ac2, main c84ed833, Pages 8877224881. This release builds on dd42225e and main 41692f35 with the gameplay, UI, sounds and ringbearer.zip from the latest public build intact. Continue to build from last-warband-sprites. Never use web110 again.

The user rejected a smooth, glossy 3D look. Follow art/reference/STYLE.md and use the pinned mounted Dáin sheet as the first visual reference every time. A requested PNG colour count can still produce 255 visible colours. Use sprite-palette.cjs for a single verified 32-colour set per character across all ten poses and both scales. Reserve small skin, insignia and other accents where needed. For mounted lances, keep both unarmed scales under art/lances and run pack-lances.cjs, which uses the same weapon and grip data and up to eight extra colours. Keep the original stride ordering for rohan_rider in both input sheets, because pack-lances.cjs handles the swap when writing band and details.

Inspected 580 release poses across 57 Gondor entries and dol_amroth_knight_foot. Replaced all ten drawings for aragorn, boromir, warrior_minas_tirith, gondor_archer, mt_spear, imrahil, dol_amroth_knight_foot, madril, earnur_mounted, mt_spearshield and mt_fountain_guard. Rebuilt the other 47 from their individual full-scale source drawings with the field and close-up palette shared. Rechecked the bow in recoil and the two new spear-and-shield strips on dark backgrounds. The 291/510 initial reviews include 94/510 reviewed against Dáin. The other 416 still need comparison, including 219 pending first reviews.

Passed check-art, pack-lances --check, motion, gallery, shield, charge, omens, quartermaster and 15 test.gd checks. Known Godot shutdown warnings in test.gd and omens. Repeated motion and gallery after the last two replacements. Chromium touch at 960×540 via compare=dain on Gondor soldiers, heroes and Swan Knights, including both final spear units. No hardware mobile tests. check-web-art verified 5100 display cells and all 12 changed atlas pages matched pixel for pixel.
Next review all 46 Rohan entries from /tmp/w12/ids. Candidate raw and p32 sheets are in /tmp/w12 with rider stride ordering corrected, no Rohan changes applied yet. Inspect mismatched detail or silhouettes against the mounted Dáin original and compare foot and mounted kits, especially Théoden, Grimbold and Guthláf. Check the eight mounted lancers after re-equipping at both scales. Keep existing custom motion layers. Recheck the remote heads before publishing.

Wave 11 published from source 3edd09b7 to main 2ee88805. GitHub Pages deployment 8877711973 succeeded. Verified the 510 remote strips, archive and asset tree hashes and the unchanged font.

### Wave 12, Rohan

Built directly from last-warband-sprites at a3b73f29 over main 2ee88805, retaining current UI, rules, sound and fonts. Keep using this branch for the Godot game.

Reviewed all 46 Rohan release strips at board size and their larger versions against the Dáin reference and supplied tokens. Fourteen complete ten-pose redraws are theoden, theoden_foot, eomer, eowyn_mounted, elfhelm_mounted, deorwine_mounted, grimbold_mounted, gamling_mounted, harding, harding_mounted, guthlaf, hera, hera_mounted and war_hound. Rebuilt 32 from individual full-resolution source illustrations with matching 32-colour field and detail strips. Equipped the eight lancers at both sizes with the additional weapon palette and inspected their grips. Checked shield side and horse emblems, sword hand at contact, cavalry strides, braid, fur and beard continuity. Fixed Guthláf’s flag reversing in the alternate stride and his horse shrinking in the last pose. Harding pale edge candidates dropped from 12.11% to 0.08%. Per-character notes and web hashes are in reviewed.tsv and style-reviewed.tsv. 140/510 Dáin comparisons, 291/510 initial reviews, 219 first reviews pending.

Passed pack-lances --check, check-art including all 104 indexed entries, check-motion, check-gallery, check-quartermaster, check-charge, check-shield, 15 test.gd checks (known Godot exit resource warnings), check-web-art (5100 cells), 11 changed atlas pages pixel matched. Chromium touch emulation 960×540 compared with Dáin. Last pass after the flag correction repeated motion, gallery, export, web and both Guthláf views. No physical phone test.

Next Mordor 46. Temporary working material in /tmp/w13, catalog assembled from the 41 wave 4 entries plus five earlier drawings. Compare orc_tracker against the corrected user sheet, preserve rigid lance anchors on morgul_knight and black_numenorean_mounted and check the large monsters against infantry. Use art/reference/STYLE.md. Never change the two original Glorfindel sheets. Keep the user’s mounted Dáin as first visual reference and reject smooth glossy 3D work.

### Difficulty (Claude)
The user found the released game far too easy. Causes: 24 points of orcs against a band of 232 in the first battle, hardly any enemy hero, commander missions won in round one (the captain stood in the front rank), survive after five rounds, breakthrough with two men, 40,000 idle gold late.
- Host by worth (journey.target, raise), captains in nearly every battle, veterans, tighter pay, drills 60 + 40 per lesson, commander behind his men with two more wounds, seven rounds to survive, half the band through, four points to scout.
- An elite host used to change between map and battle; it is seeded now.
- check-host.gd is new, README "Difficulty" has the numbers. Not deployed yet.

### Wave 13, Mordor and three Fell Beasts

Wave 12 deployed 73c031fa / d1ade753, Pages 8878154199 succeeded. Built wave 13 from last-warband-sprites 4eae8b37, including the new campaign difficulty and current UI, sound and fonts. Keep building from this branch.

Reviewed 46 Mordor strips with the mounted Dáin style reference. Thirteen complete redraws, replacement preparation and rally drawings for two more trolls and 31 reindexed from individual art. Kept the corrected orc tracker grip, lance alignment for both riders with added lance layers and the two original Glorfindel sheets. Kept the live Aragorn, Boromir, Gondor archer and Minas Tirith warrior art after comparing against the user's paired in-game capture. Discarded the four more simplified candidates.

Three new 11-pose flight sheets in game/flight include an internal glide in cell 10. The king has an armoured mount, fixed crown, flail and a flaming steel sword. The hooded wraith rides the ordinary long-necked mount, with matching riderless form. Named 40mm horse riders remain cavalry. All use aligned 3x field display with matching 2x detail strips and 1x card and atlas entries, with the same palette at every size per creature. Removed the old four-frame override in game and web gallery. Pale edge candidates on the king went from 5.08% to 0.03%, ordinary variants 0.00%. 189/510 Dáin reviews and 294/510 initial reviews. 216 pending an initial review.

Verified pack-lances, 5098 unique atlas poses plus the watcher animation, check-art including flight and 153 indexed entries, motion, gallery, quartermaster, charge, shield, host and 15 test.gd passes (existing resource warnings at exit), all 5100 web cells and all 14 changed lossless atlas pages. Chromium touch 960×540, eight units reported zero errors before the 95-second script timeout, remaining three passed in a separate run. No physical phone test.
Next Isengard 30 in /tmp/w14. Reference and 32-colour candidates ready. Recheck troll arms, captain, crossbows, warg rider edge cleanup, gathered flock, corrected Saruman and sapper poses.

## Field sounds
- Source baseline 0668746, Pages baseline 8e97c62. 11 original ElevenLabs effects plus 36 deterministic variations from node last-band/field-sounds.cjs. The generated WAV files and imports are checked in. Re-running the generator does not replace the ElevenLabs takes.
- Godot 4.6.2 check-sounds.gd passed (47 streams, battle calls, mounted units, misses, plate hits, defeat, rotation, mute). Full test.gd passed its assertions with resource warnings on shutdown. Web export preserved all original pack paths and adds 47 sample/import pairs. Local Chromium 915x412 boot and score playback passed with the score folder present. No physical device test.
- Next check on a phone: compare mounted charges, ranged misses and a siege volley at normal and quiet settings.

### Wave 14, Isengard

Wave 13 source 06687462, release 8e97c623 Pages deployment 8878889487 succeeded. Fast-forwarded to c518e65b and main 0989a275 while verifying this wave. Kept all 47 field sounds. Keep building from last-warband-sprites.

Reviewed 30 Isengard units at both sizes against the boar-mounted Dáin. Repainted the captain, crossbow, troll and mounted orc spearman, with a second captain pass to keep the shield visible during the thrust and two individual retakes for the rider's grip and thrust. Repacked 26 from their individual originals keeping the revised grip corrections for the staff and torch and all the birds in the flock. 219 of 510 Dáin checks, 294 first reviews, 216 pending first reviews.

Passed pack-lances, check-art (183 indexed plus three 11-cell flight sheets), motion, gallery, quartermaster, shield, charge, host, 15 test.gd checks with known shutdown resource warnings, check-web-art, 8 changed atlas pages pixel matched, Chromium touch 960×540 six comparisons. After the sound merge repeated the 47 stream test, motion, 15 test.gd checks, Web export and 3 touch cases including the armoured mount. No hardware tests.

Next 67 elves prepared in /tmp/w15 excluding the two separately protected Glorfindel sheets. Compare both mounted and dismounted variants. Keep the four rigid lance anchors and all bow overlays.

## Skill audio
- Based on 0d397e8 / Pages be4fb81. Run node last-band/skill-sounds.cjs to regenerate 274 deterministic sounds. The same hero act shares a cue across equipment variants. The existing player pool handles skill audio and the resource cache retains at most 24 recent skills.
- Godot 4.6.2 check-skills.gd passed for 274 cues, casting outcomes, mute and cache. All 15 test.gd PASS groups printed with the known resource warnings at exit. Web export included 274 imports. Local Chromium boot and music check passed.
- Next check on physical speakers: compare warning and release for each boss, and skill legibility during automatic combat.

### Wave 15, Elves and remaining earlier drawings

Wave 14 source 0d397e89, release be4fb81b Pages deployment 8879043141 succeeded. Integrated skill audio from 2afc40e1 and bcb42b64 before exporting from last-warband-sprites. Keep 274 skill and 47 field audio cues.

Reviewed all ten poses for 67 elves, with full repaint of elf_swordshield and elf_spear for missing shields and cirdan_mounted for the embroidered caparison, including a second wind-up pass to keep one sword. Repacked 64 from their individual originals, retaining four rigid lances. Also compared the two protected Glorfindel variants, cave troll and five eagles with Dáin in release motion order without changing these eight sheets. Both ledgers now cover 294/510. 216 pending.

Passed lances, check-art (250 indexed), motion, gallery, quartermaster, shield, charge, host, sounds, 15 test.gd groups (known shutdown warnings), all 5100 web cells and 16 atlas pages. Eight Chromium touch comparisons at 960×540. After audio integration repeated skills, sounds, motion, 15 test.gd groups, Web export (274 cues), and three touch cases. No physical device tests.

Next Moria, 18 pending including the layered Watcher. Keep moria_goblin in band with the stride exception. Then Angmar.

### Wounds, death, builds, facing, Hangul letters (Claude)
- User: wounds must not heal by themselves after a battle; the fallen are out for good as in the tabletop game, with relics and events that bring them back. Done, see README "Wounds and death". check-scars.gd.
- User: fighters sometimes look away from the enemy. Facing was set once per walk or blow and never again. `face_foes()` keeps it. All 280 sheets checked, every drawing faces right. check-facing.gd.
- User: a random build per soldier so that sizes differ. `company.BUILDS`. check-builds.gd.
- User: too much English. Only Victory, Defeat, Battle and Round stay. `game/letters.ttf` is our own Hangul from letters.py. **After adding Korean words to buttons run `python3 letters.py`.**
- Automatic muster fielded too many when several recruits were identical (dictionaries compare by value). Uses is_same now.
- Hosts, pay and heal prices were rebalanced for permanent death. Command bar letters all one size (user request).

### Wave 16, Moria
Wave 15 live, 42fd48c6 / 3fee2c1f, Pages 8879157182. Repainted 18 Moria fighters × 10 poses including the Watcher's independent raised tentacles and whirlpool. Fixed baseline, blade and quill hands, shield edges and guard poses. Reviewed the 180 release frames alongside Dáin. All 510 rows now require independent command and defeat drawings. 312/510 reviewed including two protected Glorfindel references, 198 pending.
Verified ledger against web art, 5100 unique cells, lances, gallery, motion, test.gd (15 groups, existing exit resource warnings), host, quartermaster, sounds and touch Chromium at 960x540. Integrated faa0b423 (wounds, deaths, builds, facing, muster), rechecked gallery/motion, scars, builds, facing, muster, host, quartermaster, tests, re-export and Chromium Watcher / Goblin King. No hardware test.
Next 28 Angmar entries. Preserve three reviewed flight units and both Glorfindels. witchking_foot_mace is on band.png with swapped columns.

### Wave 17, Angmar
Wave 16 live, 0b5d32fd / 2b1e941e, Pages 8879455674. Retained 82832efd difficulty/HUD changes. Redrew 28 × 10 field and gallery poses with 32 colours per character. Four crowned Witch-king forms now include blade fire in the appropriate frames. Removed the stale separate flame overlay from the roster and aligned the command embers. Retook the mounted flame sword arm, various attacks, Tainted hurt, Khamûl defeat and both Dark Marshal order poses. Reworked Khamûl and Dark Marshal helmets to match dismounted. Adjusted Gulavhar's two strides. Preserved all three flight sheets and both Glorfindels.
Compared all 280 release poses with Dáin. Art, 296 shared palette rows, lances, motion, gallery, quartermaster, charge, shield, host, scars, builds, facing, muster, 47 streams, 274 cues and 15 test.gd groups passed (existing exit warnings). 8 changed field pages and all 5100 release cells compared. Chromium emulating touch 960x540, 8 entries, then rechecked Gulavhar, Witch-king flail, Khamûl mounted after size correction. No hardware test.
Ledger 340 reviewed / 510. Next: 10 Angband units plus Scatha and Smaug. Recheck proportions with Dáin, match the existing individual equipment, preserve ringbearer.zip.

### Wave 18, Angband, Scatha and Smaug
Wave 17 live, 9a8ab151 / c59022e8 Pages 8879685590. Redrew 10 Angband units plus Smaug and Scatha, 120 poses. Retook Smaug's command forelimbs, Ancalagon and Carcharoth hit poses, and Boldog's grip. Checked relative scale, grounded Glaurung and Scatha and inspected all 120 registry frames against Dáin. Retained both Glorfindels.
Art checks passed for 510 characters and 308 shared palette rows. Motion, gallery, sound and rules tests passed with existing Godot exit warnings. Checked 5100 Web cells, 8 affected field pages, Chromium touch emulation for seven units. No physical phone test.
Ledger 352 reviewed, 158 pending. Next 14 Arnor, including the knight lance overlay and four mounted pairs. Keep ringbearer.zip.

### Portraits after a redraw (Claude)
- The turn strip and result page cut heads out by `game/faces.json`. Redrawn sheets had moved 187 of them (goblins showed a weapon, Boromir lost his forehead). **After every art wave:** `godot --headless --path game --script ../dump-idle.gd`, then `python3 faces.py /tmp/idle.png /tmp/idle.json game/faces.json`, look at them and correct odd ones in BY_EYE.
- Builds are 6–7% apart now, 13% looked awkward to the user. Keep them within 5–8%.

### Wave 19, Arnor
Wave 18 live, 03beb88a / c456cd31 Pages 8879802690. Kept HUD 4f06934f and portraits/builds 65b4052d. Drew all 140 poses including four mounted counterparts. arnor_knight uses a single lance with 10 individual grips in pack-lances.cjs. Retook Elendil thrust, Arvedui mounted shield in recoil, Arathorn mounted grip in windup. Reduced bright matte on arnor_warrior. Reviewed all 140 with Dáin and adjusted portrait coordinates by eye after dump-idle. Rechecked both Balrog strikes after user confirmed previous fix.
Art 5100 poses, 322 shared palette strips, gallery, sound, motion, builds, host, quartermaster, 15 test groups passed with existing shutdown warnings. Verified all web cells, 4 changed pages and Chromium emulated touch for six entries then refined warrior and tested again with knight. Re-exported after 3c00c9ef with updated portraits and tested Halbarad, Arathorn and warrior. No hardware tests.
366 reviewed, 144 pending. Next 12 Gundabad. Recheck weapon continuity for three Azogs, both Bolgs and both spearmen. Update faces after import.

### Wave 20, Gundabad
Wave 19 live, 3208a5ca / 7cb91af6 Pages 8880060771. 12 individual sheets x 10 poses. Retook all three Azog and both Bolg melee contacts, Yazneg and Fimbul spear windups and Narzug bow draw. White warg, barded white warg and tawny warg keep distinct tack. Inspected all 120 frames with Dáin, including relative Stone Giant height. Reviewed pale edge flags on Bolg with dark background. Added review-faces.cjs for inspecting the face coordinates beside full standing units, adjusted faces after dump-idle. Details in art/reference/STYLE.md.
Art 5100, 334 palette strips, lance, builds, motion, gallery, quartermaster, hosts, sounds, skills, test.gd all 15 groups with previous shutdown warnings. Web 5100 drawings checked and 5 changed atlas pages matched. Touch emulation 960x540 for Azog (foot and white warg), Bolg mounted, Stone Giant, Fimbul and Narzug. No physical phone test.
Ledger 378/510, 132 pending. Next 23 Harad. Keep an eye on distinct Haradrim spear designs, howdah and serpent equipment. watcher_karna is a human twin sword fighter despite the tentacle token. Keep current gameplay, font archive, Glorfindel references and Dáin style anchor.

### Wave 21, Harad
Wave 20 live, 51c73ba9 / 89188a13 Pages 8880191267 success. 23 full repaints x 10 poses. Replaced 18 individual poses after review including the Golden King ready grip, lost shield and doubled axe bit on Abrakhan Guard, short Serpent Guard weapons, the Mahud tamer's horn, camel arms and four pennants. Rechecked the three windups and two other spear poses after long shafts shrank their figures. See reviewed.tsv. Compared all 230 poses with Dáin at game scale, inspected the two pale edge flags (feathers and steel) and corrected face crops after dump-idle.
Art 5100, 357 palette strips. Lance, builds, motion, gallery, quartermaster, hosts, sounds, skills, test.gd 15 PASS with existing shutdown resource warnings. Web 5100 drawings and 5 changed atlas pages verified. Chromium emulated touch 960x540 for haradrim_raider, mumakil, mahud_camel_raider, golden_king, watcher_karna and knight_of_umbar. No physical phone.
401/510 reviewed, 109 pending. Next 10 Easterling, 5 Rhun, 5 Umbar. Check lance grips and bow release, chariot team, Khandish chief mounted. Retain both Glorfindel references, Dáin style anchor, current gameplay and font archive.

### Wave 22, Easterlings, Rhun and Umbar
Wave 21 live, b6be56ca / 119d9233 Pages 8880429383 success. 20 full repaints x 10 poses. Replaced 19 individual poses after checking handedness, the two chariot horses, grips, bow release and rally. Three new sets of lance anchors (dragon_knight, variag_horseman and easterling_kataphrakt), for both field and detail scales. Reviewed the 200 release poses beside Dáin and retargeted 12 portraits after dump-idle. See reviewed.tsv for individual notes.
Art 5100, 377 palette strips. Lance, builds, motion, gallery, quartermaster, hosts, sounds, skills, test.gd 15 PASS with existing shutdown resource warnings. Web 5100 drawings and nine changed atlas pages verified. Chromium emulated touch 960x540 for amdur, easterling_kataphrakt, dragon_knight, khandish_chariot, corsair_bosun and dalamyr. No physical phone test.
421/510 reviewed, 89 pending. Next 10 Dunland, 4 Beorning, 3 Dale and 2 Bree. Compare wolf pelt, axe, shield and beard on both Thrydan poses. Preserve both Glorfindel references and Dáin style anchor, gameplay, and font archive.

### Portraits, front view everywhere, heights (Claude)
User: the portrait in the lower HUD often showed a body; old top-down structures still turned up; check heights that do not match.
- `game/heads.png` replaces cutting from the field sheets. **faces.py has a new call**, see README "Portraits". Run it after every art wave, otherwise portraits keep the old drawing. BY_EYE is gone, squares set by eye live in faces.json.
- `game/expedition/` (18 top-down maps, 6 tokens, units.webp) and pack-art.cjs removed. New props.png (props.py), walls.png and barricade/stakes in works.png. Strongholds and menu cards now use the same floors as battles.
- 34 scales corrected in stature.cjs and field/catalog.json (keep both), 13 single-pose corrections in colossus.EVEN. When a sheet in EVEN is redrawn, remove its entry. Fighters no longer kneel beside an enemy, that made half the line look short.

### Wave 23, Dunland, Beornings, Dale and Bree
Wave 22 live, 74d506f9 / 0908ba8e Pages 8880747716 success. 19 full repaints x 10 poses. Replaced 16 poses after checking axes, extra limbs, shaman staff, Dale shield side, bow releases and mounted rally. Verified all 190 beside Dáin at game scale, rechecked Beorn bear after reducing pale matte around the fur. Compared Thrydan on foot and on horseback. See reviewed.tsv. Integrated f7986de5, including the new head portraits, front view assets and height adjustments except for two obsolete multipliers on newly drawn Dale and Dunland warriors. Rechecked and baked 19 head crops via the new heads.png pipeline. Updated STYLE.md and removed the stale pack-art.cjs call from build.sh (bash -n and script paths checked).
Art 5100, 396 indexed strips, lance, builds, motion, gallery, quartermaster, hosts, sounds, skills, test.gd 15 PASS (existing shutdown resource warnings). Chromium emulated touch 960x540 for both Thrydan, Beorn, beorn_bear, dunlending_archer and dale_guard, all 5100 web drawings and 8 changed pages checked. No physical phone.
440/510 reviewed, 70 pending. Next Dead 4, Dol Guldur 9, Ent 4 and Fangorn 1. Recheck scales of dead_rider, dead_soldier, dead_spearman and forsaken after redrawing. Preserve both Glorfindel references, Dáin style anchor and font archive.

### One measure on every card (Claude)
User: fighters on the hiring screen were all different sizes. Cards scaled each sheet to its full height and width, so a banner, lance or cloak shrank the man and a hobbit was as big as a troll. `camp.stand()` draws everybody by the height of a man, feet on one line, and cuts off what sticks out of the frame. Used on hiring, camp, factions, spoils, map, legends, strongholds, shop, promotion and the ending. `portrait()` is only for single large views now.

### Wave 24, Dead, Dol Guldur, Ent and Fangorn
Wave 23 verified b74b1407 / f1295fb8 Pages 8881224424 success. Integrated the latest card size changes from 6eb8f1d4. Redrew 18 individual units x 10 poses and replaced 12 poses after inspecting the new art. Fitted dead_rider with a rigid 116px spear for both resolutions, retook charge and defeat. Restored the necromancer's jewel, matched staff hand and offensive reach, replaced a missing king's sword, two cut-off Castellan blades and a switched sword hand on forsaken_mounted. Quickbeam reaches with branches, no bow. Removed the four obsolete size multipliers for the newly painted sheets. Reviewed all 180 frames next to Dáin, fixed heads showing leaves or spider backs and baked the new portrait atlas. Notes in reviewed.tsv.
QA: lance grips, art 5100, 414 indexed strips, builds, motion, gallery, quartermaster, hosts, sounds, skills, test.gd 15 PASS (existing shutdown resource warnings), Chromium 960x540 touch emulation for dead_rider, king_of_the_dead, spider_queen, forsaken, forsaken_mounted, ent and huorn. 5100 web cells and 9 changed pages compared. No hardware phone test.
458/510 reviewed (including previously drawn units inspected at game scale), 52 pending. Next Doriath 6, Maiar 8, Mirkwood ranger, Other 3 and Huan. Check the six size multipliers for the new sheets. Then Men, Numenor, Dol Amroth and the Shire. Preserve Glorfindel and Dáin references and the font archive.
### Fighters on their own, all portraits from the sheets (Claude)
- User: automatic play per unit. `u.auto`, see README "Automatic play". check-entrust.gd.
- The first nineteen (band.png) had older painted portraits that no longer matched their sprites (warg rider, goblin, orcs). They are in heads.png now, index = art number; portraits.png is gone.

### Opening call and who leads the enemy (Claude)
- User: the shouting at the start of a battle sounds wrong. `foley.muster()` now blows our own people's horn, with drums under it for bosses, trials and sieges. host.wav and dread.wav (crowd voices) are deleted.
- User: Annatar turned up in the first stages. `journey.raise()` took any captain of the faction within the budget. Now `in_tale()`: LORDS never lead ordinary hosts, WAR_OF_RING / OLD_ENEMY captains stay in their own chapters, DEAREST caps their price before stages 5, 10, 15 and 20, and no person appears twice. check-host.gd covers it.
- Live: 0efa8298 / main a001da0c, Pages 8881853215 success.


### Wave 25, Doriath, Maiar, forest and river
Wave 24 verified 053e626a / 1d7846db, Pages 8881623205 success. Integrated 42950ac3 for fighter automation, all 510 head crops, horn and campaign changes. Repainted 19 units x 10 poses, including one complete retake of Daeron to keep both hands on a single flute. Replaced 20 individual poses after review, notably Beleg's draw/release and salute on foot and horseback, Lúthien's extra hand, Mablung's duplicate blade, and both sword and staff for Gandalf. Removed six stale size adjustments. Rechecked the 190 game frames with Dáin, cropped Huan's face rather than back and the rabbits rather than luggage, retained the latest 491 other portraits.
QA: lance check, 5100 cells, 433 indexed strips. Godot 4.6.2 entrust, builds, motion, gallery, quartermaster, hosts, sounds, skills, test.gd 15 PASS with shutdown resource warnings. Chromium touch emulation 960x540 checked gandalf, gandalf_mounted, gandalf_white_mounted, luthien, beleg_mounted, huan. All 5100 web cells and 11 changed atlas pages agreed. No hardware test.
477/510 reviewed including earlier art, 33 remain. Next Men, Numenor and Dol Amroth (19), Shire (14). Preserve Dáin, Glorfindel both and the four approved Gondor sheets, and the Ringbearer font archive.


### Wave 26, Men, Númenor and Dol Amroth
Wave 25 verified 53c8d240 / b0390c21 Pages 8881920508 success. Repainted 19 individual units, 190 poses, 17 pose replacements. Compared foot and mounted Tuor, Túrin, Húrin and Anárion, corrected Tuor's curved weapon, shield side in both Anárion thrusts, Barahir's swapped sword, Húrin's reach and both archery releases. Marked the ten grips for the Númenórean knight's rigid lance at both sizes. Removed obsolete edain_warrior and elendur size adjustments. Corrected portrait crops including Beren.
QA: 5100 cells, 452 indexed strips, rigid lance check, builds, motion, gallery, quartermaster, hosts, sounds, skills and test.gd 15 PASS (existing exit resource warnings). An unseeded check-entrust run ended before six waits. Reproduced with seed 510 (5 auto, 4 manual, won early). The test now uses a fixed fight and requires card controls to actually run after 6 manual waits. Three passes at 6 auto, 6 manual. No gameplay change. Chromium 960x540 emulated touch with tuor_mounted, turin_mounted, numenorean_knight, anarion_mounted, dol_amroth_swordshield. 5100 web cells and 8 changed field pages matched. No hardware test.
496/510 reviewed including the earlier individual drawings. Last group is Shire (14). Keep the two Glorfindel originals and the approved Dáin and Gondor art.


### Wave 27, Shire and final roster review
Wave 26 verified 0b0f342b / 102259d1, Pages 8882054638 success.
Repainted all 14 Shire units and inspected all 140 poses at display size against mounted Dáin. Replaced 15 individual poses, including the Shirriff's two-handed grip, the Bounder's release, Sam's pan and dagger and Bilbo's book hand. Checked each portrait and corrected the crops to meet the 24 px minimum after the first chronicle test flagged undersized crops.
The 510 IDs in redraw.tsv now all have a motion note and a matching visual review in reviewed.tsv and style-reviewed.tsv. The starting ledger at e788caf9 had 499 pending, 9 needing reinspection and 2 references. All 491 individual strips and 19 band rows changed since then. The reference art is preserved in art/reference. Use the approved Dáin for rendering and Glorfindel for proportions. The 502 detail sheets and 8 existing bespoke layouts (Glorfindel pair, cave troll, five eagles) have separate release files. Verify any later build with node redraw-ledger.cjs --verify "$out" | cmp - redraw.tsv and recheck changed drawings before updating the records.
Final checks passed for builds, entrust, motion, gallery, quartermaster, host, sounds, skills and all 15 test.gd groups. Check the Godot logs for SCRIPT ERROR as well as the exit status. Existing headless exit resource warnings remain. Chromium touch at 960×540 tested frodo, samwise, bilbo, lobelia, hobbit_shirriff and farmer_maggot against Dáin. No hardware phone test. All 5100 web pose cells and seven changed field pages matched. Continue to build from last-warband-sprites and publish only warband on main.


### In-game palette and motion review
Wave 27 verified 93048aa2 / b6741ff0, Pages 8882195827 success. See [combat comparisons](warband-field-review/README.md). Captured 510 fighters at seven fixed combat beats, plus 49 wide captures for large bodies and flyers. Compare with review-field.gd from last-band/game. Removed texture-size-based lighting that changed contrast with zoom and atlas selection. Toned both ranger Aragorns in the renderer and portraits, kept the Black Gate costume separate. The source strips are unchanged. Registered 16 stride pairs, separated mounted Glorfindel's ready and guard poses, removed brief guard flashes during normal attacks and kept the five dual-weapon bow sets active for ranged targeting and sentry fire.
Godot 4.6.2 checks passed for motion, gallery, builds, shield, facing, entrust, skills and test.gd (15 groups, existing resource warnings at shutdown). Chromium touch reached Gondor vs Mordor at 844×390. Checked four gallery pairs at 960×540. No hardware phone test. For follow-up, use the capture script for pose registration and watch real-time skills separately. Keep building from last-warband-sprites and publishing only warband on main.

### One turn of automatic play, kills, defenders leave the wall (Claude)
- User: choose a fighter while playing by hand, press 자동, and he plays that turn; not a setting. The lasting switch, the list under 자동 전투 and the button on the fighter's page are gone. `next_turn()` clears `u.auto`.
- User: show kills in the profile. `battle.slain(u)`, on the unit card, in the profile sheet and on the fighter's page.
- User: on wall maps automatic friends stay caged in. Three causes: every tile outside cost 60, comrades on the rampart blocked the way, and captains cheered / spearmen braced behind the wall every turn. See README "Automatic defenders" and check-siege `sortie()`.

### Continuous combat review and effects

Based on 074b965a, including the one-turn switch, kill counts and sorties. See last-band/DUELS.md for reproduction. Recorded 510 seeded engagements at 24 Hz. Visually compared nine moments per fighter and 62 wider views, then replayed all 510 after tuning. Reviewed individual frames, not 510 full real-time playthroughs. Do not infer coverage of all skills or gear from this test. The second pass checked 25,115 frames, 59 ranged attacks and 89 counters. Stone throws have a separate stationary run of 24 units and 844 frames. Refreshed the three flame recordings after registering the mouths. The public warband/duels/ directory has one MP4 per fighter and a searchable viewer. Keep that directory when updating the game. Refresh affected clips after animation changes.

Changed continuous charge travel, reach, aerial landing and recovery, sentry projectiles, stone throws and dragon breath, with 36 original short combat effects. Existing artwork and music remain. Tests passed for motion, sounds, omens, gallery, charge, facing, shield, entrust, skills, siege, builds and all 15 test.gd groups. Existing shutdown resource warnings remain in omens and test. Chromium touch checked the 844×390 web fight, plus viewer playback, frame stepping, mute, filter, speed and portrait rotation. No physical iPhone test. Next review should cover extra actions in crowded multi-unit battles. Rebuild from last-warband-sprites. Publish only warband on main.

### Contact, landing sound and crowded fights

Continue on last-warband-sprites from the changes after e6ee8c38. Rebuilt the 36 original short effects, separated skill and ground impacts and preserved drawings, stats and music. Contact now holds the attacker at the point of a counter. Landings use the first grounded pose. Large foreground bodies fade according to projected overlap. Ground bursts sit behind the combatants.

Recorded all 510 duels again in Godot 4.6.2 at 24 fps and refreshed the MP4 files. See last-band/DUELS.md. The two-fighter trace checked 25,115 frames, 59 ranged attacks, 89 counters (at most 2 px horizontal separation change on contact), and 317 falls. A separate 24 stationary throws covered 844 frames and 14 falls. Each of the 331 falls had exactly one cue on its first grounded frame. Automated trace review plus selected visual comparisons. The separate rendered check-impact test passed 30 falls at three speeds, a sentry kill, a 10-unit barge, simultaneous landings and mute.

Motion, gallery, sounds, omens, charge, facing, shield, entrust, skills, siege, builds and all 15 test.gd groups passed. Existing resource warnings on shutdown in omens and test. The old save shape resumed on the same turn in 7 of 7 cases. With autosave enabled on both paths, 4 of 7 also matched final outcomes and survivors, the same as the e6ee8c38 control. Chromium touch at 844×390 loaded the Web export and duel viewer. No physical iPhone check. Publish only warband/index.html, warband/index.pck and warband/duels/ on main. Next investigate later auto-battle divergence after resuming, particularly turn order, random draws and reinforcement timing.

### Tasks on automatic, names, roll of the fallen (Claude)
- User: improve further. Measured automatic play on nine missions (32 battles each): it won almost only by killing everyone. `game/aims.gd` sends men to the marked places. Won by the task: scouting 0 to 18, purge 1 to 21, hold 8 to 15, rescue 3 to 7, breakthrough 0 to 5. Wins: scouting 16 to 21, purge 18 to 23, the others within two or three of before. The cart now moves three tiles with two men beside it.
- Names from kills with a small bonus (`perks.NAMES`), the roll of the fallen in 업적, progress of escort and breakthrough in the objective.
- Tried and dropped: a penalty for tiles many enemies can reach. Losses stayed the same.

### Chapters that hang together (Claude)
- User: make the game far tighter, everywhere. Found by measuring: missions won changed nothing at the chapter's end, all fourteen chapters were alike, a run was always 70 battles.
- `game/front.gd`: schemes of the lord, gains for the last battle, three roads to choose from, run length 20 / 40 / 70 with an option to march on, limited retries (`beaten`, `spent`) with relief when beaten back. Screens "route" and the new "new"; places ahead on the map can be tapped.
- Dice: wounds were capped at 6+, so defence more than two points above strength did nothing, and every blow of a monster ignored armour. Now 6/4+ and on, monsters count armour two lower, only the brutal power ignores it. Boss hosts got bigger (`raise`, .55 to .72) because gains take some away.
- Bot, 16 runs of 20 battles: easy 13 finished (before the retry limit), normal 9, hard 3. Boss battles, 60 each: no gains 32 won and 70% lost men, four mixed gains 44 won and 49%.
- Fixed: 새 원정 on the end screen did nothing.

### Size of the great powers (Claude)
- User: Morgoth is far too small, adjust sizes overall. Drawn body heights on the field (a spearman is about 75): Morgoth 140 to 252, Melkor 154 to 232, Sauron 114 to 158, Ungoliant 170 to 213, Glaurung 201 to 233, Gothmog the Balrog 210 to 245, Shelob 117 to 144, Carcharoth 124 to 153; Huan, Draugluin, the werewolves, the spider queen and the goblin king a little. Scales are in `stature.cjs` and `game/field/catalog.json`; keep both when redrawing.
- `expedition.headroom()` keeps giants out of rows where the turn strip would cut their heads. `camp.loom()` draws the lords on the new expedition page.
- User: look through everybody else too. All 510 lined up by people, every pose measured (body without blades, median of the sheet). 33 changed: lone wargs as big as ridden ones, camels above horses, the banner bearers' horses, Mirkwood spiders, Scatha, the Necromancer, Thingol, Azog on foot up; Rúmil, Orophin, Arvedui, Ghân-buri-Ghân, Thrydan mounted down. `last-band/resize.py id=1.1 ...` writes both scale files. Three sheets got pose corrections in `colossus.gd` EVEN.

### Motion and treasures (Claude)
- User: better motion; more varied items and relics that belong to Middle-earth.
- `game/limbs.gd`: weight between the painted poses (run, wind-up, recoil, about-turn, fall, victory cheer), a trail of the last pose in blows. The glare of a hit used to be frozen over the victim by hit stop for 0.3 s; it now runs on. The results open 1.15 s after a victory.
- `game/hoard.gd`: 25 relics (52 in all), 8 sets, 20 gear (75), 7 supplies (19) with effects that change play. Soldiers carry one plain piece. Enemy captains carry gear and lose it with their lives. Icons: `wares.py`, `wares_set.py`.
- Bot, runs of 20 battles: normal 7 of 10, hard 1 of 8 (before 9 of 16, 3 of 16).
- Fixed: the page of a lost expedition broke off when a fighter without kills was on it. ㅢ in our letters stands clear of the ring, 의 read as 이.
- On the branch, not deployed: everything since main c8862f3d. Built and run in a phone-size browser (emulated, not a real phone).

### More treasures, all icons one pixel-art style (Claude)
- User: more of them, check the older relics and gear too, one design, "도트화풍으로".
- All 203 icons (76 relics, 100 gear, 27 supplies) go through `last-band/dots.py`: 48x48 grid, shared palette, 16 colours, one outline. Drawings are in `last-band/icons/`.
- 24 relics, 25 gear, 8 supplies more, sets 8 to 12. Older gear that was only one more number got an effect (Angrist, Gurthang, Aeglos, Grond, the named horses, the Elfstone, the map of the north, the plate of Erebor).
- Host grows 1.5% per relic (max 20%, not on easy). Bot, runs of 20 battles: normal 7 of 10, hard 1 of 8.
- Not deployed.

### Tales, names, feuds, sites, the book (Claude)
- User: more varied, more of the world to sink into, more fun.
- `stories.gd` (12 tales in 3 parts, third ways by companions for all 50 road events, 16 riddles of our own), `callings.gd` (names for soldiers), `annals.gd` (book of the expedition), `feuds.gd` (18 old enmities, lines of about 75 heroes), `sites.gd` (8 kinds of old things on the field), `fables.gd` (lore of the 76 relics, tap a relic). Check: `check-tales.gd`.
- Bot, runs of 20 battles: normal 7 of 10, hard 2 of 8, as before.
- All checks pass, web build runs in a phone-size browser. Not deployed.

### Lords and lands (Claude)
- User: "더 개선해보자". Weak spots found by looking at the fights: 14 chapter lords shared six area attacks and one rage, several died in round 1 or 2, and maps differed only in how many rocks they had.
- `game/lords.gd`: every lord has his own attacks (33 in all), each told a round ahead with its own answer, a weak point and two moods (the Witch-king loses his beast, Azog mounts, Ungoliant starves, Ancalagon falls on whoever is below). He tells the first attack as the battle opens and holds at two thirds and one third of his wounds until the round is out.
- `game/realms.gd`: one trait for each of the 18 maps. Shown on the road page, on deployment and in the rules (new page of lords and lands).
- Bot, runs of 20 battles: normal 6 of 12, hard 0 of 4 (before 7 of 10, 2 of 8). Lord fights now last 3 to 11 rounds instead of 1 to 3. The second lord was eased after a first measurement.
- Automatic play dodges and answers the new attacks. `check-lords.gd`, all other checks pass. Not deployed.

### Camera, safe saves, first steps (Claude)
- User: "더개선해보자". Played a new expedition by touch in a phone-size browser and fixed what got in the way.
- Found: browser saves often broke off ("Failed to save IDB file system: No such file or directory"), because files were renamed and removed while the browser copied them. This is in the deployed version too. `game/vault.gd` writes in place; no error since, and a battle survives a reload.
- `game/director.gd`: the camera leans in on duels. Setting "전투 카메라".
- Draft and hiring: "추천 선택". Map: "정비" beside "출전 배치", marked when the band could be healed, filled up or enlarged; the same mark on the tiles of the camp.
- Duel result is said from our side, the might button says "역전", floating words no longer cover each other.
- Found: whoever fell before the last wave of a stronghold battle was dropped from the count, so he neither died nor showed in the result ("생존 6/6" of 12). `siege.prepare()` now keeps the fallen of an expedition; `check-siege.gd` holds it.
- The first lord holds only once (`lords.gate()`), as he had become a wall. Bot, runs of 20 battles: normal 7 of 14; hard 0 of 4 before that change.
- All checks pass. Not deployed.

### Readable words, faults found by random taps (Claude)
- User: "더개선해보자". Looked at every page at phone size (915x412) and let a random tapper loose on the game.
- Words: 474 places were below size 18, some effects cut to fit. All small sizes raised, long effects on two lines, rules pages rearranged (one row lay outside its sheet). `check-letters.gd`: 61 pages, no fault.
- Found: on the level 절망, 10 of 14 chapters had no lord at all in `campaign.json`: the last battle was an ordinary one and the camp and map pages broke off. The lords of 어려움 stand there now; `check-lords.gd` holds it for every level.
- Found: a stronghold battle broke when more enemies stood on the field than a wave may hold (`siege.doors()` cut with a negative number).
- Found: the card of a fighter was compared by value with one of the battle before ("Max recursion reached").
- `check-monkey.gd`: 60,000 taps from the title and 48,000 deep in expeditions without a script error after the fixes. Two easy expeditions of 70 battles played through.
- Hosts around lords smaller from the second chapter on, hard a little easier. Bot, runs of 20 battles: easy 3 of 4, normal 3 of 5 (about half over all runs), hard 2 of 14, despair 0 of 4.
- Not deployed.

### Another horse, another look (Claude)
- User: "더해보자 근데 혹시 말바뀌면 기마생긴거바뀌게할수도잇니" (can the rider look different when the horse changes).
- Yes. 14 heroes show the named horse they ride: Shadowfax silver white, Asfaloth white, Brego brown with a black mane, Firefoot fiery with a pale mane, Hasufel dark grey. Where the painting already shows the named horse (Asfaloth, Aragorn's Brego, the white wizard's Shadowfax) the plain horse got a coat of its own. In battle, deployment, war band, member page, shop, results, title. `horses.py`, 27 strips, 4.1 MB, each loaded only when needed.
- The four commonest riders of ours (Rohan riders and red shields, knights of Gondor and Arnor) have three horses each, handed out evenly (`m.horse`).
- A bought horse used to be tied to its first rider for good, and nobody could own two. The stable now has 탑승, 갈아타기 and 내리기; horses without a rider wait in `state.steeds`.
- The name of mounted Gandalf is 간달프(기마), as he need not ride Shadowfax.
- All checks pass, seen in the phone-size browser build. Not deployed.

### Polish (Claude)
- User: "더다듬어봐". Photographed every kind of battle moment and all side modes at phone size and mended what stood out.
- The gallery still had the bare frames of the first version: dressed like the rest, with the fighter's numbers, points, base and his profile; the list of peoples too.
- Duel, shield and challenge trays: the names lay on the heads and at the very edge of the screen, now under smaller heads in the colour of their side.
- Deployment: words about field sites lay on the fighters, now at the left with the picture of the site. In battle they show when the tile is chosen.
- Stronghold: the garrison stood in a heap beside the gate and waves came in one file; both use every other row now.
- Faction battle: riders stuck out of the picture. Long golden buttons keep room for their badges. Portraits in the turn strip slide by time, not by frame.
- `check-letters.gd` reads the gallery and the stronghold pages as well: 72 pages, no fault.
- Forty strongholds on the same seeds: the old order won 30, the new one 38.
- Deployed with everything since c8862f3d as main 1c5920fc. Its Pages run was cancelled by the push of 78609b42 two minutes later, which contains it and went out. The published files were played in a phone-size browser: riders with other horses, the shield layers, no error; the save after a reload was checked on the build before it.
- The Pages artifact is over the 1 GB limit since at least 48d103c5 (a warning in each run). Nothing was removed.

### Mounted shields
- Integrated 420dfaf3. Screened the 103 mounted roster / RIDERS entries in ten poses. The fixes in game/rider_shields.gd are equipment layers inside battle.pose, using each unit's own atlas, detail or coat. Keep the original sheets as input. Théoden carries his round shield on the rein side. Boromir keeps his strapped on the saddle clear of the sword. Also corrected Théodred, Erkenbrand, the Gondor knight, Isildur, Eärnur, Arvedui, Thrydan and Hera.
- From last-band/game, run Godot 4.6.2 with a renderer, --audio-driver Dummy --disable-vsync --script ../check-rider-shields.gd. Passed 39 changed poses, 25 strips including all five alternate coats. Passed check-motion, check-gallery, check-facing, check-charge, check-shield, check-letters (72 pages), and all 15 test.gd groups. Existing Godot resource warnings on exit. Ten new duel recordings (482 frames, zero contact shift). Chromium 844×390 checked three gallery links and Théoden's replay. Next sync the separate web roster previews and publish only warband/ including the 27 coat pages and refreshed clips.

### Rider preview parity
- a7ae7686 has the in-game corrections. The separate browser proof now uses 10 transparent Godot captures from last-band/riders for the affected list cards and the slider. After changing the poses, regenerate these with render-riders.gd as in the README. Chromium verified all 10 attack cards and modal strips. The game still loads the original moves/ strips.
- Publish on top of 1c5920fc (already has 420dfaf3 and the 27 coat files). Only replace the game pack, launch page, roster.html, riders/, duel index and ten changed MP4s. Check Pages for the resulting main SHA.

Mounted shield release completed. Source b17b77af, main 78609b42 on top of 1c5920fc. GitHub Pages build reported built and deployment 8921627946 succeeded. Verified the main SHA remotely and compared the published commit's pack, launcher, roster, duel index, 10 clips and 10 captures against the locally tested build. The cloud proxy returned HTTP 403 on CONNECT to leesh603.github.io, so direct CDN verification was unavailable. No pending publish. For future updates keep building from last-warband-sprites and use the rider preview steps in last-band/README.md.

### Standards and vows (Claude)
- `game/oaths.gd`, `banners.py`, `check-oaths.gd`: eight standards and up to three vows for a new expedition, see README "Standards and vows". New page `oaths`, reached from the new expedition page and, to read, from the standard in the camp picture. `MAX_ARMY` is now read from the standard.
- Machine played 20-battle roads, normal, six seeds each (won): free 3, wall 6, horse 3, bow 2, few 4, hired 4, seek 5, crown 5; free with host+iron+star 4, with wrath+purse+swift 3. Small samples.
- `check-letters.gd` reads 76 pages, no fault. The web build was opened in a phone-size browser: choice, camp, reload.
- Not deployed.

### Release of standards and vows, comrades (Claude)
- Standards and vows went out as main 799b4dca from 55217d96, Pages succeeded.
- New after that, not deployed: `game/fellows.gd` and `check-fellows.gd`, see README "Comrades". New unit fields `beside`, `slain_by`; new member fields `no`, `near`, `fellow`, `shared`, `lost`, `grief`, `avenge`, `blood`.
- Machine played six 20-battle roads, normal: 4 won, one to eight pairs of comrades each. Suite passed, letters 77 pages without a fault, a battle left and resumed in a phone-size browser.
- Rules rewritten as picture cards (`game/rulebook.gd`), 22 short pages instead of six full ones; labels on the road's side sheet are pictures now. Letters: 99 pages, no fault. Not deployed.

### Isengard scouts, berserker and demolition runner

Built on 640e48e8 including comrades. New ten-pose drawings and portraits for uruk_scout, uruk_scout_archer, uruk_berserker2 and uruk_sapper. See last-band/art/reference/STYLE.md for the anchors and the Sprite Forge planning reference. The GW shop returned HTTP 403 from this environment, so the local MESBG tokens and the approved Dáin sheet were the visual references. No external generator package was installed.

Checked 510 profiles and 5,100 Web poses, indexed colours, gallery, charge, facing, campaigns, 30 impact trials, and the four recorded duels (193 frames including the bow release and counter). After integrating 640e48e8 ran check-fellows, check-motion, check-letters, Web export and mobile Chromium on the four game and roster links and the duel viewer. The headless test processes report resource warnings on exit. The browser test had no console or request failures.

Publish only warband/ on main including the four updated clips. Keep the bundled field/versions.json in sync with the streamed textures using pack-field.cjs and check-art.cjs. Check the Pages deployment for the main SHA.

Released source 296984cd (including comrades) as main 896bbb8a. GitHub Pages deployment 8924169175 succeeded. All 19 remote file hashes match the tested release. The public roster URL returned 403 from this cloud environment, so no live CDN readback. No publication pending. For the next art pass start from this branch and compare the two armoured Isengard ranged and polearm units with the scout group before selecting any more replacements.
- Rules as cards went out as main 3d7823f3, Pages succeeded.
- After that, not deployed: annals as picture cards, badges on the honours, years beside the goals of the story battles, a fire or a wake as fourth choice at a camp. Suite passed (33), letters 99 pages without a fault.
- Intent of the enemy: `battle.foresee`, `check-intent.gd`, see README "Intent". `decide()` was split (`single_out`, `at_hand`), its choices are the same. Suite 34 passed. Not deployed, together with 47a74a5a.

### Tempo, difficulty, doctrines, lessons, memories, turning (Claude)
- See README "Advance", "Doctrines", "Lessons", "Facing". New: `plays.gd`, `lessons.gd`, `memory.gd`, `check-march.gd`, `check-plays.gd`, `check-lessons.gd`.
- Measured: 29 turns of the player in a battle, 14 of them mere walking; the advance walks 14.7 fighters with 4.7 orders. Enemies walk a quarter faster.
- Difficulty, machine play of 20-battle roads: hard (host .95) won 3 of 10, despair (host .94, .06 less at the start, .12 more from stage 20, tier 2, lord +1) 1 of 10, median end 8 to 9.
- Walks: 0.26 flips each before, 0.08 now.
- Suite 37 passed, letters 103 pages, 6,000 random taps. Not deployed, with everything since main 3d7823f3.
### Hero recruitment heraldry
- Built from bd904d29, including 47a74a5a (camp, annals and honours) and enemy intent. Both the opening draft and the in-campaign market use the four combat tiers from Legion.tier. Hero profiles show the same crest and the maximum number of followers. Recruitment weights, prices, saves and rules are unchanged.
- check-recruitment, check-letters (148 screens, including all 293 hero labels), and check-intent passed. Inspected the four tiers, long names, mounts and profiles on the native renderer. Tested draft, profile, selection and reroll at 844x390 in Chromium using the exported pack. No browser errors. Native test processes still report resource warnings at exit.
- Released source 4d4a7d12 as main 07c5b80f on top of 3d7823f3. GitHub Pages deployment 8928380531 succeeded. Both remote file hashes matched the tested build. The cloud proxy returned 403 for the public URL. No pending publish. Continue from last-warband-sprites for future changes.

### Private online skirmish (Codex, Dec 29)
- Built from last-warband-sprites 5d529c4b. The title and ?online=1 lead to a private two-player room. See last-band/README.md for the 600-gold format, reconnects, trust model and tests. Uses the original room Worker without changing its schema or deployment. Campaign data stays separate.
- Godot 4.6.2 passed check-versus (12 games, 783 attacks), check-online (two clients with the host on Evil, reconnect both), check-suspend (7 saves) and check-letters (152 pages). The native engine still reports resource warnings on exit. Chromium 844x390 touch with two separate contexts passed room creation, joining, faction filters, recommendations, movement, defense, melee, surrender and identical snapshots with no script errors. Both network tests used the actual lwb-worker source over loopback with SQLite in place of D1. The cloud proxy blocked the public Worker.
- Next publish only warband/index.html and index.pck from the tested export on top of 7371e493 (the concurrent release of 5d529c4b), verify Pages and document the deployment.
- Published d96dd89f as main 675af89a. Both remote file hashes matched the two-client build. Pages Actions run 52516262371 build and deploy jobs succeeded, site size check succeeded and github-pages deployment 8930041984 returned success. The older /pages/builds/latest endpoint still showed an error with duration 0. The Worker source matches main. Its historical October auto-deploy step was skipped, so actual public room availability still needs a live two-device check outside this proxy. Next check room creation and joining against the public API, then resume development on last-warband-sprites.

### Online room options, equipment and auto (Codex, Dec 29)
- Based on cf6b2c52. The host sets 200–2,000 gold per player, default 600. Unified cards group heroes by unique ID. One item per fighter uses original lore prices and Company bonuses. Warband-1 rooms keep their old rules. Auto sends normal validated orders only for the local side. The three Fell Beast sheets now draw at 1.68 in the duel with a glide frame and extra room in the opening formation.
- Godot 4.6.2 check-versus passed 12 simulations, 4 auto battles and budget and gear checks. Two native clients in check-online passed side reversal, reconnect, forms, gear and auto on/off. Native exit resource warnings persist. Inspected lobby, cards, shop, spawn and guard in rendered frames. Two Chromium touch contexts at 844x390 used the exported web build with the repository Worker running locally against SQLite. Both received 700 gold and armor, shared movement, melee, auto orders and surrender through revision 10 without browser errors. The public Worker was not tested here.
- Next deploy just warband/index.html and index.pck over 675af89a and check the deployment and hashes.
- Released 97e460c8 as main c2755b5e. Both hashes matched. Pages deployment 8930600810 and Actions runs 52520631277 and 52520628900 succeeded. check-letters passed 152 pages and check-suspend passed 7 saved battles. No pending publish. Next check new-room budget and gear on separate physical devices when public Worker access is available.

### Online speed, impact and HUD (Codex, Dec 29)
- From last-warband-sprites b664377c. The ×1 button beside auto cycles room pace through 2× and 3×. Commands and settings remain separate from turn revisions. Replaying up to five preceding snapshots covers short polling gaps. Reconnecting skips old animation. The original Worker is unchanged.
- Online movement follows the actual hex path. Contact triggers the campaign strike art, shot, wound bars, audio, recoil and delayed fall. The HUD shows team totals and the acting fighter with equipment, wounds and fate. Auto is still per player.
- Godot 4.6.2 check-online passed shared pace both ways, reconnect, move plus attack in one packet, HP timing, auto and surrender. check-versus passed 12 games and 768 attacks plus equipment and four full auto battles. A separate headless probe exercised 510 movement and melee profiles and 59 ranged profiles. check-letters passed 152 pages, check-impact passed 30 falls, check-sounds passed 45 streams and 36 combat takes, and check-suspend passed 7 saves. Native test exit resource warnings persist.
- Inspected rendered impact, counter and ranged guard. Two Chromium touch contexts at 844×390, using the web export with the repository Worker on local SQLite, completed shared speed changes, moves, guard, melee, both autos and guest resignation through revision 11 with no browser errors. No public Worker traffic in these tests.
- Next publish only the tested warband/index.html and index.pck over main c2755b5e and verify their hashes and Pages result.
- Released a0a2324d as main 74cb3494. Both file hashes matched. GitHub Pages deployment 8931177379 and Actions 52525263922 and 52525261247 succeeded. The cloud proxy denied the public Pages GET (403). No pending publish. Next verify both players changing speed over the public Worker on physical devices when accessible.

### Editable AI practice and skirmish forecasts (Codex, Dec 29)
- Continuing last-warband-sprites e021c3b1. Open 온라인 대전 or ?online=1. AI 연습전 runs both sides locally without a room, uses the selected side and budget, lets the player edit either roster and shop, and supports rematches or returning to both drafts. Reconnecting to an online room and campaign saves stay separate.
- Preview a destination to see the route, ghost and legal targets. Both modes support second tap or confirm/cancel. The attack preview shows the probability of each side losing at least 1 HP. It shares attack inputs with resolution and calculates opposed highest dice, guard, Fate, equipment, charge and shooting without rolling. Auto uses those odds to select targets.
- Godot 4.6.2 parse checks and startup passed. check-practice exercised 38 drafts, a 10,000-roll comparison against a mounted attack, two full AI matches, rematch, surrender and re-editing. check-versus passed 12 matches with 850 attacks plus four auto battles, check-online passed two loopback clients and reconnect and check-letters passed 152 screens. Native test shutdown still reports resource warnings.
- Inspected the rendered drafts, preview and result. Two 844×390 Chromium touch contexts against local SQLite running the repository Worker passed solo draft and AI control without room requests, then two-player join, shopping, shared speed, preview/confirm, cancel and retarget, guard, auto and resignation through revision 11. No browser errors. Live Worker not exercised.
- Next publish only tested warband/index.html and index.pck over 74cb3494, compare both hashes and verify Pages status.
- Released 7678ed63 as main 5fe28ec5. Both remote file hashes matched. Pages deployment 8937525903 and Actions 52575343296 and 52575346404 succeeded. Direct GET of the public game through the cloud proxy returned 403. No pending publish. Next check the public URL on real mobile hardware and confirm a remote match when access permits.

### Skirmish terrain, powers and battle report (Codex, Dec 29)
- Based on last-warband-sprites 5dec8ceb. In the Godot online/AI lobby choose one of three terrain presets with the arrows below the portraits. Warband-3 settings and authoritative snapshots carry the map. Warband-1/2 rooms retain the previous open field without powers or the new results panel. No Worker changes. See last-band/README.md for usage and scope.
- New matches use the existing campaign terrain art and line-of-sight code, 217 named deeds for 291 profiles and a common deed for two other heroes, plus one spell per eligible caster. These are 25 skirmish effects adapted for alternating turns. Each slot can be spent once. Auto evaluates powers, cover, line of sight and detours. Team reports, unit scores and spent slots come from the same snapshot as the board.
- Godot 4.6.2 check-field passed all 293 hero and 60 caster entries, three connected maps, reciprocal sight lines, terrain/flight, guards, status expiry and six full matches with per-action totals, 18 spells and 78 damaging counters. check-online passed both clients using powers and resuming on the selected map. check-versus passed 12 matches with 760 attacks plus the auto and item checks. check-practice passed 38 drafts, forecasts and two auto games. check-letters passed 152 screens, check-sounds 45 streams and 36 takes, check-suspend seven saves. Existing native exit resource warnings persist. Rendered native checks included the map layouts, targeting, impacts and the result screen.
- Verified the exported client in Chromium at 844×390 with touch. An offline practice match and two web clients against the local Worker harness passed arena selection, 3× speed, movement, hero and caster actions, auto, surrender, synchronized scores and switching between board and report. No browser errors reported. No production rooms created.
- Next publish only the verified warband/index.html and index.pck over 5fe28ec5, compare hashes and verify Pages status.
- Released 56870574 as main ccb1f2ca. Both remote file hashes matched. Pages deployment 8943548279 and Actions 52624115778 and 52624113640 succeeded. Direct GET of the public game through the cloud proxy returned 403. No pending publish. Next check on physical devices and a remote Worker match when available.

### Shapes of the ground (Claude, Dec 30)
- River, rift, pass, crown, town, marsh for expedition battles, see README "Shapes of the ground". New: `water.py`, `stream_*.png`, `bridge.png`, `check-plans.gd`. Kept battles store plan, river, spans, stuff; older ones still load. Skirmish and online maps untouched.
- Machine play, 16 battles each: open 14 won, river 12, rift 12, pass 14, crown 14, town 15, marsh 14; rivers take 6.6 rounds instead of 5.0.
- Suite passed except check-online, which needs a local lwb-worker and was not run. Not deployed.

### Campaign acts and complete spellbooks in skirmishes (Codex, Dec 29)
- Source based on last-warband-sprites 968d793d, public main ccb1f2ca. Start a new warband-4 room or AI practice battle. Older rooms resume with their original rules, including the fixed one-use choices only in warband-3. Both players need the current client for warband-4. No Worker, roster, campaign save or artwork changes.
- versus_campaign.gd projects each room into the existing Valor, Magic, Profile and Arts modules. Skills follow the main act filters, costs, limits and action sequences. Spells use the complete roster-specific book, casting and resistance rolls, Will, AP, movement, fires, area and status effects. The HUD shows recipients, casting odds and 1–4 Will dice. One act and one cast are possible in an activation. Follow-up shots, marks, sourced bonuses, counters and cumulative uses survive the host snapshot. Turn order, equipment, guard and basic attacks retain skirmish rules. The shared Valor filter recognizes prone and uses unspent activations for ready in versus.
- Godot 4.6.2 import, parse and boot completed. check-field compared 510 roster entries, exercised all 293 hero profiles with controlled activation conditions, checked 217 named acts plus the campaign fallback and all 207 caster/spell pairs (60 casters, 17 spells). Checked successful outcomes for each spell, invalid requests, marks over JSON, three shots, group effects, expiry, six matches with per-action stats and the previous room rules. check-online used Legolas and the Witch-king with one die for Sap Will, then reconnected both clients against the local Worker. check-practice, check-versus, check-letters (152 screens) and check-orders also passed. Existing native shutdown RID/ObjectDB resource warnings persist.
- Integrated the expedition terrain changes in 78286694 before release. Pushed and verified source 84f41270. After integration, import, boot, parse, check-plans (shapes, battles, water), check-suspend (7 saves), check-field and both clients of check-online passed. The final export was tested at 844×390 in Chromium on a virtual display. Offline practice, two touch clients using a local Worker, 700 gold, both clients at ×3, Théoden's group effect on the eligible mounted ally, the Witch-king selecting Sap Will as the fifth spell with one die, auto, surrender and result/board switching passed. No production rooms created. Main 0be0017e contains only the verified warband/index.html and index.pck. Both remote blob hashes matched.
- Pages deployment 8944294911 and Actions 52630204978 and 52630200656 succeeded for 0be0017e. Direct GET through the cloud proxy returned 403, including the retry. Nothing pending for release. Next verify a public two-device match on a network that can reach GitHub Pages.

### Devices of the ground (Claude, Dec 30)
- Bridge ropes, rockfall, cracked wall, hill banner and marsh lights for the six shapes, used once by whoever stops there, enemies included. See README "Devices of the ground". New: `engines.gd`, `engines.py`, `check-engines.gd`; `sites.png` now has 13 columns. The label of a chosen site sits in the lower left corner instead of over the field.
- Machine play, 16 battles each: open 15 won, river 14, rift 14, pass 14, crown 14, town 15, marsh 14.
- Suite passed except check-online, which needs a local lwb-worker and was not run. 2000 random taps with seeds 131 and 132 without script errors. In Chromium at 915x412 a trial build opening on a river: the rope was used by touch and the enemy on the bridge fell. Not tried on a real phone.
- Not deployed. The shapes themselves went public with 0be0017e.

### Places along the road (Claude, Dec 30)
- Camp, trader, events, spoils, perks and route choice have painted pixel landscapes with the fielded band in them instead of a dark ground. See README "Places along the road". New: `vistas.gd`, `vistas.py`, `game/vistas/*.png` (250 KB together), `check-vistas.gd`. Event choices are now three rows on a scroll at the left.
- Suite passed except check-online (needs a local lwb-worker, not run). Random taps with seeds 141 and 142 clean. In Chromium at 915x412 a trial build opening at an event: choice, outcome, departure and map worked. Not tried on a real phone.
- Not deployed; waits together with the devices of the ground.

### Battlefield scenery (Codex, Dec 29)
- Based on last-warband-sprites d4a86dd3 including the five terrain devices. [Fixed-camera comparison](scenery-comparison.webp) shows the same seeded Godot renders before (left) and after (right), for the forest road, river and fortified city. The reference on the left includes the previously unpublished devices.
- Rebuild from the six transparent sheets in last-band/art/scenery with `node last-band/pack-scenery.cjs`. The web build checks decoded pixels against the source. Keep those sheets and this comparison off main. The terrain renderer uses the same logical indices, saves and line-of-sight rules across both modes. Alternate silhouettes and shadows are deterministic. The ground renderer matches neighbours across each wet edge including rows above the board. Bridge silhouettes distinguish timber, frost and rifts.
- Godot 4.6.2 imported, parsed the touched scripts and booted. Rendered all three duel maps with cover, all six campaign terrain shapes and three forts with intact and breached defences. Checked forest overlap, silhouettes, edges of the river, crossing controls, fire and units standing on ramparts. Existing RID and ObjectDB messages on native test shutdown also appeared on the unchanged baseline.
- check-plans, check-engines, check-siege, check-practice and check-field passed. Includes a bridge collapsing, strongholds, 38 practice drafts, 6 full duel simulations, 293 hero profiles and 207 casts. The last realm-only texture replacement was checked separately at game resolution. The first Web pack was 19,985,064 bytes before integrating the new road views.
- Both clients in the first 844×390 Chromium touch run reached revision 15 using a local Worker and isolated SQLite. Checked practice, equipment, terrain, both players changing speed, movement, act, spell, auto and final score with no client errors.
- Integrated ff5ee96c (Places along the road) before final export. check-vistas covered 88 stops and ten locations, check-lords covered terrain effects and 33 attacks, and check-suspend resumed seven stored battles. Verified all source atlas pixels with pack-scenery.cjs --check and exported a 20,254,868 byte pack.
- Next verify the integrated Web pack with two local clients, publish only warband/index.html and warband/index.pck over 0be0017e and compare both remote hashes and the Pages result.
- Released 54326783 on main c23f7c68. The integrated 844×390 two-client test also passed with the other team moving first, 3× speed, both powers, auto, final stats and identical revision 15 on both clients. The public main commit contained exactly the two verified files. Pages deployment 8945028901 and Actions 52636449828 and 52636447317 all succeeded. The source comparison file hash matches GitHub.
- Public GET through this cloud environment returned HTTP 403 even on retry. No public room was used. No deployment is pending. The remaining external check is a live phone session on the published URL, especially the forest and river at landscape zoom.

### Might is now 권능 (Claude, Dec 30)
- The user chose 권능 for Might instead of 위력, everywhere in the game; 의지 and 운명 stay. Only the relic 위력의 반지 keeps its name. Please use 권능 in new text.
- The campfire and hall torches of `vistas.gd` had lost their flames when tiles.png was repacked (row 2 became row 1; public in c23f7c68). They now take the last row of the sheet, and check-vistas looks for flames there.
- Suite passed except check-online (not run). Released as main 707d22c5, Pages succeeded.

### Act openings, endings and the battle log (Claude, Dec 30)
- Each act opens on a painted land with the band walking in and its lord first as a shadow; victory and defeat have their own pictures; the battle log is cards with faces. See README "Opening of an act".
- Suite passed except check-online (needs a local lwb-worker, not run); random taps 151 and 152 clean; in Chromium at 915x412 a new expedition went title, draft, camp, opening, map, and the opening did not come back. Not tried on a real phone. Released as main d78ac75a, Pages succeeded.

### Speed on slow phones (Claude, Dec 31)
- Layers are painted only as often as they need, target choice of the machine is worked out once per tile (922 choices compared with the old code: all the same), camp answers are kept between touches. See README "Pace of painting".
- Chromium with the processor slowed four times and a quarter resolution (no GPU here), before and after, frames per second: camp 16 to 35, waiting for the player in battle 22 to 35, automatic battle 26 to 29. Not measured on a real phone.
- All checks passed except check-online (needs a local lwb-worker, not run); random taps 161 and 162 clean. Released as main 266ddb7d, Pages succeeded.

### Combat quality pass 1 (Dec 31)

- From d1649062 on last-warband-sprites. Keep the low-end redraw schedule, invalidate it when preparing a new army. Expedition, practice and versus share the 24 tuned melee beats, 40–80 ms impact holds, health segments and 17 spell accents. Versus uses height-aware hit points and mass-dependent recoil. Added the audio mix, flash switch, optional automatic deployment for ordinary encounters, live boss response counts, and expedition reference cleanup.
- Visual screening used review-roster.gd with the live pose renderer. Generated 85 pages, 510 fighters × 10 poses. Inspected idle, preparation, contact and follow-through thumbnails for every row. For the 24 listed in FIRST also checked walk, guard, reaction, special and fall. These are static checks of the existing drawings. Full moving review of all 510 in both modes and any new sprite painting are still outstanding. Do not publish the review pages. Keep the existing review-field.gd script for formation and motion comparisons.
- Paired fixtures in docs/review/normal-{before,after}.tsv use three seeded parties × 70 stages. No stalls. Regular encounters 90/121 → 98/121, stages 51–70 19/38 → 24/38, elite 36/47 → 37/47, bosses 16/42 both times. The ordinary road tapers the enemy budget and field count late on normal. The escort AI keeps a guard close and seeks clear tiles ahead. Escort wins stayed 6/11. Hold and survive each lost one win. These synthetic battles sample fresh parties, not player telemetry or a continuous economy. See last-band/README.md for reproduction.
- QA passed check-art, motion, rider shields (25 strips, 39 corrected poses), 30 rendered landing trials, pace, plans, host, aims, orders, lords, skills, sounds, polish, suspend, practice, field, and the two-client online test with a local worker. Chromium at 844×390 exercised practice, two players, equipment, speed, moves, spell, deed, automatic turns, resignation and statistics. The last game change after that browser match was cleanup on exiting the scene.
- Next check the escort, hold and survive fixtures over more seeds and replay the same team through purchases and upgrades. Review attacks and equipment in motion at actual device scales, especially ranged units in melee. Check mixes on phone speakers and verify Safari orientation and interruptions on hardware. Keep original artwork and music assets on the source branch.
- On the final export in Chromium, touched the audio, flash and automatic deployment settings, reloaded and visually confirmed they persisted at 844×390. The expedition measurement, sound, suspend, polish and landing tests exited cleanly after releasing the expedition references. The local native two-client test passed with five resources still in use on exit. No browser script errors in either run.
- Release verified on origin. Source a55a6cb1, main 51fc9ba9. Only warband/index.html and warband/index.pck changed and both remote blob IDs matched the tested export. Publish game site run 52929478771 and Pages run 52929477041 succeeded. GitHub Pages deployment 8980201949 reported success. The environment's HTTPS proxy rejected the direct public-site tunnel with HTTP 403, including a retried request.

### Warband second pass — objectives, motion and resume (Dec 31)
- Started from last-warband-sprites 24ca69d6 and main 51fc9ba9. Campaign control forecasts use the round-end rule with a hypothetical endpoint. Escort cart movement, occupied destinations, warning rings, weather clearance, capture labels and progress sounds were reviewed with rendered escort, hold, rescue and survival fixtures. See docs/review/warband-escort.png for the escort panel.
- On 217 paired Normal encounters across 12 seeds per stage, automated wins went from 162 to 178. Hold went from 56/78 to 64/78, survive from 62/69 to 67/69, escort from 44/70 to 47/70. No stalls. The rerun after factoring out the control rule matched every row. See docs/review/objectives-{before,after}.tsv and last-band/README.md. Regular stages 21–30 in this subset slipped from 20/22 to 17/22. These are independent fixtures, not a live campaign with purchases.
- Reused the painted carries for 52 archers, crossbows and blowpipes at close contact, with separate trails and foley. Campaign and duel motion now register complete strides, airborne clearance in duels and path-based facing. Checked the pose sets, whole strides over four path lengths across 510 units, 14 flyers, timing, sounds, impact, charge, limbs, facing, 25 shield strips, practice, field, auto aims, polish and pacing. This is not a manual replay of all 510 fighters.
- Found two restore defects during paired playback. Preparing the temporary fighter overwrote force sizes in non-expedition battles, and placement of future omens lost its independent dice state. Restored both. The save format remains compatible. check-suspend now requires matching end states in all nine saved fixtures, including escort, ambush, defense and a legacy fort save. All nine passed. Some older headless tests and the native two-client test report resource cleanup warnings after success.
- Native local two-client duel passed including reconnects. Scenery check passed and Godot 4.6.2 produced a 20,412,976-byte pack. Next verify both touch clients against the exported files, publish only warband/index.html and warband/index.pck, and verify remote blobs and Pages.
- Local Web export passed the 844×390 two-touch-client Chromium test with the local Worker and SQLite. Practice, form switching, purchases, shared speed, movements, a spell, an act, both autos, resignation and result statistics passed. Both peers reached revision 15 with no browser errors. No public rooms were created.
- Released source 6c85f029 as main 667c3003. GitHub confirmed both remote heads and the two tested blob IDs. Publish game site 52932613561, Pages 52932611305 and deployment 8980640285 succeeded. The cloud HTTPS tunnel returned 403 on both public URL attempts. Next check the published build on iPhone hardware, including the audio balance, flight silhouettes, moving escort and the upper left panel. Investigate the 21–30 Normal subset with a continuing team and recorded purchases before tuning difficulty.

### Warband third pass — preparing and rebuilding a field force (Dec 31)
- Started from last-warband-sprites db9bc4a5 and main 667c3003. The council in camp and on the map reads the real enemy line, including any extra captain. It gives tactical advice and links to the profiles, infirmary, promotion, field selection and recruitment. Recruitment projects the field and reserve split in purchase order. The three reversible formations are for non-siege campaign deployment only.
- On Easy and Normal the Black Gate opens with three commanders. Two more arrive one per round if entrances are available. All five are required. Regular support is reduced there. The Normal regular road budget now tapers through the middle. Wipes with at least four fallen regular party members can return wounded fighters once per stage and tour. A voluntary retreat is excluded. Dismount and relic saves remain separate. Reaching the start of a chapter with retries remaining can now restore a small line even after the last fighter fell.
- In the 21–30 slice of objectives-after.tsv vs objectives-21-30.tsv, 29 paired Normal battles over 12 seeds: regular 17/22 to 21/22, including escort 8/12 to 11/12 and hold 5/6 to 6/6. Elite 5/7 both times. The independent persistent road-{before,after}.tsv sample used the same six starting seeds with normal offers and no injected party or money. Highest cleared stages 8/14/14/24/19/30 to 24/16/19/27/19/30. With more opportunities to retry, attempts rose from 146 to 243 and defeats from 35 to 83. Only one of six cleared stage 30 in both runs. Do not extrapolate a player win rate or claim the attrition issue solved.
- Native QA passed for 27 layouts, undo, siege exclusion, rescues, chapter aid, all four difficulties, staged captains, draft and reserve preview, wounds, hosts, automatic objectives, tactics and 14 boss fights. Save and continue 10/10 to identical results including pending riders. After a long promotion label collided with the button, retested 154 screens with zero lettering faults. Several headless QA scripts report resources still allocated at exit. See docs/review/warband-council.png and warband-shieldwall.png for a staged 20th encounter.
- Godot 4.6.2 Web pack 20,428,272 bytes. Local Chromium at 844×390 passed touch navigation through recommended recruitment, camp, council, all three layouts, undo and battle start. Next verify the local two-client duel and release hashes. On device, check iPhone safe areas, resume and audio. Follow up with longer expedition samples that exercise player choices and gear buying, especially repeated defeats after a chapter reset.
- Local Web duel with two touch clients and a local Worker passed. Confirmed practice, mounted and foot selection, armour purchases, shared speed, movement, act, spell, defence, both autos, resignation and matching casualty statistics. No browser errors. Next publish the two tested files and verify the Pages deployment.
- Released source 46f52038 as main 8682d200. Publish game site 52935976216, Pages 52935974253 and deployment 8981042979 succeeded. The GitHub commit API matched the tested blobs 65256dbd (HTML) and 2127bcb1 (PCK). Cloud CONNECT to the public game URL was refused with 403, including after success. Next check /mesbg-assets/warband/?v=8682d200 on a real iPhone, then compare shopping strategies and chapter recovery in more persistent runs.

### Warband field audio revision (Dec 31)
- Started from source 0b17cfa2 and main 8682d200. Replaced 66 audio files. See last-band/AUDIO.md for the licensed source recordings, build inputs and unnormalized before and after clips. The looped rain uses 38 seconds of a stereo recording. Rain excludes the siege bed. Ordinary battles no longer trigger a crowd loop based on the number of fighters.
- Prioritized voice allocation protects impacts from footfalls. Primary contact uses shield, deflection, plate, unarmoured and projectile takes. Campaign and duel share landing and contact sounds. Music, horns, spell/skill levels, weather ducking and rapid movement layering have been adjusted. Existing music and ability clips remain. The settings audition uses the live mixer with no changes to combat state or rolls.
- Sound checks passed for rain isolation, priority exhaustion, mute, preview cancellation, calls, ranged and melee cues, 298 ability cues and the mix controls. All 30 rendered impact trials passed at 1/2/3× and 24/60 Hz. Checked 155 text pages with zero layout faults. Godot dummy mixer captures show mono rain RMS about -32.3 to -39.5 dBFS over 1.1 to 1.9 seconds. Review recordings use a scripted cue sequence with music off. Browser output was also measured directly in the exported game at 844×390. With music off the Web Audio output had audible-level signal for the demo, a measured peak of 0.334, then silence. Some native QA processes report retained resources during shutdown. No physical iPhone or listening panel.
- The web pack is 20,829,952 bytes. Verify the two-client duel and release hashes. Next compare settings and a rainy siege on phone speakers and headphones with music on, especially at 3×.
- Both touch clients completed a local Web match with the Worker. Practice, purchases, 3×, attacks, spells, abilities, automatic play, resignation and synchronized results passed without browser errors. Publish the tested pack and shell only.
- Source c23d55d2, main a7c4f0bc. GitHub confirmed shell 7e145532 and pack 103435dd matched the tested blobs. Publish game site 52943110803 and Pages 52943108687 succeeded, deployment 8981902521 reported success. Both MP3 comparison URLs returned HTTP 200 and byte-matched. Cloud proxy refused CONNECT to the public game URL with 403. Next verify settings and combat on an iPhone via /mesbg-assets/warband/?v=a7c4f0bc.

### Warband combat tempo and facing (Dec 31)
- Started from last-warband-sprites 8cd02c25 and main a7c4f0bc. At 3×, movement and contact take priority over overlapping tack, calls and extra impact layers. Keep release separate from projectile contact and a sweep on melee misses. Short real-time fades limit overlap. Menu demos and music do not inherit fast combat settings.
- Campaign and versus share planted stances and compressed turning. The duel remembers facing locally between events, including close contact after walking. No change to the wire format. Strides use the visible travel time at departure and drive steps and cues together. Removed the extra old silhouette on top of a strike. The existing painted frames remain in use.
- Passed check-tempo, check-limbs (1,400 poses), check-motion (510 profiles), check-facing (11,192 observations), check-suspend (10 resumed battles), check-pace, check-tactics, check-sounds, check-polish, 30 rendered falls at 1/2/3× and 24/60 Hz, and native two-client duel including reconnect. Some native QA runs still report resources retained at process exit.
- docs/review/warband-tempo-old3x.mp4, warband-tempo-3x.mp4 and warband-tempo-1x.mp4 are controlled 30 fps Godot movie captures with a held idle, initial turn, HUD hidden and music off. Reviewed four samples, not 510 recordings. Before and after at each speed the phase and both HP values matched frame by frame. At 3× the four trials produced 19 cues before and 10 after. Rider charge went from six to two. The encoded new 3× clip peaked at -9.4 dBFS. No physical handset check.
- Reproduce in last-band/game with Godot 4.6.2 and a working display. Use --tempo=1 for the normal pace.
```
godot --rendering-method gl_compatibility --write-movie /tmp/tempo.avi --fixed-fps 30 --resolution 448x288 -s ../review-duels.gd -- /tmp/tempo.trace --tempo=3 aragorn rohan_rider gondor_archer cave_troll
```
- Reran the new capture flags at 1× and 3× and byte-compared both traces with the recordings. The 20,834,032-byte web pack passed the two-client browser run at 844×390 with a local Worker, including practice, equipment, 3×, abilities, automatic play, resignation and final statistics. No browser errors. Next verify release blobs, Pages and clip URLs, then compare on iPhone speakers and headphones.
- Published source da752671 to main 8aaac674. The GitHub commit API returned the tested shell 8fca06ee and pack 15674b91. Publish game site 52946136030, Pages 52946134081 and deployment 8982270510 succeeded. All three MP4 URLs returned HTTP 200 and matched local bytes. This environment's proxy refused CONNECT to the public game with 403 on retry. Next check /mesbg-assets/warband/?v=8aaac674 on an iPhone, especially a turn into a cavalry charge and ranged contacts during 3× automatic play.

### Continuous web audio, awards and Rohan throwing spears (Dec 31)
- Started at last-warband-sprites a6bbbb3d and main 8aaac674. Web voices and ambient loops now use browser sample playback. Removed the accelerated-mode timed cutoffs while keeping the reduced cue count. Protect horns and end-of-battle signals from hit voice replacement. Sound preview now includes a horn. Native playback and the separate score path are unchanged.
- A Chromium audio-thread probe at 844×390 with music disabled found 2,023 ms of digital silence in a four-second preview under four deliberately induced 190 ms main-thread stalls on the previous export. First and final rebuilds measured zero silent blocks under the same load. The test stresses the cloud renderer and does not predict the silence duration on a handset.
- The campaign used the royal text helper for the heading and wax letter, but used the ordinary font for the grade bonus. Ringbearer now draws VICTORY / DEFEAT and separate RANK and grade letters, the seal and duel results. See docs/review/warband-victory.png from a staged reward screen.
- Add optional throwing spears for eomer, eomer_foot, rohan_royal_guard_mounted and rohan_royal_guard. The campaign member sheet and equipment shop offer a permanent per-member 20-gold unlock with free toggling. A hunting bow conflicts. Duel gear replaces the unavailable arrowhead option for those forms and uses normal refund rules. One S3 shot at range 2–4, 3+ for Éomer and 4+ for guards before modifiers, standard close attacks at range one. The options use the existing save and room data structures. Both duel clients should load the same release.
- Three new transparent atlases cover ready, wind-up, follow-through and both strides for each form. Based on the supplied rider and foot strips. Melee, reaction and down poses keep the original strips. The new rider poses use the default chestnut and black horse colours, not alternate mount coats. See docs/review/warband-javelin-kit.png and the four staged Godot duels in docs/review/warband-javelins.mp4. Reproduce from last-band/game with the previous review-duels command and replace the ID list with --javelins.
- Passed the four-form javelin test including insufficient funds, price, re-equipping, melee fallback, range, eligible gear, snapshot and online hit. Passed 155 layout pages, natural releases and priority, 298 skill cues, tactics, quartermaster, suspended games, versus simulations and a native two-client room. Some headless scripts still log retained resources on shutdown. Next verify the 23,123,880-byte export in two touch clients, check the release hashes and test on a physical iPhone.
- The exported game passed the 844×390 two-client Web run including 3× practice, kit, spells, deeds, auto, synchronized end stats and result lettering. The repeatable check-web-audio.cjs probe also passed on this export, measuring 4,003 ms, peak 0.332, zero silent blocks. Native charge and automatic objective checks passed. Publish the tested web shell and pack only.
- Released source 16112203 on main 7fbe74c3. GitHub verified the tested blobs a2ab964c (shell) and 84ea660c (pack). Publish game site 52950111169, Pages 52950109076 and deployment 8982798451 succeeded. All three review links returned 200 with identical bytes. The Cloud proxy denied CONNECT to the public game with 403 on both attempts. Next test /mesbg-assets/warband/?v=7fbe74c3 on iPhone with the horn preview and rapid charges, and review alternate horse coat continuity during a throw.

### Gear page, gear for Beorn the bear and Huan, letters of the grades (Claude, Dec 31)
- The user asked why Beorn could not carry anything: the bear counted as a monster and all gear was barred without a word. Heroes among beasts and monsters may now carry 장신구. The gear page was laid out anew and says why a piece cannot be carried and what it changes. See README "Fitting out".
- Hero ranks in the carved Hangul, at the user's wish; the RANK line of the results is the other worker's. The throwing spear button sits beside the shop tab.
- Suite passed except check-online (needs a local lwb-worker, not run); random taps 171 and 172 clean; gear page used by touch in Chromium at 915x412. Not tried on a real phone. Released as main e4ef2387, Pages succeeded.

### Softer horns, Dec 31

Started from 8b2d41e5 and main e4ef2387. Replaced six calls with single-breath sounds. Moved the horn out of eight skill clips, shared the repeat limit across calls (2.6 s or 4 s at high speed) and added an independent saved horn setting. See last-band/AUDIO.md for review samples. Godot 4.6.2 passed check-horns, skills, sounds, tempo, gear and letters. Local Chromium at 844×390 played one western horn per preview at soft and normal and zero with horns off. Web Audio stayed continuous across four induced stalls. Real phone listening remains open. Next inspect the mounted Witch-king in source and in battle before publishing.

### Armoured Fell Beast and rider, Dec 31

After horn source ef3fb794, replaced the eleven Witch-king cells in game/flight/witchking_fellbeast.png. That 1920×1080 indexed master is what ships in the pack. Preserve the 480×360 cell layout, 32-colour palette and internal glide. Colossus uses a cached nearest-mipmap texture only when reducing this mount. The cards and HUD now draw from the same sheet instead of the older field strip and head crop. Sword sparks follow the edge coordinates in colossus.gd. Updated check-motion reads the actual burning edge on each active pose. No balance or size changes.

Passed check-art, motion, gallery, field, lords, quartermaster, horns and the two-client online test. Reviewed a native member card, native battle, and the local exported gallery in 844×390 Chromium. docs/review/warband-witchking.mp4 is a silent 30 fps Godot combat capture from review-duels with a closer camera, isolated fighters and a 1× flight and strike. Next publish index.html and index.pck only and check both reviews and the Pages deployment.

Released 53683e5c (including ef3fb794) as main f5cca6e2. Verified remote HTML 030f289e and pack 142eb2e1 match the local Web export. Publish game site 52956758956, Pages 52956757585 and deployment 8983613526 succeeded. Both review files returned HTTP 200 with identical bytes. Cloud proxy denied CONNECT twice (403) for the public game. Next check /mesbg-assets/warband/?unit=witchking_fellbeast&v=f5cca6e2 on a physical phone, including the small-screen crown, and listen to the three horn levels over the phone speaker.

### Rohan spear continuity, Dec 31

Replaced the partial throw-only override with a 40-cell equipped atlas covering both Rohan fighters mounted and dismounted. Preserve the hand and grip coordinates and 184 px body reference in javelins.gd. While equipped, use a short thrust at distance one and throw at distances two through four. The release, flight and damage clocks are shared by campaign and online presentation. Avoid falling through to a sword during counters, defence, orders, hit reactions, collapse, move previews or squad/gear cards. Four native 30 fps reviews each showed eight projectile frames at normal speed and five at 3×. See docs/review/warband-javelins.mp4 for ranged and melee runs, and warband-javelin-poses.png for the seven actor states. Godot passed check-javelins including both directions and 1×/3× duel playback, check-gear, check-tempo, check-motion and two-client online play. Next revise mounted idle motion, then publish both batches together.
### Dice of every people, and dice that are seen (Claude, Dec 31)
- At the user's wish: a die for each people in duels, priority and over fighters' heads; Miruvor and the chances of events thrown large before the outcome is told. See README "Dice that are seen". Event chances were percentages and are now the nearest d6 (45% became 4+, 35% became 5+), so some moved by a few points.
- Rules throw the same dice in the same order as before, the online duel included. The online duel shows no thrown dice of its own yet.
- Suite passed except check-online (needs a local lwb-worker, not run); random taps 181 and 182 clean; the Miruvor scene watched and touched in Chromium at 915x412. Not tried on a real phone. Released as main fcb7f0c1, Pages succeeded.

### Witch-king of the Pelennor, and a fall from a bridge (Claude, Dec 31)
- The user found him far too weak. By measure he slew 3.0 men before his first mood, 1.4 after it and 0.3 at the end, because the fall from the fell beast took his strength from 6 to 4 at the first third. Now two more wounds, first mood in the saddle (attack +1, dread), last mood on foot (strength 7, attack +1, cleave).
- A man on a cut bridge raised a script error while he fell (engines.gd set `fell` without `slide.from`); public until this is released. Fixed, checked in check-engines.
- Suite passed except check-online (needs a local lwb-worker, not run); random taps 191 and 192 clean. Released as main fcb7f0c1, Pages succeeded.

### Resting cavalry, Dec 31

Merged the upstream dice and Pelennor changes through a82a4b5e. Solo, duel and automatic gallery playback use mounted_idle.gd for ready and guard. The rider and equipment follow the saddle, the mount nods at the withers, and the tail has a different cadence. Wall clock timing stays independent of combat speed. Cart and hare rigs are excluded. Static manual drawings remain still. No changes to combat timings or stats here. The two equipped spear riders still use their dedicated painted horse colours.

Passed check-mounted-idle in a 1280×720 graphical viewport (102 mounted rows plus 2 spear variants, 2 poses, 17 samples each), check-rider-shields (25 strips), tempo, javelins, motion, gallery, gear, field, dice, engines, lords and two-client online. Some headless runs reported resource cleanup warnings on exit. The 844×390 Chromium export opened the Éomer gallery without script or page errors. No physical iPhone test. docs/review/warband-cavalry-idle.mp4 shows six actual actor draws at 24 fps, switching 1× to 3× halfway. The next step is to publish the tested Web export over main fcb7f0c1 and verify the deployment.

Published 0c6c0409 including d0a4bba5 as main 382f6a4f. Verified the remote HTML cd76c219 and pack cdfb95c8 against the tested Web build. Publish game site 52960739520, Pages 52960736638 and deployment 8984091757 succeeded. Both movies and the pose PNG returned 200 and matched byte for byte. Two direct public game checks stopped at the environment proxy with CONNECT 403. Next check on hardware is an iPhone Safari battle with mixed riders and a ranged javelin at 3×.

### The iron crown on the armoured Fell Beast, Dec 31

Used the first flaming-sword reference. The compact side-on crown has four graduated rear points, a narrow black eye opening and a thin nose guard. Keep this silhouette through all 11 cells in last-band/game/flight/witchking_fellbeast.png, including glide. Adjusted the cowl, neck, upper wing joint, three airborne rider anchors, HUD crop and sword flames. Mount size and gameplay unchanged. roster.cjs now builds the ten gallery drawings from the flight sheet under riders/ so it cannot show the old moves/ strip. Updated this rider's duel recording and cue metadata. See docs/review/warband-iron-crown.png and docs/review/warband-witchking.mp4 for the comparison and a silent native battle.

Passed check-art, motion (new crest and flight checks), gallery, field, lords and the local two-client duel. Reran art and motion after the final pixel pass. Reviewed the updated rider, battlefield, flight poses and 844×390 Chromium Web gallery, roster and duel viewer. No browser errors. Some headless tests reported cleanup warnings on exit. No physical phone check. Next publish the tested six site files over main 382f6a4f, then check remote blobs and Pages.

Published aad477ad as main 5b2a0a4e. Verified six matching GitHub blobs, comparison and movie downloaded byte-for-byte. Publish game site 52963919164, Pages 52963917708 and deployment 8984486172 succeeded. The public game URL stopped at CONNECT 403 on both attempts from this environment. Next match the on-foot, mace and mounted designs to the same reference by request.

### Approved Witch-king helmet across all forms, Dec 31

The user circled the third drawing on the top row of the helmet sheet. This supersedes the side-view design in aad477ad. Preserve the exact flaming-sword cavalry master in game/details/witchking_mounted_sheet.png. Its centre blade meets the brow at (176,61) in pose 0. Keep the open black face between two long steel rails, paired short side spikes and compact central blade. See docs/review/warband-crowns.png. The other four forms now follow this design through the ten gallery poses and all eleven Fell Beast flight frames. Both art densities, portraits, web strips, five field pages and the four affected duel movies were refreshed. Clip URLs now include a per-movie version for refreshed clips. Mount size, stats and attack timing are unchanged.

Passed check-art with the visor checks, check-web-art (5100 cells), check-motion including all 11 flight heights and the three airborne brow positions, check-gallery, check-field, check-lords and check-online on two local clients. Captured native combat and the five forms together. Tested each form in the 844×390 touch-enabled Chromium export, including Godot gallery, roster and duel playback. No browser errors. Some headless checks reported resource warnings on exit. Physical iPhone untested. Next publish the 21 tested files over main 5b2a0a4e and verify GitHub Pages and the review links.

Published 6d163690 as main ac502202. Publish game site 52965756989 and Pages 52965755486 completed successfully, deployment 8984723533 success. Verified the remote hashes of all 21 files, including HTML 605ba322 and pack 554cb8fa. Both PNG comparisons and the native battle MP4 returned HTTP 200 and matched local files byte for byte. Public game checks stopped twice at this environment's proxy with CONNECT 403. Next hardware check is Safari on iPhone at /mesbg-assets/warband/?unit=witchking_fellbeast&v=ac502202 including the mounted and dismounted variants.
### Gear of renown with rules and arts of its own; fallen heroes stay fallen (Claude, Dec 31)
- The user wanted unique gear with character (sweeps and the like), true to MESBG and the books. 30-odd pieces reworked: Anduril (free heroic combat, wounds on 4+ at worst), Orcrist (1-3 wounds on orcs, orcs fear it), Guthwine (sixes strike again), Herugrim (wins ties), Aiglos (+1 to wound, mighty blow), Durin's axe, Sting, Glamdring, horn of Gondor, Phial, palantir and others. Nine new arts, icons in icons.py. Sounds of the new arts reuse existing ones (`arts.VOICE`).
- Dead heroes cannot be hired again in the same expedition, in any form. Raising them by relic or event still works.
- Suite passed except check-online (needs a local lwb-worker, not run). Balance of the reworked gear was not measured. Not deployed.

### Complete Witch-king drawings, grounded eagles and weapon sound, Dec 31

Integrated the incoming gear and recruitment changes at 31c7658d before the final Web export. The previous helmet patch is superseded. Keep the selected flaming-sword horse artwork as the reference. Each pose in the two foot sets and the ordinary mounted set is a new full drawing. The armoured mount and its rider were drawn together in eleven poses including the glide. Derive field sizes, portraits and previews from those drawings. Do not paste a helmet on the body. Check the portrait crops, moving saddle and actual burning edge after changes. See [five forms](review/warband-crowns.png), [previous and current](review/warband-iron-crown.png) and [native battle with audio](review/warband-witchking.mp4).

The five eagles and armoured mount plant their feet between flights in solo, online and gallery travel. Their flight registration applies only to wing beats. At rest, the five eagle actors all had zero offset from the shadow in the [rendered field check](review/warband-eagle-landing.png). Motion tests cover 101 positions for each bird, including high zoom.

Rebuilt 36 effect takes from the credited foley sources. Preserve weapon and surface layers together in fast combat. The same contact gate covers both. The mixer demonstration in review-contacts.gd uses an armoured target and six attacks at each speed. See last-band/AUDIO.md for render instructions and credits.

Passed check-art on 510 units, check-motion, check-limbs, check-gallery, check-field, check-lords, check-wares, check-gear, check-recruitment, check-skills, check-sounds, check-tempo, rendered check-impact at three speeds and two local clients in check-online. Some headless test processes reported resource cleanup warnings at exit. No physical phone was tested.

check-web-art matched 5,100 registered cells. The 844×390 Chromium test opened the five Godot gallery entries, corresponding roster previews and versioned duel clips without browser errors. The Web Audio check stalled rendering four times for 190 ms each and measured 0 ms of silence in 4,003 ms at peak 0.383. Next publish the 21 tested files over ac502202, then verify the remote file hashes, deployment status and review links.

Published main 90d4dc18. The tested export contains the 3ba1e4ef changes including the command heights saved separately in 06d768b6. Checked the shipped pack against signals.json, defeat.json, catalog.json and versions.json byte for byte. Publish game site 52970730442 and Pages 52970727706 both succeeded. Deployment 8985321755 succeeded. All 21 remote hashes matched, including HTML 44d5127b and PCK 484f2520. The three review images, combat video and six-weapon audio comparison from 3ba1e4ef returned HTTP 200 and matched local files. The local mixer verified the distinct playing stream for each of the six attacks at 1× and 3×. Direct access to the github.io URL was blocked by the environment proxy with CONNECT 403 on both attempts. Next check the live version on a phone speaker and watch the eagle approach at maximum zoom.

### Witch-king miniature silhouette across all five forms

This art direction supersedes the previous flaming-sword horse as the design reference. The user requested the MESBG sculpt. See the [foot model](https://raw.githubusercontent.com/avcordaro/mesbg-list-builder/main/public/assets/images/profiles/Barad-dur/pictures/Witch%20King.png) and [horse model](https://raw.githubusercontent.com/mhollink/mesbg-list-builder-v2024/main/static-resources/images/profiles/Mordor/pictures/The%20Witch-king%20of%20Angmar.png) in the community profile libraries. These are visual references only. The player's existing art and poses are the basis of the new full drawings. Preserve the narrow upright front spike, horizontal iron band with short upright points, paired cheek guards framing an open black void, fluted shoulder plates and folds of the black cowl. Draw the whole rider with the mount in each pose. Keep the neck, shoulders and face moving together.

Updated both foot sets, both horse sets and the armoured Fell Beast, including the extra glide frame. The 51 poses feed the normal and detailed game sprites, portraits, field pages and previews. Reframed the HUD crop and moved the embers to the new blade positions. The portrait checks cover the width and clearance of the spike. The motion tests cover the lit brow in all 11 flight poses, saddle stability and fire contact along each active blade.

- [Five forms rendered in Godot](review/warband-crowns.png)
- [Previous and replacement rider at equal scale](review/warband-iron-crown.png)
- [Recorded battle](review/warband-witchking.mp4)
- [All ten standard poses in each form](review/warband-king-poses.png)

The foot swordsman now leads with the sword in the contact frame. Its full figure was drawn specifically for the thrust. The extended burning edge has its own regression check. The flail variant still uses the free hand for the chain.

### Morgul Knight and Goblin King sprite transparency

Found grey matte within the rider's trailing cloak and pale pixels around the Goblin King's fingers, crown and cape. Removed edge-connected matte from the indexed art, retaining interior metal and skin highlights. Processed the unarmed rider strips in art/lances first so pack-lances.cjs can reproduce the lance and grip. Preserved the already clean Goblin King strike. Updated the normal and detail strips, command and defeat cells, head atlas, web art and recordings. The two detail strips now have zero exposed pixels of the identified matte colours. The previous strips had 4,208 and 1,838 respectively using four-neighbour alpha boundaries. The check in check-art.cjs evaluates each cell individually. See the [in-engine comparison](review/warband-edges.png).

Verified pack-lances --check, the art checks on all 510 units, the Godot motion, gallery, field, lord and two-client checks, and check-web-art on 5,100 cells. Checked that the exported pack contains the current faces, details, catalog, versions, defeat and signals JSON. Recorded all seven duels (308 frames total) and reviewed the seven gallery entries, their roster previews and cache-versioned clips in Chromium at 844×390 with touch. Next publish the verified HTML, PCK and updated web assets together, then confirm both workflows and the Pages deployment.

Published the artwork from 15c47137 on main 56bec2b1. Publish game site 52977089230 and Pages 52977087429 both succeeded. GitHub confirmed deployment 8986090232 at the exact release commit. All 33 remote blobs matched the verified files including HTML 81270137 and PCK a7f32c04. The four review PNGs and the combat video on the source branch returned HTTP 200 and matched local files. The cloud proxy denied both direct github.io requests with CONNECT 403. Next check the public gallery on a real phone at combat size, particularly the Morgul Knight's streaming cloak and the Goblin King's crown in motion. Use ?unit=morgul_knight&v=56bec2b1 and ?unit=goblin_king&v=56bec2b1 under /mesbg-assets/warband/.
### One people to a host, dark recruits, no cap of twelve, Smaug (Claude, Dec 31)
- The user: the Goblin King came without goblins; give every people its own way; with the One Ring the dark should be for hire; lift the cap of twelve; Smaug is too weak. See README, Hosts.
- Measured by machine play. Real expedition bands (7 saved, 3 seeds each), before and after: Goblin King 19/21 to 15/21, Smaug 1/21 to 6/21. A band with four pieces of renown and ten relics against Smaug: 20/20 to 13/20. Whole roads on normal, two bands: 67% before, 63% after.
- Suite passed except check-online (needs a local lwb-worker) and check-mounted-idle (needs a display); neither run. check-tales once counted a rescued man who had died; the check, not the game, was wrong. Not deployed.

### Full roster cutout audit

Started on d79b475c and fast-forwarded to f070eb0c for the hosts update before the final export. The character art was unchanged by the fast-forward. Build last-band on last-warband-sprites and publish only warband on main.

Inspected all 510 entries across ten standard poses on alternating dark and light backgrounds. Screened 10,508 texture cells at their native resolution, including 5,100 standard cells, 5,040 higher-density drawings, 270 horse coat cells, 33 flight cells, 25 bow variants and 40 javelin cells. The [per-frame audit](review/warband-cutouts.tsv) records decoded pixel differences, including unchanged cells. The sheet and zero-based frame together identify a cell. Bright rim counts are review signals including fire, metal and hair highlights. See [equal-scale details from Godot](review/warband-cutouts.png).

Corrected 2,190 cells across 193 roster entries. Kept the nearest interior ink for pale edges, repaired gaps in bowstrings, reins and tendrils, and removed isolated debris. Updated source lance plates before packing. Preserved intentional sparks, separate birds, ornaments and magic. Detached components occurred in 199 cells before and 15 afterwards. Updated 100 portrait crops and the five affected layered rider previews. Added versions for browser-only roster strips missing from the game's on-demand detail index.

Run node check-cutouts.cjs /tmp/cutouts.tsv from last-band after pack-field.cjs. The check inspects each packed cell, rejects partial alpha, clipped, blank or unexpectedly disconnected sprites and reports edge contrast for visual inspection. The published comparison adds the previous component sizes and three change counts to this output. Rerun pack-lances.cjs --check, check-art.cjs and check-web-art.cjs as usual. Regenerated 193 viewer clips from 8,915 Godot frames at 448 by 288 using the isolated project procedure in DUELS.md.

Passed the lance consistency check, 10,508 cutouts, 510 distinct characters, the 466 shared palettes, 5,100 Web cells, the six packed JSON manifests, motion, gallery, field, lords, horse strips, rider shields, mounted idle, javelin and two-client checks. On f070eb0c also passed hosts, council, oaths, tales, gallery, motion, field and online tests. The next step is to finish browser verification, publish warband only, then verify Pages against the exported files.

Published source 603876d7 on main fda8f09a. Publish game site 52982718323 and Pages 52982716410 passed. GitHub deployment 8986790836 succeeded for the exact main commit. All 429 changed blobs matched the tested export including HTML e1e9234a and PCK d2a4a536. Both review files returned HTTP 200 with matching bytes. Verified versions for all 510 browser strips, 11 rider previews and 193 replacement videos. The final build passed shield renders, 208 mounted ready and guard renders, ten Chromium gallery, roster and clip checks at 844 by 390 including Morgul Knight and Goblin King, and online play with two clients. The cloud proxy returned CONNECT 403 for the public Pages URL on both requests. Next check the deployed game on a physical phone at normal scale and high zoom, especially bowstrings and mounted silhouettes. No local publication work remains.

## Campaign bonds and boss arrivals

The camp's faction and bond tabs show 44 pairs including the original 22 and all faction thresholds. Deployment locks in 2/4/6. Living neighbours matter for formation and pair bonuses. The new bonuses apply to the campaign only. [Bond screen](review/warband-bonds.png)

All 14 major fights open with a skippable intro and two in-battle phase notices. Restored [the ring](review/warband-ring.png), [the Witch-king's flight](review/warband-wraith.png) and four cues from the original game. Smaug's entry is visual only. The countdown pauses simulation, respects speed and allows tap or keyboard skip.

Passed check-bonds, all 172 text layouts, recruitment, fellows, hosts, suspension, field, lords and two-client play. Rendered 5 intro times per encounter with the real scene, checked paused battle time, tap skip and both phase notices. Tested the exported Web build from draft through formation and combat via 844 by 390 Chromium touch. Next correct the stationary riding posture and include that change in the same warband deployment.

## Standing cavalry

The campaign and duel use a separate sustained guard for mounts whose blocking frame shows a gallop. Retain the painted crouch or set lance for grounded guards, and the moving block during impact. The idle upper body pivots around the saddle with the shield, lance or equipped javelin. Movement below the knees is independent of head and tail movement. This is a rendering change using the existing sprite sheets.

[Pose comparison](review/warband-riders.png) shows the original ready and block drawings followed by the updated ready and sustained guard from Godot. [Campaign field](review/warband-mounted.png) shows eight riders facing Sauron, including the guard with throwing spears. Use check-mounted-idle.gd with a graphics device to validate both directions at both speeds. Compare hoof contact in the same direction to avoid nearest-neighbour tie differences across mirrored triangles.

Passed 416 ready/guard render cases with 17 time samples each, 25 shield strips, 27 steed strips, 510 motion profiles, javelins, field, bonds and two-client tests. Godot still reports leaked resources at test shutdown. The rebuilt Web pack passed all six manifest checks and the 844 by 390 Chromium touch route from draft to combat. Next publish both batches together and verify Pages.

Pushed 61f8a6b3 to last-warband-sprites and published the export to main 880a8892. Both Git tree blobs match the verified export. Both cavalry and all three campaign review images returned HTTP 200 with identical bytes. Extended check-bonds to test all 44 combinations from the actual camp list at four hexes, three hexes and after a casualty. The test also verifies that action points do not repeat and courage returns to baseline. Passed on the published code. No further game files changed. Next confirm the Pages deployment for 880a8892.

Verified Publish game site 52986835519, Pages workflow 52986832837 and GitHub Pages deployment 8987302343 all succeeded for 880a8892. The deployed tree matches index.html 90172834 and index.pck 7948f3c2. Both checks of the public URL failed at the cloud proxy with CONNECT 403. The exported build ran locally in Chromium. Next check standing cavalry, the camp tabs and skippable boss intros on a physical phone when available.

## The Witch-king in the saddle

[Campaign and duel at two zooms](review/warband-fell-scale.png) and [landing](review/warband-wraith.png). The 11 existing drawings now bind the rider to the saddle at 58% of previous size on the field and 86% on the smaller duel beast. Body, crown and fire move together. Leave the original cinematic in the old game. This build uses the in-battle flight atlas through landing and a still frame for reduced motion. Regenerate the roster rider via render-riders.gd.

Passed the motion suite including 22 mesh areas, field, 510 gallery entries, 44 bonds, 14 lords, 172 layouts, two-client tests and five render times per intro. Next pack the cave troll and cavalry audio before publishing together.

## Moria and cavalry sound

[Ten new Cave Troll poses](review/warband-cave-troll.png) at field registration with a distinct roar and hammer lift, a 32-colour closeup, new face and updated board pages. The existing horse call used to require a successful mounted charge and was muted at triple speed. Use it on departure in the gallery, field and duel, with the same cooldown as contact. The call uses battle volume and stays at natural speed.

Passed check-art (5100 poses), check-cutouts (10518), the native sheet render, and check-sounds including non-horse mounts, cooldown and fast movement. Next inspect axe sockets and compare battle scale before export.

## Rider size and recruitment

Inspected the 28 mount and 63 hero transitions in five Godot contact sheets. Adjusted 38 mounted scales, including the [Swan Knight and Imrahil](review/warband-swans.png). Duels no longer apply a second reduction based on lance height and the gallery no longer drops a zoom step on a rider. On narrow cards, frame the rider and the head of the horse instead of shrinking everything to show the whole lance. [Recruitment test lineup](review/warband-knights.png) uses controlled offers to compare the two forms.

Passed check-motion, check-steeds, check-field, check-sounds, two-client duels and rendered the live hire menu. Next check axe fittings before final export.

## Axe silhouettes

[In-engine weapon poses](review/warband-axes.png). Refit heads on the existing handles for the 21 axe loadouts and eight more axe-bearing two-handed fighters. Six new head designs are registered on the field and detail strips. Dwalin and the Dunlending berserker have two hand positions. Wulf and Helm Hammerhand keep their sword and hammer. Rebuilt both riders with shields, the signal and fallen pages, and the browser strips. Passed 5100 distinct field cells, 467 shared palettes, 10518 cutouts, and pixel checks for 26 streamed pages. Next verify the new movement recordings, including the elk and the warg leader, and the final Web package before publication.

## Cavalry recordings and Web checks

Reset the cooldown between independent test encounters. Use the axe impact on the warg captain and exclude Thranduil's elk from horse calls. Export to the 448 × 288 replay viewport even on project-resolution movie recorders. Recorded 126 encounters including retakes for the elk and captain. All 87 horse cues matched their mounts. Checked the 126 changed MP4 versions and all other versioned replay entries in the 510-unit index. Legacy unversioned records were left alone.

Passed the 5100 Web registrations, gallery, sound, motion, steeds, field, bonds and two-client matches. Chromium at 844 × 390 passed in-game gallery, roster and video playback for the mounted Witch-king, Cave Troll, Gimli, mounted Imrahil and Swan Knight. The Godot movie runner still warns about a GL texture and 28 resources in use at exit. Next publish the Web pack and verified browser assets together and check the Pages workflow.

## Warband release db37af29

Published source 30e909fd656e46d5a303ed3b60d2fe472bc6fc1d to main db37af294cff9e5378006ec571d3dee4f269cd44 at `/warband/?v=db37af29`. Both remote heads matched. All 192 changed blobs matched the GitHub tree. The staged archive with Pages exclusions measured 922,849,280 bytes. Publish game site 52992623895 and pages build and deployment 52992621768 both passed, with deployment 8988038550 successful. The cloud proxy blocked CONNECT to github.io with 403 on both attempts, so direct public HTTP verification remains unavailable here. Next check the live URL on a physical iPhone, including narrow hire cards and mounted audio.

## All mounted rows on hire cards and in the field

[104 pair checks](review/mounts/README.md) cover the 102 rows selected by mounted(), including the riderless rabbit sled, extra comparisons for Azog and the Witch-king, and marked comparison infantry where no separate foot drawing exists. review-riders.gd runs both drawing functions at hire and common field scale. Fixed 25 field scales and portraits where standards or horizontal weapons displaced the rider or shrank a hero. Checked all nine plates twice. Passed motion, steeds, recruitment, gallery and field. The GPU-only mounted idle test passed 416 combinations under X11 after correcting the initial headless invocation. Next verify the updated 25 encounter recordings and campaign changes.

## Expedition signets and optional danger

[Godot reward, map and collection captures](review/signets/README.md) use controlled holdings. Twelve run-only signets in four families, each with a two-piece bonus, ten one-time drafts over a full expedition, one paid refresh when three alternatives exist, and a voluntary gold bargain with a visible one-battle enemy stat bonus. Persisted with campaign saves. A new run and a new tour reset them. An existing run can earn the next milestone. No changes to PvP rules.

Passed signet draft and migration tests, campaign routes, oaths, scars, 10 suspended battles, bonds, gear, hoard and two-client duels. The first-turn fixture now counts a consumed bond point after observing Aragorn open beside Legolas with 6 base + 2 scouting + 1 bond. No AP rule change. Re-recorded 25 cavalry clips (1087 frames) and verified all 25 file signatures against the 510-entry replay index. Next verify and publish the Web export with these replays.

## Warband release b638060d

Built 1ce26b68ee0e66d9ad6bed408aa9114eefca4fe8 on last-warband-sprites. Published main b638060db94014e3033fed23950bfc45d0a4c414 to /warband/?v=b638060d. Verified the 28 remote release blobs and 15 review files, and the 922,992,640 byte archive. GitHub Actions 52995417215 and 52995415105 succeeded along with deployment 8988391352. Local Chromium touch gallery, roster and playback passed four revised cavalry paths. Godot played two battles automatically, loading the save twice, changing the first draw, selecting the saddle and verifying the extra enemy Fight expired after the second victory. Native test shutdown still logs texture and resource warnings. CONNECT to github.io returned proxy 403 twice. Next verify the live site on a physical phone and playtest long-run balance.

### Passage / captain-led opening
- Opening rolls now include two affordable captains of different houses when possible and companions chosen for vows, allies and field roles. Select one captain, then 병사 추천 to fill around them. See [selection](review/passage/captain.png) and [recommendation](review/passage/company.png).
- Passed check-companions (480 selections, 132 heroes, six standards), recruitment, camera, standards and vows. Compared six auto roads, but measure-road previously skipped signets so these are not balance targets.
- Next update the persistent campaign driver for signet choices, test seeded runs and add a contested signal fire and regional help. Publish only verified warband output on main.
### Cries, soldiers who matter, picked hosts, roads of the heroes, a wider market (Claude, Jan 1)
- The user asked for more gimmicks and systems, for evolution true to the tales and for more heroes to have it, and said the early market always showed the same men. See README: Cries, Soldiers who matter, Roads of the heroes.
- Market measured over 40 runs of 8 battles: 36% of those shown had been shown before in the run, now none.
- Difficulty on normal, three saved bands: 58% before cries, notable soldiers and blights, 62% after (105 battles each).
- Suite passed except check-online and check-mounted-idle (not run here). check-front now allows for the bond's extra action point. Not deployed.

Integrated 43969f5b before publishing. Retained the eight-market history and broader distribution plus the new captain-specific advice. Recruitment, cries, destiny, companions, steeds, oaths and camera checks passed together. Updated measure-road to use the current army and family bonus for signet choices. Next record the integrated twenty-seed sample and wire signal fires.

### Passage / the beacons
- The second field of an act (outside siege) can carry a three-round race. Secure the teal sign, then win to call a pair from the local watch for one battle. [Race](review/passage/race.png) · [signal](review/passage/lit.png) · [response](review/passage/response.png).
- Passed check-beacons including 14 chapters, claim, deadline, defeat, enemy first, single choice, save conversion and guests leaving. Signets, ten resumptions matching the original outcomes, engines, front and council passed. Native render caught a missing width stamp; switched to width 3 and rendered again without script errors. Exit still reports unused resources. Regenerated letters.ttf.
- Before beacons, 18/20 automated Normal roads to 20 succeeded, 411 wins/463 fights, with 15 defeats at stage 15. Next re-measure with allies, and let players preview how a move answers a boss telegraph. No change to public main in this batch.

### Passage / answer the enemy
- Tap 대응 경로 in the [warning](review/passage/danger.png) for a [non-committing route](review/passage/shelter.png). Boss targeting follows the proposed formation, even when a leader moves and his protective radius changes. Charges, spells and attacks still require the player's own confirmation.
- check-ward compared 8,400 positions against actual changes over 17 attack types; native HUD press verified. check-lords passed all 33 moves and 14 fights ended. Dismissed stale voice while inspecting movement. Released the hosts, destiny, beacon and vista references on shutdown. Resource warnings absent in last native ward run.
- First 20 trials with beacons: 31 support choices; 15 runs reached 20. All five failures ended with a full wipe and under 120 gold. Comparison to earlier seeds can't isolate difficulty because choices change RNG. Next provide a clear choice to use an existing retry after a wipe, then test the road and all boss stages. Work branch only so far.

### Passage / raise the standard
- An insolvent wipe with retries left now lets the player spend one for a chapter retreat with relief troops or a funded fresh draft. Returning from the title keeps a saved re-draft. Existing solvent parties keep their old position. See [player guide and renders](review/passage/README.md).
- An enraged boss no longer cancels its own defence opening with its next telegraph. The value appears overhead and expires at the next round boundary. Checked a dismount and three consecutive gaps for drift.
- check-rally passed 32 recovery branches; check-ward passed the positioning and defence turn cases. Rechecked signets, recruitment, front, suspension, lords and camera. Added report-campaign.cjs for comparable fixture logs. Before gap fix 310/840 automatic boss fights were wins (fixed parties, no earned gains). Next repeat on identical seeds, then use persistent expeditions before adjusting balance.

### Passage / focus orders, stereo field cues and fixed-seed results
- Mark an enemy while automatic play is on, including via the turn order; choose or clear the mark from the dock. Free fighters prefer a legal attack against that target. Objective assignments, sealed bosses and other modes keep priority. [Guide](review/passage/README.md)
- Added original stereo canvas, fire and hall reflection effects with ambience volume and a high-speed cutoff. watch-sounds.cjs --check passed. Godot passed new sound, focus and beacon cases, tempo, horns, omens, sounds, 30 falls and the two-client local duel. Some shutdown resource warnings remain in the larger suites.
- [840 matching fixtures](review/passage/bosses.md) improved from 310 to 389 automatic wins, 0 stalls, after honouring the one-round opening. Next build, verify local touch/web audio, deploy the checked output, run 70-stage progression and wider QA.

### Passage / first release
Built ea2ec379 with Godot 4.6.2. Verified the [touch draft](review/passage/mobile-picks.png) and [resume](review/passage/mobile-resume.png) in the loopback web export at 844 × 390; Web Audio under stalls had 0 silent windows in 4003 ms. Pushed only warband/index.html and warband/index.pck to main 5cbd96be. Site archive estimate 926,453,760 bytes. Remote tree matched both blobs; actions 53002755376 and 53002753950, Pages deployment 8989288221 all successful. Public URL directly from this workspace twice gave an envoy 403, so actual CDN content not sampled. Next evaluate 30 normal roads and verify a voluntary way to retrieve a fallen companion in the field.

### Passage / field rescue and local guides
- [One rescue per open field and a guide column after chapter retreat](review/passage/README.md). Four historical pools, five paths and actual company choices. Map previews no longer reroll treasures every draw, and show the finale correctly. Kept existing bandage protection when deserting from a saved battle.
- Headless and rendered rescue and guides passed, including suspension and 20 deployments repeated after a JSON round trip. Fixed the native leaf drawing canvas and re-rendered without drawing errors. Scars now checks both the new last retry and the original final wipe. Front, beacons, suspend, rally, scars and objective AI passed. The 30-road baseline finished with 15/30 full clears in 2,147 battles. The report recognises a legal chapter rollback between the penniless wipe and the next row.
- Next finish the same 30 seeds on this candidate with rescue telemetry. Check breakthrough behaviour and run the wider suite before publishing the next export. Live remains 5cbd96be.

### Passage / a road through
- The east edge has eleven cells, but a company can start with forty fighters. Count those who reached it and remain alive, freeing the lane for the next wave. The HUD retains the tally, a chevron marks each runner and automatic outriders seek a clear lane. Check-crossing exercised 40, repeated visits, casualties, suspension, pathfinding and relief. Aims, focus and suspend passed. [Guide](review/passage/README.md)
- [Paired seed sets](review/passage/roads.md) with 30 full Normal expeditions each yielded 15/30 vs 19/30 clears after rescue and guides. 2,147 and 2,244 encounters, 1,018 field rescues. Automatic play only; these two samples precede the breakthrough change.
- Next regenerate the Korean typeface and finish the headless, rendered and four-difficulty tests. The public export still points at ea2ec379.

### Passage / bring one home and free the company
- [Recover a particular comrade](review/passage/homecoming.png) instead of always taking the suggested one. The roll number survives saving. Namesakes keep the right battle count and surviving partners stop grieving. Verified a full 24-name roll by tapping, saving, resuming and reclaiming once. Older unnumbered rewards retain the default.
- Six repeated native scene opens and frees exposed a retained expedition through the rulebook. The expedition, journey and rulebook stayed referenced in all six. After disconnecting the book all six released. No remaining texture warning on check-letters. Rerendered all 175 layout pages without faults. Rebuilt letters.ttf; same glyph data, discarded timestamp-only churn.
- Before this change the 37 headless and 32 rendered checks finished, including all 510 gallery entries (automated), 416 mounted ready/guard cases and 25 rider strips. Reran scars, tales, fellows, front, recruitment, suspend, lords, sagas, signets, beacons, rally and focus after changes. Some isolated scripts still issue resource warnings on quitting.
- Next run nine fixtures per stage per difficulty, long input tests, final web build, mobile reload/gallery/audio tests, two-client duel and ship to warband/ on main.

### Passage / second release
- Exported game source de39290b51ecf93304877dec12a018e13ee89c89 to [warband](https://leesh603.github.io/mesbg-assets/warband/?v=1b3020bc). Main 1b3020bc69425c750f8978d779982e2339be572f changed only index.html and index.pck in warband. Both match the remote tree. The site archive check returned 926,464,000 bytes. Actions 53021519851 and 53021517973 succeeded. GitHub Pages deployment 8991561408 succeeded. Direct HEAD from this environment received proxy 403 twice. Avoid exporting an older checkout over this version.
- [2,520 fixed encounters](review/passage/encounters.md) ran to completion. On the local copy of that export, Chromium 844×390 touched through drafting a captain, reloading, setting out, deploying, toggling 3× and automatic play, and marking a foe. Captures in the [guide](review/passage/README.md). Web Audio measured no silent gap in 4,003 ms under main-thread stalls. Roster, gallery and clips passed on four mounted units. Local Godot pair passed reconnect, shared speed, auto, equipment, spell, deed and resignation.
- The repeated-input test with seed 382 passed 4,800 iterations over 17 game states including battle, aftermath and rally. Replayed report-campaign.cjs on both 30-expedition logs, single and paired, to distinguish first arrivals from retries. The independent encounter summary still matches all 2,520 rows. Next confirm the deployed version on physical iOS Safari and replay comparable ongoing saves before tuning stage 40. Check the effect of injuries from stage 39 separately from commander difficulty.
- Second rendered deep input pass (seed 173) completed 4,800 iterations in 19 states including rewards, signets and campaign end. The two seeds together covered 9,600 loop iterations, including automatic steps. Final clean run of check-suspend restored ten battles to identical outcomes, followed by check-reunion, check-crossing and check-rescue under X11. Verified no game source differences from de39290b and both published file hashes. Next use physical iOS and check campaign carry-over before changing the 40th battle.

### Mordor guard and Refuge / web release candidate
- [Four new sets and in-game captures](review/mordor-guard/README.md). Updated orc_sword, orc_bow, orc_spearman and warg_rider in HD, field, signal, defeat, portraits and gallery. Warg rider still has the same support rule. Adjusted 16 travel offsets, two attack cues and 50 bow/crossbow origins on draw and release. Rerecorded 66 clips.
- User supplied Refuge at Helm's Deep. Retained decodable audio (239.69 s, 32 kHz stereo), adjusted level and faded edges. Browser shell waits for the incoming cue before fading the previous one. Title, settings, new expedition, helms_deep and hornburg play it. Existing mute and music volume settings apply.
- Godot 4.6.2 motion, tactics, polish, facing, impact, mounted idle, score, sounds and local paired duel checks passed. Art and cutouts passed, check-web-art matched 5,100 cells. redraw-ledger --verify still reports stale review hashes (177 baseline discrepancies with unchanged web sheets). Updated only four reviewed IDs. Do not silently reapprove other records. Local exported web build passed Chromium touch playback/settings/volume/restart with a single download, audio stall test and four gallery/clip checks.
- Next publish this verified export to main under warband/ only, check all changed blobs, Pages deployment and mobile playback.

### Mordor guard and Refuge / published
- Verified source 05ade4ccc298dc701fb0a4bb8a7bc951d2594c46 and [warband](https://leesh603.github.io/mesbg-assets/warband/?v=32d9ecb5) main 32d9ecb51409484fcecf890edd45b3350b42f778. All 84 changed blobs matched the remote tree. Archive 927,825,920 bytes. Actions 53047456596 and 53047454307 succeeded. GitHub Pages deployment 8994636934 succeeded. Direct public HEAD returned proxy 403 twice.
- With the local export, forcing a 503 on Refuge correctly played 01-embers. Delaying the next download 1.8 s kept Refuge playing until the swap. Next add the supplied Bag End track to the expedition, verify and ship, then check physical iOS Safari.

### Bag End / release candidate
- Added user-supplied Bag End (275.56 seconds of decoded stereo at 32 kHz, -19.3 LUFS, true peak -1.6 dBFS). Both uploads have a final packet warning in the originals. Web tracks pass strict decoding. Title, settings and Helm's Deep keep Refuge. New expedition, hire, camp, member and bonds use Bag End with the existing music volume control.
- Godot score routing and 510 gallery choices passed. Tested the release candidate in Chromium at 844×390 with real touch events. Each track fetched once. A single Bag End source kept playing through setup, picking a company, camp and bonds. Confirmed the bonds screenshot. Separate 4,003 ms audio stall test recorded no silence.
- Next publish only index.html, index.pck and score/09-bag-end.mp3, and verify remote files and Pages.

### Bag End / published
- Verified source 04d653cfe551dd9ba652f9226440977e355c1a28 and [latest warband](https://leesh603.github.io/mesbg-assets/warband/?v=76b4c690) main 76b4c6908730293fbdf8d5540a40eefd98f7ae9a. All three files matched the remote tree and both game score directories have identical Bag End bytes. Site archive 931,686,400 bytes. Workflows 53048040403 and 53048038946 and Pages deployment 8994713438 succeeded. Proxy rejected direct public HEAD twice with 403. Next check physical iOS Safari playback from title to new expedition to camp on this latest build.

### The Bridge of Khazad-dûm / release candidate
- Converted the supplied M4A to 357.47 s stereo at 32 kHz, 112 kbps. Strict decode passed. Integrated loudness is -19.2 LUFS with -4.7 dBTP and 17.1 LU range. Applied only gain and short endpoint fades.
- Explicit cues on the Bridge, Chamber of Mazarbul and Fire and Shadow keep the shared Erebor hall from changing unrelated music. Balrog-led expedition battles also use this cue. The results cue keeps priority.
- check-score passed for the configurable scenarios, four difficulties at stage 60, 510 gallery choices and existing routing. Local Chromium 844×390 touched through the Bridge and Fire and Shadow from title to deployment and combat. Both fetched the new song once and kept the same source running. Rechecked title, volume controls and Bag End with check-web-refuge.
- Next publish the three changed web files under warband/ and verify the remote tree and Pages deployment.

### The Bridge of Khazad-dûm / published
- Source 9e76cc0ca680a195ea53ae622f80c47799d32ee6, [warband](https://leesh603.github.io/mesbg-assets/warband/?v=bdfea39d) main bdfea39d040f5e1bf1e1d539bdc0a15f039626f9. Matched all three changed blobs against the remote tree. Site archive 936,693,760 bytes. Actions 53049567879 and 53049567030 and Pages deployment 8994884122 succeeded. Proxy returned 403 on both public HEAD checks. Next verify playback on physical iOS Safari via 역사 전투 → 크하잣둠의 다리.

### More frequent music / release candidate
- Reuse the three supplied recordings, no additional audio. Normal chapter sequence is Refuge, Bridge, regional, Refuge, Bridge with Helm's Deep and Balrog overrides. Bag End follows planning, stores, road and online drafting. Online fights use Refuge at the ruins and Bridge elsewhere. Some additional trials, forts and historical encounters use these recordings. The web player remembers three offsets per page while keeping only two decoded cues. Result music keeps priority.
- Verified all 280 difficulty/stage combinations in Godot 4.6.2 including pause, log, sheet, result and 510 gallery choices. Each 70-stage table has 31 Refuge cues and 27 Bridge cues (28 for despair, including Balrog at 68). In local Chromium 844×390 the same Bag End source continued through setup and map. Refuge resumed 4.38 s into the cue at deployment, continuing through the first round without a second fetch. Also passed Bridge combat and 4,003 ms Web Audio stall checks.
- Next publish only warband/index.html and warband/index.pck from this verified build to main and verify both hashes and Pages status.

### More frequent music / published
- Verified source 5cfc32341c9b3baf69fbbe7ebe868a7f7a873434, [warband](https://leesh603.github.io/mesbg-assets/warband/?v=801cce76) main 801cce766f9ce65542a4f48080f8e512ccbb8301. Both files matched the remote tree, site archive stayed at 936,693,760 bytes. Actions 53050629985 and 53050630005 plus Pages deployment 8995003591 succeeded. Public HEAD returned proxy 403 twice. Next verify on physical iOS Safari by returning to camp after the first battle and listening for Bag End to resume.

### 2027-01-01 — 희망과 그림자 (Claude)

- New expedition-long scale `last-band/game/shade.gd`, its page, badge on the map, rule cards, and `check-shade.gd`; described in `last-band/README.md`.
- The map's signet button moved left of the scheme panel, whose labels it covered.
- `auto_pick()` returns when the army is empty (errors seen in a simulated expedition).
- Six simulated expeditions on normal: 5 of 6 finished, before 5 of 6 (restarts used); too few to show a difference.
- Full suite passed; `check-lifetime` found that the new part kept the expedition in memory, fixed in `battle._exit_tree()`. `check-online` and `check-mounted-idle` not run here. Emulated browser only, no real phone.
- Not deployed; waits for the user's word.

### Soldier individuality / release candidate
- 186 ordinary troop and creature types get six stable cosmetic slots across both sides. Of these, 128 also have an alternate planted stance selected from their own existing poses. No player stat, combat roll or duel packet changed. Members keep the slot across saves. Enemy formations rotate the starting slot by chapter. Named heroes, special bosses and unique creatures keep their own art.
- Twelve new alternate rows in last-band/game/ranks, each with ten poses. Six allies (Minas Tirith sword and shield, High Elf spear, Rohan archer and rider, Swan Knight, goat rider) and six enemies (Gundabad orc and warg rider, Moria goblin, orc swordsman, Mirkwood spider, warg rider). Dynamic loading uses the existing strip cache. No extra field URLs. The ordinary Rohan horse coat allocation stays separate.
- Godot 4.6.2 check-ranks verified slots, replacement, legacy missing key, campaign and local-only duel identities, each pose's bounds and uniqueness within a row. Rendered 120 new poses in both directions on Mesa. Comparison captures in docs/review/ranks include a staged battle with HUD hidden and three copies per group at rest and attacking. Also passed motion (510), companions (480), hosts, recruitment, steeds, builds, suspend (10), versus (12 matches) and local two-client reconnect, orders, gear, 3x and auto.
- The touch browser session at 844 x 390 passed draft, company reload, deployment, speed and automatic combat. Fixed a false alarm on cold backgrounds by comparing active button warmth against the adjacent log control. Some headless draft runs reported one resource still in use on process exit after passing assertions.
- Next verify the full duplicate rank file on the most crowded cavalry formations, then publish only warband/index.html and warband/index.pck and check both blobs and Pages.
- Concurrent upstream 24a4aa4d includes Hope and Shadow, explicitly awaiting separate approval for publication. Keep both features together on the source branch. Publish the already verified soldier build from d853f911 (parent 8040cf09, based on the current music release) only. Do not include the pending chapter changes in that build.
- Combined source passed check-ranks in headless and rendered modes, check-shade, six rendered lifetime cycles and ten check-suspend continuations. The extra change to check-ranks confines the comparison panel to rendered runs. No changes to the already verified web archive. The 844 x 390 touch run covered a crowded column of mounted dead in addition to the staged 24-actor comparisons. The next step is publishing the verified soldier-only archive.

### Soldier individuality / published
- Verified [warband](https://leesh603.github.io/mesbg-assets/warband/?v=2735f87a) main 2735f87a7c73382133f3bfbf13e45ec3d3fc2c91, built from d853f911fb7591f99a2c3e087ac1c6196d780783, preserved in merge dcd1695b34aeb7b4283e521421fe62ef192d190d. Both deployed blobs matched. Site archive 937,687,040 bytes. Actions 53053990886 and 53053989568 and Pages deployment 8995392707 succeeded. Public HTTP checks were blocked by the environment proxy (403), including escalated retries.
- Next confirm mixed ranks on physical iOS Safari after reloading a company and opening an online match with duplicate troops. Source includes the unpublished Hope and Shadow work from 24a4aa4d. Keep that feature pending until approved.

### 2027-01-01 — 편성 정렬 (Claude)

- `last-band/game/lineup.gd`, button and panel in `camp.gd`, `check-lineup.gd`; view only, the army's own order is untouched. Returning from a member keeps the page of the list.
- Not deployed; waits for the user's word.

### 2027-01-01 — 렉, 비기, 낙마, 병사 5단계 (Claude)

- Lag: per-frame file lookups in `sheets.gd` removed, pixel cap / 120 Hz halving / scissor query in `shell.html`. Software browser at 915x412@3: gap between frames in automatic battle 251 ms -> 53 ms, script p95 28.6 -> 10.5 ms. Not measured on a phone.
- `feats.gd` (83 heroes), `mounts.gd` (unhorsing), two more soldier ranks. Dain is S5 with a two-handed hammer as his drawing shows; his name is 다인 everywhere.
- Win rate on normal with the deeds, before unhorsing and ranks: 64 % against 66 % before, within noise. Not measured again with the last two.
- Full suite passed but check-online and check-mounted-idle, which cannot run here. Not deployed; waits for the user's word.

### 2027-01-01 — 원작에 맞춘 비기, 영입 비중 (Claude)

- All 83 great deeds renamed and re-cast after events of the tales, each with its place (유래) on the profile; new ways `bridge` and `jail`.
- Hire weights by fame: main heroes about 63 % of hero offers, wizards other than Gandalf under 1 %.
- Not deployed; waits for the user's word.

### 2027-01-01 — 길 위의 습격, 아조그 크기 (Claude)

- `raids.gd` (10 battles, 5 mishaps) and four omens. Raids measured with saved bands: nine in ten won. Ordinary win rate on normal 69 %, as before. Four simulated expeditions: two finished.
- Azog and Bolg enlarged with `resize.py` (catalog.json and stature.cjs): Azog 1.34, on his warg 1.37, on foot 1.3, Bolg 1.14 / 1.24. Keep these when the strips are redrawn.
- Not deployed; waits for the user's word.

### 2027-01-01 — RANK 글꼴 (Claude)

- The rank of a battle has a tall row in the lettering of VICTORY, in every mode and for C too; the end of an expedition has a title in the cut letters and a rank of its own (`chronicle.rank`).
- User approved deployment of everything on the branch.

### 2027-01-01 — 에레보르의 재앙

- Trial 4 and the Smaug expedition boss now fight in a dedicated vault. Use ?raid=smaug from a clean title. A waiting save takes precedence. Twelve fighters can stand on the floor at a time. Reserves replace losses.
- First read the warning, then select allies and move out of red cells. Attacking exposed parts chips the body for 60 percent, interrupts on break and opens the heart for double damage on the next turn. The 14-round clock applies to both tactics. No check for auto in the damage or enemy rules.
- Godot 4.6.2 check-wyrm passed, including trial and expedition suspend, pause controls, deployment, undo and reaching stage 35. Exhausted all four opening orientations at speeds 1 and 3 with identical outcomes across speeds. The attack-first policy won one opening and the test driver using manual movement and breaks won four. Also passed 36 trials, lord checks and 10 suspend battles.
- Rebasing the export on the public cde31428 release preserved the concurrent updates. check-web-wyrm.cjs passed with no script or polygon errors on a loopback 844 × 390 Chromium touch viewport. [Head](review/wyrm/web-head.png), [movement](review/wyrm/web-move.png), [tail](review/wyrm/web-tail.png), [claws](review/wyrm/hit2.png), [result](review/wyrm/web-finish.png).
- Next verify the public warband files on top of 1f23dc49 and finish the unarmored troll art revisions.

### 2027-01-01 — 에레보르 공개 및 트롤 도트

- Smaug source 93e21748124170f2f1577e496b20d2f555c80d75 went live on main a7282b99fc184030b2af7c638d42245d5ab7ab05. Both published objects matched, Pages deployment 8997367849 and both workflows succeeded. Site archive 945244160 bytes.
- Replaced all ten poses of each unarmoured troll with a continuous hide across shoulders, arms and back. Kept each original indexed palette, individual weapons, body heights and registration. Rebuilt board, signal, defeat, details, versions, album and move strips. Removed a duplicate scale override in stature.cjs which would have undone Azog's published warg rider size on repack.
- 510 distinct silhouettes and 5100 unique board cells. check-art and check-web-art passed, including the 467 indexed strips. Eight changed field pages round-tripped losslessly. In Chromium, traversed all ten positions for each and opened the actual Godot comparison with Dáin for [동굴 트롤](review/ogres/cave-web.png), [산악 트롤](review/ogres/mountain-web.png), [돌 트롤](review/ogres/stone-web.png).
- Next publish only the 17 verified warband files from this export and check the remote tree and deployment.

### 2027-01-01 — 트롤 배포 확인

- Published 669c49be4303178f0d5ad153bfad5da6c05b793b to main a5d051044054b0dbb0ce4c94ec1f8b83cc8ec749 above the Smaug release. All 17 remote blobs matched the local build. The site archive measured 945192960 bytes. Pages deployment 8997450251 and both runs 53072385200 and 53072383337 succeeded.
- The public URL returned HTTP 403 from this environment. Chromium tested the loopback export. Next verify physical phone framing and audio at [Erebor](https://leesh603.github.io/mesbg-assets/warband/?raid=smaug&v=a5d05104) and compare the [cave troll](https://leesh603.github.io/mesbg-assets/warband/?unit=cave_troll&compare=dain&v=a5d05104) at device scale.

### 2027-01-01 — 배포 (Claude)

- main 1f23dc49 from cde31428; its Pages run was replaced within two minutes by a7282b99 and then a5d05104, both built from sources that contain cde31428. The live build therefore has all of it.

### 에레보르 사방 공격과 초토화 브레스

- Updated the existing trial and stage 35 raid. The first circuit is east, north, west, flight, south. Breaking a part inserts a heart turn without skipping a pattern. Reach, melee front, facing, attack cue, floor mask and camera follow the approach. The camera finishes moving before accepting a new command.
- Airborne attacks grant one extra movement step. Only archers and flyers can hit the airborne target. Keep fighters on teal shields to escape the single three-damage pulse. A completely evaded attack grants +1 per attacker on the next turn, +2 after the inferno. Adjusted boss HP and part toughness to account for changing fronts and time in the air. The same combat rules apply to auto.
- Godot 4.6.2 check-wyrm passed for all four starting lanes at 1× and 3×. The test driver issuing dodge-first touch commands won four of four trials. The automatic policy won none. Tested range, damage timing, flight save and restore, the south landing and campaign victory. check-trials, check-lords and check-suspend passed. Chromium 844 × 390 check-web-wyrm used the rendered shelter colour to move a fighter, then confirmed the south phase before enabling auto. No browser or script errors.
- Captures from the web export show [east](review/inferno/web-head.png), [north](review/inferno/web-north.png), [west](review/inferno/web-tail.png), [flight](review/inferno/web-sky.png) and [south](review/inferno/web-south.png). Godot desktop captures show [the inferno](review/inferno/inferno.png) and [claw attack](review/inferno/landing.png).
- Next publish only warband/index.html and warband/index.pck on top of a5d05104 and verify the objects and Pages status.

### 스마우그 공중전 배포 확인

- Source 3eea5f77a48945385cb822e5394b8d69ffbfde35. Published [Erebor](https://leesh603.github.io/mesbg-assets/warband/?raid=smaug&v=04ecc515) on main 04ecc51500e6b7769131efecc067343a483cfe69. Both remote blobs matched the tested export. The site archive measured 950056960 bytes. Pages deployment 8997798956 and workflow runs 53075443033 and 53075442163 succeeded.
- Direct access to the public HTML returned HTTP 403 from this environment. The touch checks used the loopback build. Next check framing on a physical phone and obtain playtest results on the four openings before retuning the challenge.

### 스마우그 레이드 원화와 3배속 연출

- Replaced all five raid pose sheets with a matched set of scarred oxblood scales, dark horns, bronze chest and torn wing membranes. A separate four-cel flame jet follows the mouth. Reduced the board shift, braced each direction against the edge and anchored flight at the snout. Checked the exposed heart and curled tail target positions at 16:9.
- The company still lands its first hit at 0.24 s on 3×. Integrating real time across cue boundaries gives about 1.30 s per ground action and 1.93 s for inferno, excluding orders. No change to 1× action lengths, damage, attack order, or shelter rules. Added wing, intake, fire and impact WAVs with natural tails from local effects and synthesized noise.
- Godot 4.6.2 passed check-wyrm (15/30/60/120 Hz, speed change, four manual wins and four automatic losses), check-trials (36), check-lords and check-suspend (10). Repeated check-wyrm after the final aiming adjustments. Captured [3× play](review/gravity/smaug-3x.mp4) at 24 fps in Godot, silent, and checked [fire](review/gravity/flank.jpg) and [flight](review/gravity/inferno.jpg).
- Exported Web touch test passed at 844×390 on Chromium, including troop selection, movement, 3×, all bearings, shelter detection and auto resolution. [Web entry](review/gravity/web-head.png). Next publish warband/index.html and warband/index.pck only, verify deployed objects and Pages status.

### 스마우그 3배속 배포 확인

- Source 96d4358d3d0ac826c0268973f29322ef187b251d published on main fafc01a4fb11667719370da7eaabc2c4905ca539. Both remote files matched the export. Archive 951521280 bytes. Pages deployment 8999369578 and workflows 53089494192 and 53089493097 succeeded.
- This environment returned HTTP 403 for the public URL. Browser gameplay was verified against the local export. Next check audio and safe framing on a physical phone at [Erebor](https://leesh603.github.io/mesbg-assets/warband/?raid=smaug&v=fafc01a4).

### 마술사왕 기본 용기

- 2aee7186 fixed a missing LORE_FIX2 courage override from the original game. Imported courage 8 for all five Witch-king forms only. Preserved the current campaign, progression and other unit stats. For old mid-turn saves, add the missing base difference once and keep active modifiers. Godot check-suspend and check-lords passed.
- Next adjust the trailing cloak in the eleven saddle poses, refresh the roster strip and replay, then publish the combined Web export over fafc01a4.

### 펠비스트 대기 자세

- The saddle mesh now tucks the trailing cloth behind the near wing for each of eleven poses, at both rider scales. Swapped the low ready stance and upright lift-off in camp and play. Flame anchors follow the actual pose. [Native render](review/mantle/poses.png).
- Refreshed the rider WebP and recorded the duel. Passed check-motion, check-gallery and check-field. Next combine the new intro campaign and music fixes with these four web assets, then verify in Chromium before publishing.

### 아몬 술에서 검은 문까지 · 새 원정

- Ring Road starts at Bree for new expeditions, including unstarted drafts with an empty party. Existing companies retain their saved chapter order and the 20/40/70 goals. The new goals are 40/60/90. The eight Ring acts use existing scenery with new introductions, leg text, encounter tables and boss moves. Amon Sûl requires the whole Nine on foot in groups of three. The eight lesser shadows have one wound in tour zero.
- The Web score loops the results cue, keeps the current track during slow downloads, retries failed decodes and wakes after page restoration. Chromium on loopback passed the title, volume, map, combat, loop, HTTP 503 retry and audio-context resume checks. No new music files.
- The hooded Nazgûl has a separate saddle boundary in all eleven poses. Field and duel rider factors are 0.65 and 0.76. Both ridden beasts use their low drawing at rest. The riderless beast retains its original animation. [Same scale](review/mantle/scale.png) · [Opening](review/mantle/nine.png).
- Godot 4.6.2 passed check-ring-road (360 stage generations, six fights and legacy path), check-hosts, check-lords, check-suspend and check-score. These are targeted checks, not a complete 90-fight device playthrough.
- Passed check-motion (both seat meshes and both rider scales), check-gallery and check-field. The Web export passed loopback checks for both rider gallery paths, pose strip hashes and recorded duel hashes. Verified the final opening composition in Godot after spacing the Nine. Next export the adjusted composition and publish only the eight warband files on Pages.

### Pages delivery · 41c366d2

- Source f6841142 on last-warband-sprites. Published main 41c366d2 from fafc01a4. The eight changed files under warband matched the remote Git tree. Archive 951,511,040 bytes. Publish game site 53106081415, Pages 53106080113 and deployment 9001211739 all reported success.
- Final loopback Chromium checked both unit routes, WebP versions and replay hashes. The cloud returned HTTP 403 for a direct Pages GET even after retry. Next live device check is a fresh expedition on iPhone, switching away from a late battle and resuming its music.
### 2027-01-01 — 사운드 보강 (Claude)

- User: the sound is dull. Measured: blows and drums sat below what a phone plays, and the field was silent between blows. `warsound.py` bakes `game/war_audio` (62 clips), see AUDIO.md. New cues for the 28 great deeds, raids, unhorsing, promotion, round start, killing blows, distant sounds, heartbeat; left/right by column; soft ceiling in shell.html.
- Web probe with a meter on each side: no silent block in 40 s, peak .83, 24 % of blocks off centre. Full suite 76 passed; check-online, check-mounted-idle not run. Nobody has listened on a phone.
- Ring Road fault found by check-host: battles 6 to 9 (Moria) had no enemy captain and half of the intended worth (109 of 202), because the halved growth stops at the cap on bodies. 자그두쉬 or 두르부르즈 now lead there (journey.raise).
- Published with the user's yes: source c34e0147, main e00fd653, deployment 9002179048 success. Only warband/index.html and index.pck changed; the exact published folder loaded in Chromium without errors.

### 아몬 술 · 두건 쓴 나즈굴

- Both the Ring Road hilltop and the standalone five-round defence now use nine anonymous foot Nazgûl. All three hooded drawings appear once per wave. The hero of the sixth act keeps the armoured mount. Existing suspended battles retain their saved participants. Updated the opening capture and the three counts on the map.
- Passed check-ring-road, check-sagas (24 runs), check-suspend (10) and a focused 10-run defence (7 wins). Next finish the mounted cloak and export this change alongside it. Hold the unrelated pending war_audio release from 8d9b8212 for separate approval.

### 펠비스트 마술사왕 · 망토 주름

- Replaced the angular cutouts with screen-independent seams in posed cell coordinates. Tuck the hem behind the wing, register the shoulder in each scale and move the loose edge on a 16-step loop using elapsed time. Rest, lift, wind-up and dive have separate contours. No change to the hooded rider, the crown, the weapon or the beast's size. [Field poses](review/mantle/poses.png).
- Passed check-motion (including 128 cached hem states), check-gallery and check-field. Checked both scales of all eleven drawings and four phases of idle and dive. The separate war_audio batch is still pending. Publish bdb90c12 plus the game changes after 8d9b8212 until it is approved. Next verify the isolated export, rider strip and duel playback.

- Isolated Pages candidate built against bdb90c12 with the game diff 8d9b8212..306be270. Passed check-ring-road, check-motion, check-sagas and check-suspend there. Chromium touch at 844×390 verified both flying riders, recorded duels, gallery hashes, score loops and interrupted audio recovery. New Witch-king proof and clip rendered from the candidate. Next confirm the six-file Pages delivery and tree hashes.

### Pages delivery · e17c4fb2

- Source 03900889, game delta 8d9b8212..306be270 applied to the previous public source bdb90c12. The new war_audio batch is still pending, so keep using that base plus the changes after 8d9b8212 until approved.
- main e17c4fb2 on 41c366d2. Verified all six Git blobs. The site archive is 951,521,280 bytes. Both workflows (53109189450 and 53109188152) and Pages deployment 9001557744 succeeded. Direct GET from this cloud still returned 403 after retry. Next device check is the cloak at normal and 3× speed on iPhone and the Nine's arrival in Act I.

### 일반 펠비스트 나즈굴 · 망토

- Fitted the cloak behind the near wing in all eleven hooded poses. The shoulder stays anchored and the loose folds move on the battle clock. Separate seams at duel scale preserve the hood, reins and saddle. [Field poses](review/mantle/hooded.png).
- Inspected both Godot render sizes. Passed check-motion (352 hooded states and 128 armoured states), check-gallery and check-field. Next rebuild the Pages candidate, rider strip and duel clip from the previous public game plus the fell_seat.gd delta. Keep the pending war_audio change separate.

- Candidate built from the e17c4fb2 release sources (bdb90c12 plus game diff 8d9b8212..306be270) and the fell_seat.gd change at 3fc2f03e. Passed check-ring-road, check-motion, check-sagas and check-suspend. Chromium touch at 844×390 verified the two mounted riders in game, in the roster and in the duel viewer, plus music loops and return from suspension. Next verify Pages deployment and the six Git blobs.

### Pages delivery · 347459cb

- Source cd4328c3, main 347459cb on e17c4fb2. Verified six release blobs, workflows 53113958811 and 53113957570 and Pages deployment 9002100171. Archive 951,521,280 bytes. Direct Pages GET from this cloud returned 403 on both attempts. Next device check is the hooded rider at normal and 3× speed on iPhone.
- Until the separate war_audio work is approved, build the public game from bdb90c12 with the game changes from 8d9b8212..306be270 and the fell_seat.gd change from 3fc2f03e. Include the refreshed hooded rider strip from cd4328c3.

### 모르고스 · 철관과 그론드
- Public sound release e00fd653 (source c34e0147) supersedes the older hold above. Build the complete current branch for the next delivery.
- New ten poses for Morgoth. Repacked field, command, fall and detail. Passed pack-field, check-art, check-cutouts and check-web-art (5,100 display cells). Confirmed the Morgoth WebP SHA against all three ledgers. Full historical redraw-ledger --verify stops at a pre-existing mt_captain hash mismatch. Leave unrelated reviews as-is. Next render his duel and verify the combined export with the new raid and hill battle.

### 아몬 술과 에레보르
- Both versions of Weathertop now begin in the east, reinforce from the west and finish on the north ridge. Occupied or unsafe entrances are skipped. The campaign queue determines the flank even after a delay. The board marks the actual entry direction.
- Smaug stays at the right of a fixed board. Fire, bite, roar and inferno attack from the same head. The three old armour slots now track the throat, fangs and brow. A break deals 10 extra damage and opens the neck. Trial HP 310. Four fixed starts gave 4 manual dodge wins and 1 automatic win at both speeds.
- Passed check-ring-road including blocked reinforcement, check-sagas, check-suspend, check-wyrm, check-motion and check-gallery. Next check the head framing in wide view, touch interaction and Morgoth duel on the final export.

- The eye pins all four head cels. During a counter the nose covers the grid and the jaw clears the order panel. Inspected at 1280×720 and 1560×720. The 844×390 Chromium touch run moved into shelter and survived the inferno before switching to auto. Verified the [telegraph](review/emberjaw/web-blast.png), [next round](review/emberjaw/web-recover.png), [Morgoth](review/emberjaw/play_morgoth.png), roster and replacement duel clip. The Weathertop round-boundary probe held the army still to show all [nine arrivals](review/emberjaw/hill2.png) together. Next publish 12 verified files over e00fd653 and confirm Pages.

### Pages delivery · 9d08a474
- Published source 3759bb7b on main 9d08a474. Both workflows and Pages deployment 9002512270 succeeded. Verified the twelve release blobs. Site archive 952,944,640 bytes.

### 에오메르 낙마 무장
- Replaced all ten foot poses with sword and shield, including both resolutions and the defeat. Corrected the imported default profile and sword impact. Reapply the equipped throwing spear after unhorsing for the marshal and Royal Guard. Restore old saved foot loadouts on resume.
- Passed check-art, check-cutouts, check-web-art, check-javelins including four dismount cases, check-mounts, check-steeds and check-suspend. Re-recorded the foot duel. Next verify the export with the large creature detail change and publish over 9d08a474.

### 대형 유닛 기본 배율
- [전후 비교](review/emberjaw/giants.png) 위가 기존 전장, 아래가 기본 배율에서 고해상도 원화를 쓴 결과. 39종 적용, 별도 3배율 펠비스트 유지. On Web warm at most four large strips within the existing eight slots. Fall back to the field while streaming. Updated 39 duel clips in the release checkout.
- Passed check-motion, check-gallery and check-lords. Next finish both mounted shields, test their named mounts and ship with the dismount changes.

### 세오덴과 에오메르 기마 방패
- Repainted both complete sword riders, retargeted five named mounts and removed the obsolete Theoden arm patch and preview. [Godot poses](review/emberjaw/riders.png) include Brego and Firefoot. Kept the separate throwing artwork.
- Passed 30 rendered rider strips, 10518 cutouts, check-art, check-web-art, dismount, mount, steed, suspend and motion checks. Verified both mounted heroes, foot Eomer, Balrog and Ancalagon on Chromium at 844×390 including gallery, web roster and recorded duel. The unrelated historic review hashes beginning at mt_captain still differ. Next include the Rohan Outrider update before publishing over 9d08a474.

### 로한 기마궁수
- [로한 기마궁수](review/emberjaw/outrider.png) 열 자세. 로한 기병의 투구, 녹색 망토와 흰말 문장. New shot origin (40,-82). Checked the draw, loose and arrow in the recorded duel. Preserved the palomino mount.
- Passed 416 mounted guard and rest cases in both directions at 1×/3×, check-art, 10518 cutouts, 5100 browser cells, check-motion and 844×390 Chromium on six units. Next publish rider, dismount and giant changes over 9d08a474.

### Pages delivery · e7b8270e
- Source b9c831bd published on main e7b8270e over 9d08a474. Verified 64 remote blobs and the removal of the obsolete riders/theoden.webp. Publish game site 53119934723, Pages 53119933198 and deployment 9002777213 succeeded. Archive 949,841,920 bytes.
- Direct GET from this environment still returned 403 on both attempts. Verified the exact export in local Chromium. Next device check is the rohan_outrider shot, both mounted shields and the large enemy detail on iPhone.
### 2027-01-01 — 길목 · 뿔나팔 · 러츠의 스카웃 (Claude)

- User: one chokepoint in round 5 is too much. Narrowest way across before: Weathertop town 3 hexes, rivers 3 single bridges, marsh 1. `terrain.widen()` now guarantees five separate ways on nearly every field (four at the least seen); crossings are two abreast. check-plans measures it.
- User: Theoden's riders must come with horns, Boromir the same way. `foley.great_horn()` plays fx/horn_rohan.wav or horn_gondor.wav (built by warsound.py from our own horn clips) over any smaller call. The Rohan riders gallop in from the west with the charge bonus. Boromir's deed is now kind "call": foes within 5 lose 2 action points and fall on a failed courage test, allies gain 1.
- User: Lurtz leads Uruk-hai scouts, werewolves are late. Act 3 uses the new packs scouts and trackers, Lurtz brings scouts only. `hosts.due_in()`: werewolves from threat 40, Gundabad riders from 20, Shelob never as a common soldier.
- Also: no tree or landmark on a bridge, bond line no longer runs under the wait button, beacon finds room by a river.
- Full suite 77 passed. check-online, check-mounted-idle not run. Published 2027-01-02 with the user's yes: source f55f873a, main 7565a6cb, deployment 9015165413 success; the exact folder loaded in Chromium without errors.

### 2027-01-02 — 마흔 전투의 명장면 · 새 원정 난이도 (Claude)

- User: improve the game. New `scenes.gd`: every stop from Bree to the Black Gate has its own event or place (Bruinen's horses, the Watcher, Haldir's archers, Orthanc fire and the fifth dawn, Ents, the charge of the Rohirrim, Shagrat against Gorbag, eagles and the end of the Ring). Replaces map effects that did not fit, such as a watchtower beacon in the Dead Marshes.
- Crash fixed: raids.draw() with an empty bag on the first steps of the road.
- The new road was far too easy: the machine cleared 15 of 16 on normal and hardly lost after battle 12. Now 9 of 14 on normal, 8 of 8 on easy, 4 of 7 on hard before a further 12 % there. Causes: soldiers' rank followed the halved count, only ten stood in the field.
- Deployment notes folded to names, tap opens them. Affliction text no longer leaves the map card.
- Headless checks do not draw the map card: it failed where a stop has both a place and events. Fixed, then map, deployment (notes shut and open) and every event of all forty stops were drawn under xvfb without an error.
- Full suite 78 passed after repairing check-lords' call. check-online and check-mounted-idle not run. Published 2027-01-02 with the user's yes: source fd5c4d00, main cfaea5f4, deployment 9023976035 success; the exact folder loaded in Chromium without errors.

### 2027-01-03 — 새 원정 난이도 측정과 패배 뒤 회복 (Claude)

- User: 원정 난이도. 96 whole roads of forty battles before (3fc53c7a) and after on the same seeds, `measure-road.gd` now drives the Ring's road with raids, gear and the shadow.
- Before: cleared easy 24 of 24, normal 24, hard 11, despair 1. First tries were won 95 % of the time, but the battle after a loss 27 % on normal, 12 % on hard: there 6 of 161 second tries at the same battle, and 10 of 71 acts finished after falling back to their start. Lords fell in three to four rounds.
- After: easy 24, normal 23, hard 15, despair 3. After a loss 57 % on normal, 41 % on hard, 28 % on despair. On hard 50 of 160 second tries, 21 of 64 acts finished after falling back. Losses in a road on normal 2.0 to 4.9. Easy was left alone and never loses.
- Despair: the old tables put the Goblin King, Azog and the Witch-king into the middle of the new acts. Each act has one lord now.
- Fixed: forty men on the eastern edge locked out the enemy's last reserve in 방어선 돌파, and the battle never ended. Holding the whole edge with no enemy left now wins.
- Goals 60 and 90 beyond the Black Gate not measured; their hosts are as before. "새 대장을 영입한다" at the fallen banner not measured.
- 83 checks passed (check-impact, check-reunion, check-rider-shields, check-lifetime under xvfb). check-online and check-mounted-idle not run. Not merged, not published.
