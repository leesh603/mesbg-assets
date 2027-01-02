# Last War Band · Godot Web

Open `game/project.godot` with Godot 4.6.2. The existing root browser game and the separate JavaScript previews have independent saves and rendering code.

## Play

* 원정 opens the camp, 원정 지도 the chapter map. Choose 지휘관 변경 before the first victory. 병력 영입 and the member cards manage the squad and reserves. Filter recruits by faction with the arrows.
* On the map pick a connected node, deploy, win, take one of three spoils. Stops are 야영, 상인 and 사건. Three defeats return the band to the start of the chapter.
* In battle select a destination or enemy, then confirm by tapping again or with the action bar. Selecting an enemy shows the ground it can strike. A hero can spend Might or Will on a heroic act once per round. Red hexes are the next boss attack. The upper-left objective pauses combat. Leaving mid-battle returns to the last camp.
* 진영 전투 opens a separate four-faction match. 시련의 장 contains six standalone boss encounters with their own records. 도트 도감 plays movement, combat and special actions, with ten steps for inspection. Tap the faction title to jump to a company, or 원화 to inspect the original 19. 비율 비교 (`?unit=balin&compare=1`) shows Glorfindel for scale. 데인 비교 (`?unit=balin&compare=dain`) shows the mounted Dáin style master, or Dáin on foot when viewing his boar mount.
* In deployment and battle use pinch, wheel or the side controls to zoom from 80% to 300%. Drag to pan when enlarged. Tap the percentage to reset. In portrait the game rotates the field and remaps touch coordinates. Browser fullscreen and orientation lock depend on platform support and may require a gesture.

The Web build includes `roster.html`. Search in Korean or by unit ID, filter by faction and switch between rest, attack and orders. Choose a card to load one lossless strip from moves/, play the drawings or scrub all ten poses. Open the game for movement, effects, sound and side-by-side comparisons. Direct links accept `?unit=glorfindel_mounted&pose=special`. Leaving a linked gallery returns to the title without changing the campaign.

## Art direction

Use the [mounted Dáin style master](art/reference/STYLE.md) as the first visual reference in every batch. Use Glorfindel for proportions only. Use five head lengths for an adult human or elf, about 75 pixels upright with a 15-pixel head, and 96 pixels for the mounted reference. Preserve species differences. Compare at native size and nearest-neighbor magnification. Match outline weight, shadow clusters and glints on metal. Check the shoulder, elbow, hand and weapon as one connected silhouette at each pose. Inspect the reins, rider seat, hooves and leg colours through both steps. Use drawn poses and avoid interpolating missing movement. The field packer checks the approved pixels in `art/reference/glorfindel.png`. The two active Glorfindel strips in `game/glorfindel_*.png` contain ten 320×240 poses each, with the same frame indices as the original atlas and the same world size. Godot and the web inspector use these detailed strips directly. Update the corresponding 160×120 band, order and defeat thumbnails when changing them. The web build writes idle.png and attack.png from the exported sprite sheets for direct comparison.

## Data and art

Run `node last-band/import.cjs` in the repository root. The importer uses the original unit definitions, additional tables, prices, troop careers, growth, relics, stage generator and base reward formula. Per-relic unlocks in data/warband-growth.json take priority over rarity as in src/warband-growth.js. The map and atlas packer uses Node with `sharp`. The compiled Godot assets are checked in. Run `node last-band/draw-sprites.cjs` with `pngjs` after changing the hand-registered poses in `company-poses.cjs`. The sprite art order must match ORIGINAL in battle.gd. The images in art are source sheets. Only the indexed rectangles are exported. Edited rider and berserker sheets supersede the corresponding earlier drawings on the paired sheets.

The 510 enabled profiles span 38 factions. Each combatant has an individual row. Keep the 19 approved rows in game/band.png in ORIGINAL order. The other 491 use art/individual/<id>.png. Store eight 160 by 120 cells in the order in field-poses.cjs, with the feet at (80,114). Special actions and falls each add 508 single-cell files in art/signals and art/defeat. The Watcher and the mounted Witch-king use live sequences in colossus.gd for those states. The total of 5,096 stored cells includes their eight preview cells apiece.

The normalized pixel art in this repository is the build input. New drawings were generated with image assistance using the unit artwork as reference. No external art service or raw plate directory is needed to build. To import replacement plates, use `node last-band/import-poses.cjs /path/to/plates new0 step0 pass0 attack0 ready0 brace0 hurt0 follow0 oath0 down0`. Each action needs its matching new plate. art/poses.json records cell order. Later sheets supersede earlier ones for specific weapon corrections. Index 31 adds only orders and falls to the original 19. A null entry in the second-pass stance table retains the original rest frame. For a second pass on a rest pose, import the relevant stand letter from art/stances.json last, with its original new plates present for scale. Running the importer with no parameters rebuilds the two live creature previews.

The field packer writes 62 regular pages and two groups of six supplemental pages, indexed by unit ID. stature.cjs sets painted height and world scale separately from the base size used in the rules. signals.gd coordinates the order gestures and effects. ambience.gd handles sound cues, weather and score transitions. score.py and creature-foley.py contain the procedural audio sources.

The build runs check-art.cjs after pack-field.cjs. It rejects missing or clipped drawings and exact silhouette reuse across units, ignoring colour, padding and registration. Run `node last-band/check-art.cjs --pairs` to review near matches at the same scale. Inspect faces, weapons and the animation in motion as well. A silhouette test cannot gauge visual continuity.

The 18 maps are backgrounds. Bosses, missions and the relics use simplified tactical rules. The original's network modes, old saves and account state have not been ported.

Twelve one-use items live in `game/supplies.gd` (eight to a bag, 2 action points each). `game/glow.gd` with `spells.png` and `vignette.png` holds spell effects, scorch marks and weather; `python3 last-band/spells.py` redraws both sheets.

## Combat rules added on top of the duel

* `game/arts.gd`: one weapon art per fighter, chosen from weapon, mount and body (`pick`). Costs action points and, for the strong ones, spirit shared by the side. `throw()` is the only push routine: the preview, the computer and the blow all use it.
* `game/terrain.gd` places pits, high ground and fires per map (`FLOOR`). A pit sits in `blocks` with the value -1: it stops walking, not sight. `battle.pos()` lifts raised tiles.
* `battle.grip()`: leaving an enemy's side costs two more points. `pincer()`: a companion straight across adds a die and a blow. `hold_off()`: wait until the end of the round; `serial` restores the order.
* `expedition.arrivals()`: tiles of the next wave, shown a round ahead and shut by standing on them.
* `game/perks.gd`: specialties, one of three at each rank (troops) or after 2, 6, 14 and 26 battles (heroes).

## Rules borrowed from the tabletop game

* A duel runs in steps: `RULES.open()` throws the duel dice, `strike_out()` the wound dice, `finish()` Fate and the result. `battle.settle_dice()` stops in the phase `might` when one of the player's heroes can still turn the result and waits for `answer()`. The computer and automatic play decide in `worth_might()`. `state.might` false makes the player's heroes decide by themselves (pause menu).
* `battle.line_up()`: both sides throw for priority each round. The winner's fighters lead the alternating order; whoever called a heroic move acts before everyone with three companions.
* `game/deeds.gd`: twelve heroic actions, one Might each. Move, charge and combat (and shoot for archers) are open to every hero, the others stand on his profile. A heroic charge or shoot brings the warband's remaining fighters forward in the turn order (`hasten`). A challenge can be refused, which silences the hero who refuses. The hero's own act from lore.json stays beside them.
* `game/magic.gd`: 17 spells, casters listed in `BOOK`. The caster picks how many points of Will to throw, the best die must reach the difficulty, then the target's Will may resist with an equal or higher die.
* Two-handed weapons -1 in the duel and +1 to wound, elven blades favoured in even duels, lances +1 to wound on the charge, a charge doubles the blows, a banner within two tiles adds a die.
* `game/sagas.gd`: twelve story battles with their own goal, loss condition, waves and three honours. Trial numbers from `FIRST` on. `godot --headless --path last-band/game --script ../check-sagas.gd -- 16` measures how often the computer wins each one.

### Shield, charge, prone
- Shielding: whoever carries a shield (`RULES.bears`: weapon or drawn kit) may raise it when struck in melee. Twice his duel dice, no blow in return, down again after that one blow; a blocked blow gives the side one spirit. The player is asked (`phase=="shield"`), or it is settled by worth when `state.shield` is off, for the enemy and in automatic play. A shield also adds 2 instead of 1 to a defending fighter's defence against arrows.
- Cavalry charge: a mounted fighter who runs two clear tiles or more (one for expert riders; woods, hills and fire spoil it) has a duel die more. If he wins, infantry below strength 6 on bases up to 32 mm are knocked prone and take twice the blows. Defending no longer cancels a charge. The weapon art of riders finds a path with enough run-up; the old ride-through is gone.
- Prone (`u.down`): no blow back, twice the blows taken, no hold on neighbours, no spear or banner support. Winning a duel or two action points at the start of the turn gets him up; whoever is held by magic stays down. Hurls, blasts, Wrath of Nature, the flood, smashes and every knock rule use it (`topple`). Riders, flyers and bases from 60 mm keep their feet. Drawn with the fallen pose (frame 9).

### Watch, brutal powers, omens, grades
- Watch (`u.watch`): an archer's defend button keeps the arrow for the first enemy who steps into range and sight (3 action points). `arts.ambush` finds the step for spear walls and archers alike, the route preview marks it, `arts.loose` shoots. The walker keeps what action points he has left.
- Brutal powers (`arts.POWERS`): whoever hurls (bases from 60 mm, not mounted) chooses between hurl, barge (everybody adjacent two tiles away and prone) and rend (wounds on strength against strength, one better). `arts.best` weighs all three and avoids repeating the last one.
- Omens (`game/omens.gd`): one event per battle in most expedition and faction battles, never in story battles, strongholds or against bosses. Told one round ahead, with its own dice so the battle's stay the same. `rear` and `flank` bring raiders of the enemy's people (`RAIDERS`); a marked tile that is occupied stays shut.
- Grade (`expedition.judge`): survivors, heroes, rounds and the extra task give S, A, B or C, worth 15, 8 or 3 gold.
- Relics are won in battle or found on the road. No shop sells them.

## Profiles

`game/profile.gd` holds what stands on a tabletop profile: `HEROES` and `TROOPS` assign heroic actions and special rules to every unit (longest matching id wins, `name:value` for rules with a parameter), `RULES` describes each rule as name, text and hooks. A hook is `[key, amount, against, when, how, radius, filter]`; one with a radius is shared with companions. `rules.gd` asks `book.sum/top/best/hooks` for duel dice, fight value, wounds, rerolls, damage and saves, so forecast, computer and dice use the same numbers. `won()`, `hurt()`, `fell()` and `round_end()` run what happens after a blow. Figures without a tabletop profile (most of the First Age) carry comparable rules. `hud.show_profile(id, member)` opens the profile window from any screen.

## Strongholds and warbands

* `game/siege.gd` puts a rampart with a gate across column 6 and the keep behind column 0. The enemy walks the cheapest road to the keep (`flow`), over the wall, through the gate or through a barricade. Whoever arrives costs the keep durability. Waves are lists of warbands, captain first. Between waves the deployment screen returns as the preparation screen (`prep.gd`): works, men and repairs, all paid with supply.
* `game/forts.gd` lists six standing defences. Every fifth wave brings a lord, the tenth completes a defence, later ones go on. Trial numbers from `siege.FIRST` on.
* In the expedition a `defense` stage is a three-wave stronghold. Devices from the shop arrive as free works and reserves can be called up.
* `game/legion.gd`: heroes lead warbands by rank (5, 4, 3 or 2 soldiers). Moves, marches and resolve reach the captain's own band. When he falls his men test courage: enemies may run, ours waver. Four of one people earn that people's army rule on either side (`company.TIES`).
* Use `node last-band/pack-scenery.cjs` to rebuild walls.png and works.png. `check-siege.gd -- 8` measures how many waves automatic play survives.

Rebuild the floor tiles with the scenery packer and the action icons with `icons.py`.

## Materials
`matter.py` paints a tile for each people (planks, ashlar, elven tracery, runed stone, clay and turf, riveted iron, desert brick), hammer dents and the ink stamps of the chapter map. `hud.gd` lays them under panels and buttons (`stuff`, `metal`) and builds the hall behind the menus (`hall`); `road.gd` draws the parchment map (`survey`, `chart`) with a river and landmarks from the chapter seed.

## Loading

The web pack holds everything except the 74 character sheets in `game/field`. `node last-band/pages.cjs OUT` writes those as lossless WebP to `OUT/field`, and `game/sheets.gd` fetches a sheet the first time somebody on it is needed. A release must publish `field/` beside `index.pck`. Battles wait on the deployment screen until their sheets are in. Desktop builds read the same sheets from the pack.

`game/floor.gd` draws the ground and all hexes from one texture (`stamps.py`), so the board is a single draw call. Keep new tile highlights on `battle.hex()`.

Portraits: see "Portraits" below. After changing resting sprites run dump-idle.gd and faces.py again.

## Beyond the expedition

`game/chronicle.gd`: 18 honours (each adds 20 gold to a new expedition), the closing screen after stage 70, further rounds with the same band against stronger enemies (`state.tour`), the battle of the day (seeded by date) and faction battles between any of 19 factions at equal worth. `state.legacy` and `state.records` survive a new expedition.

Automatic muster: `best_band()` in `expedition.gd` looks for the strongest band within points and twelve men, from the captain alone and from the band as it stands, by single exchanges and one-for-two. Bonds, two to four archers, spears and one banner count extra, the wounded less. The captain stays. A second tap takes it back.

Automatic battle: `state.heroic` holds 1 (preferred), 0 or -1 (never) for every heroic action and the hero's own act, `state.thrift` how much Might is kept for the dice. Set in the settings and in the pause menu, read by `taste`, `favour` and `apt` in `deeds.gd`. The enemy pays no heed.

## Controls

HUD layout (`game/hud.gd`): two dark bands carry everything, 74 units at the top and `DEEP` (114) at the foot; nothing opens over the board. The foot holds the fighter's card, then the current page: `mode()` is empty (action buttons and forecast), `list` (heroic actions, spells, items as one row of picture cards in `cell(i)`) or `aim` (one chosen action). Every confirmation stands at `confirm_box()` when the screen is wide enough. `back_button()` goes one step back. Pages rise into place (`rise`).

Interface art is baked by `python3 last-band/ui.py`: `ui.png` holds 48x48 nine-patch tiles (body, panel edge, button edge, three shades, gold, violet and red metal) used by `plate`, `knob`, `slot` and `metal`; `mini.png` the 12x12 marks drawn with `glyph(name)`; `deeds.png` and `lore.png` one icon per heroic action and spell in the order of `DEED` and `SPELL`. Menus share `topbar()` and `button()` in `camp.gd`.

Letters: short names and buttons are drawn by `royal()`. Only the great cries of a battle (`speech.gd` WORDS: Victory, Defeat, Battle, Round N) are English, in Ringbearer. Everything else is Korean in `game/letters.ttf`, a Hangul of our own that `letters.py` draws stroke by stroke in the manner of a weathered Roman inscription (`python3 letters.py show "글자"` for a look). It holds every syllable the game's texts use plus figures and signs; run `python3 letters.py` again after adding words, anything missing falls back to Galmuri. Longer texts stay in Galmuri. `game/ringbearer.ttf` is Ringbearer by Pete Klassen (2002), unmodified and not a source of the Hangul. Its terms: private, non-commercial use, no modification, and distribution only free of charge together with the complete original archive. The archive lies in `fonts/ringbearer.zip` and `pages.cjs` copies it next to the web build. `logo.py` bakes the title from the same letters.

A battle left in the middle: `suspend.gd` writes the battle to `user://battle-v1.dat` at the start of every turn of the player's side; the title offers it as the main button. `check-suspend.gd` closes and reopens seven kinds of battle. A page that no longer fits the game version is dropped.

Motion between the painted poses: `limbs.gd` shears, stretches and rolls the drawn figure about his feet (leaning into a run, winding up, recoiling, turning round, falling, cheering after a victory). It only bends the drawing; tiles, timing and hits are untouched (`check-limbs.gd`). The glare of a hit runs on through hit stop, the body is what is held. The reckoning after a victory waits `REJOICE` seconds, a tap cuts it short.

Treasures: `hoard.gd` holds the newer relics, relic sets, gear, what common soldiers may carry (`COMMON`, one piece each) and the gear enemy captains bring to the field and lose with their lives (`SPOILS`). It adds them to the tables read from campaign.json and lore.json, so the importer does not touch them. Gear with a `rule` lends one of the rules in `profile.gd`, which then shows on the sheet and in the forecast by itself. `CURSED` relics have a price and never come from an event, only from a choice. Icon drawings lie in `icons/` (the newer ones drawn by `python3 wares.py [id ...]` from the recipes in `wares_set.py`); `python3 dots.py [relics/relic_id ...]` turns every one of them into pixel art of one kind in `game/`: a 48x48 grid, one palette, at most 16 colours, one dark outline. Never put a picture into `game/relics`, `game/gear` or `game/items` by hand, put it in `icons/` and run `dots.py`. `LENT` relics teach a profile rule to part of the band. The enemy host grows 1.5% per relic owned, up to 20%, except on easy. `check-hoard.gd` tries every one in a battle.

Tales: `stories.gd` holds tales in three parts (`LIST`, by age), a third way for every single event of tales.gd that only a companion of the right people opens (`THIRD`), and riddles. An act names its effects, chance, `odds` that depend on an earlier choice (`flag`), `n` for who must be in the band, `t`/`x` for what is told afterwards. Every stop with an event carries the running tale on. `s.guests` are those called to the next battle, `s.away` those who come back later. Texts are our own; do not quote the books.

Names: `callings.gd` names every common soldier by people (`m.call`, `company.called(m)`, `company.full(m)`); in expedition battles `u.name` is that name. `annals.gd` writes the book of the expedition (`annals.add(title, line, kind)`), read from the camp and the closing page.

Feuds: `feuds.gd` lists old enemies (`PAIRS`); ours get the rule `feud:key` against them (duel +1, one wound reroll), the first meeting a cut-in and a line, a kill spirit and an action point for all. `CRIES` are lines at the start and for a lord brought down, shown at the foot on the left for 2.4 seconds.

Sites: `sites.gd` puts one or two old things on expedition fields (`r.job.sites`); ending a move there gives its good once, the enemy only plunders. Pictures: `icons/sites`, laid into `game/sites.png` by `python3 dots.py sites`. `fables.gd` is what is told of each relic. `check-tales.gd` covers all of this.

Difficulty: `journey.target()` says what the enemy host is worth at a stage: the room a band usually has (`ROOM`) times `WEIGHT` times the level (`EDGE.host`), half of any extra room the player bought on top. `raise()` fills it from the two leading peoples of the stage table: captains first (they bring Might), then soldiers, better ones in place of the poorest once the ranks are full. The dice are seeded by the road, so map and battle show the same host. `muster()` makes veterans of the rank and file every eleven stages. The enemy closes up before he walks into several blades (`mass`, `lonely`) and his heroes call more actions on higher levels (`EDGE.bold`). Pay is 95 + 2.6 per stage, a lost battle brings 40% of it to fill the gaps.

Wounds and death: `scar` is what a fighter still lacks, `full` what he has when whole. Wounds stay until he rests with the reserve, is treated for gold, camps or a chapter lord falls. Whoever lies on the field at the end is dead (`expedition.toll()`): he leaves `state.army` for `state.graves` and his gear goes back to the store. A mounted soldier loses his horse instead, a bandage keeps a man. Ways back (`journey.raise_dead()`): the relics Elessar (first death of each chapter) and Miruvor (a hero on 4+), four road events drawn only while somebody is dead, and the spoils of lords and picked hosts. Leaving a battle costs a flag; the living come home. With nobody left, 120 gold raises a new band, less ends the expedition (`fold()`). Ents come after stage 10 and one at a time per 25 stages.

Measured with whole roads played by the machine (it drafts at random, heals, hires, leaves a lost field): normal cleared 3 of 9, median end at stage 14; easy 4 of 5; hard 0 of 16, median 4, best 18; despair 0 of 7, median 5, best 8 (its veterans arrive over the first stages). A person plays better than that.

Builds: every soldier has a `build` (`company.BUILDS`): sturdy 힘 +1 and 7% larger, slight 이동 +1 and 6% smaller (the user found 13% awkward; keep within 5–8%), tall 용기 +1, solid 방어 +1 이동 -1, or plain. `u.size` scales the drawing only. Heroes and monsters keep theirs; other armies get theirs from a seed, so a field always shows the same men.

Automatic play is for everybody (top button) or for one fighter for one turn: `u.auto`, set by the 자동 button on the unit card (`battle.entrust(u)`). It works at once if it is his turn, otherwise when his turn comes, and `next_turn()` clears it. `battle.hands_off(u)` answers for both. There is no lasting switch per fighter. `battle.slain(u)` counts what he has killed, earlier battles included; shown on the card, in the profile and on the fighter's page.

Automatic defenders of a wall leave it when the odds are fair (`siege.nerve()`: 0 hold, 1 strike up to four tiles out, 2 hunt what is left), foot over the wall, riders and giants by the gate. `siege.road()` counts comrades on the rampart as a detour, not as a wall.

Automatic play goes after the task of an expedition battle (`game/aims.gd`): each marked place gets the nearest free man, two walk beside the cart, the line gathers on contested ground, breakthroughs run for the eastern edge. Fighters under the orders 사수 or 호위 keep to them. The cart moves two tiles a round, three with two or more beside it. `check-aims.gd` plays the missions through.

Scenes of the tale: `scenes.gd` gives each of the first forty stops of the Ring's road (`ring_road.stage().scene`) its own lasting place (`land`, instead of the one the map would give in `realms.gd`) and its own events (`beats`: round, kind, name, who, how many, where or strength). Fifteen kinds, told a round ahead, marked where they strike; rules run at once, the picture follows in `air()`. State in `r.job.scene_at`. Raids have none. The first random omen stays away where a scene has beats. `check-scenes.gd` plays them all.

Strength on the Ring's road: `expedition.threat()` is the age of the tale (who may appear), `pace()` how hardened the soldiers are, `journey.CLIMB` how much bigger the host, `front.wider()` how many stand in the field at once (10 to 15). `journey.LIFT` is what each level asks on top until the Black Gate. Whole roads of forty battles by the machine, 24 of each level (`measure-road.gd -- FILE 4 40 hard 0`: file, roads, goal, level, first seed; it fights or flees raids, wears gear and sings the shadow away): easy 24 cleared, normal 23, hard 15, despair 3. The machine shops well and fights plainly, so read these against each other, not as a player's odds.

A lost battle on the Ring's road: bands of twenty and more had the reserves of a dozen, so one rout decided the act (hard: 6 wins in 161 second tries at the same battle, now 50 in 160). Now `expedition.rescue_limit()` saves a share of the field (`SAVED`), the enemy comes back without part of what it lost (`journey.wear()`, `worn()`, kept in `state.dent` until the battle is won or the act begins anew; a lord keeps up to two wounds of it), and a band beaten back is brought up to a share of its room (`journey.RALLY`, `reserve()`). Lords take one more wound for every two fighters beyond twelve, at most six. The old road keeps its numbers. `check-recovery.gd`.

Before a battle the field notes (`camp.field_notes`) show names only; a tap opens what they do.

Names (`perks.NAMES`): `u.tale` counts what a fighter has slain by kind, `chronicle.battle` adds it to the member, and `perks.title(m)` picks the greater, then the rarer name. It works like a specialty and is never on offer. The roll of the fallen (`chronicle.graves`, button in 업적) reads `state.graves`; `m.by` is the enemy who slew him.

Chapters hang together through `game/front.gd`. `PLOTS` gives every chapter from the second on a scheme of its lord (`SCHEMES`) that weighs on all its battles until a picked host is beaten (`road.foiled`). Every battle won leaves a gain (`GAINS`, by mission, twice for a picked host) in `road.gains`; `size(mission)` is its strength and is only non-zero in the last battle. From the second chapter on the band chooses one of three `ROUTES` (screen "route", with what the last chapter brought in `state.recap`). `state.goal` is the length of the run (20, 40 or 70 battles, 70 when missing); use `front.last()`, never 70. `front.tries()` counts how often a chapter may still be retried; below zero `state.spent` ends the run.

Wounds: `RULES.wound()` goes up to 9. Above 6 a blow needs a six and a second roll (7 is 6/4+, 8 is 6/5+, 9 is 6/6), so roll with `RULES.pierces(n)`, weigh with `RULES.share(n)`, print with `RULES.label(n)`. A monster's common blow counts armour two points lower ("rend" hook); only the brutal power (`u.rip`) goes strength against strength.

Portraits: the turn strip, the unit card and the reports show `game/heads.png`, one 60 px head per fighter cut by `faces.py` from the double-size drawings at the squares in `game/faces.json`. It is part of the pack, so a portrait never waits for a sheet and never shows an older one. After a redraw: `dump-idle.gd`, then `python3 faces.py /tmp/idle.png /tmp/idle.json game/faces.json game/heads.png [id] [id=x,y,size]` (middle of the head and side of the square). Head and collar only, creatures too.

### Battlefield art

Run `node last-band/pack-scenery.cjs` from the repository root after editing the source sheets in `last-band/art/scenery/`. The packer projects banks onto the six exposed hex edges and assembles the terrain, mission props, sites, landmarks, siege art, raised ground, fire, bridges and flowing textures. The web build checks the decoded pixels with `--check`. Keep the full paintings outside the Godot project and Pages. The older props, walls, tiles, water, engines and dots scripts can overwrite these textures. Always repack scenery after using them.

Terrain IDs 0–11 cover the four rock, ruin and grove families. IDs 12–15 are foreground brush. The additional three rows at 16–27 are visual variants selected by cell coordinates in both modes. Keep map and save IDs unchanged, with a shared (48,86) anchor in 96×112 cells. Sites retain 13 columns of 96×96 so the map, camp and HUD use the same art.

Everything on the field is seen from the front and a little above. `expedition.GROUNDS` names the floor of every region for battles, strongholds and menus alike. The old top-down maps and tokens in `game/expedition/` are gone; do not bring them back.

Heights: `stature.cjs` holds the scale of every sheet, `colossus.EVEN` single poses painted too small or too large. The kneeling guard drawing is only used for a raised shield, never for standing next to an enemy.

Facing: `face_foes()` turns a resting fighter to the nearest enemy, at once beside him, after a quarter of a second or more farther off so that a line does not whip round together; a struck one to his attacker. On a walk `limbs.looks()` decides each step beforehand: rows of hexes are half a tile apart, so swaying up or down the board must not flip him. The turn itself (`limbs.about`) dips, shows the old side until its middle and comes up on the new one, never squeezed thin (the user found flips and paper turns awkward).

Battle sounds: `python3 last-band/blows.py` (needs ffmpeg) writes `game/fx/` and the older names `sword_flesh`, `sword_armor`, `sword_shield`, `sword_parry`, `axe_hit`, `critical_hit`, `arrow_impact`, `monster_hit`, `push` and `dice_roll`. Blows must not hold a pitch between 200 and 1500 Hz: the first set did and rang like a chime. `game/foley.gd` picks a take by what struck and what it met, plays the horn of a people (`HORNS`) and the bed under a battle (`bed`).

Camera of a fight: `game/director.gd` lays `field.lens` over the player's own zoom while blows fall (closer for heroes, charges and kills, only the great moments at double speed) and lets go for the next order. `director.cue(point,size,seconds)` shows a place. Can be switched off in the settings.

Saves go through `game/vault.gd`. In a browser never rename or remove a file under `user://`: the background copy to the page's database breaks off with "Failed to save IDB file system" and progress is lost. Check for both: `check-camera.gd`.

Words on a phone: nothing below size 18 (about 10 px on a phone held sideways), nothing cut, dropped, colliding or spilling out of its board. `check-letters.gd` reads 61 pages through `hud.ledger` and holds that; `-- list` prints the faults. Long lists of effects go through `camp.lines`/`fold`/`folded` (two lines) or `hud.close` (narrow dots) instead of shrinking.

Random taps: `check-monkey.gd -- <seed> <taps> [deep]` presses whatever can be pressed in every mode; `deep` begins along the road with a full band. Compare fighters with `is_same`, never `==` or `!=` across two battles.

Horses: a rider is one painting with his horse, so another horse is another coat laid on the painted one. `python3 horses.py bake` finds the horse in the ten large poses (`game/details/<id>.png`, pieces listed in `KEEP`), lays the coats in `COATS` on it and writes `game/field/coat_<id>_<coat>.png` and `game/coats.json`. `label <id>` numbers the pieces of a painting, `look <id>` shows what was found, `try <id>` the result. After a redraw of one of those riders: `label`, correct `KEEP`, `bake`. `quartermaster.coat(m)` names the strip a member needs (nothing when the painting itself shows the horse), `sheets.strip()` fetches it. Check: `check-steeds.gd`.

Gallery: `battle.draw_stage()` draws only the fighter, his motions and the ground; `game/gallery.gd` draws everything around him in the interface, dressed like his people, with his numbers and a way to his profile.

Standards and vows: `game/oaths.gd`. A new expedition sets out under one of eight standards (`BANNERS`: something good, something bad, opened by counters in `state.legacy.count`) and up to three vows (`VOWS`: burdens that pay 40 gold and 4 XP each when a lord falls, three of them a relic as well). Kept in `state.banner` and `state.vows`; expeditions begun before have none. Two of the four soldiers on offer follow the standard (`want()`). The best result under each stays in `legacy.banners`. Pictures: `python3 banners.py`. Check: `check-oaths.gd`.

Comrades: `game/fellows.gd`. Soldiers who end rounds within two tiles of each other in two battles and live become comrades (`m.fellow`, by number `m.no`; one each). Within three tiles both have +1 in the duel (they are `pals` like the heroes' bonds), after four battles together one saves the other from a deadly blow once a battle when adjacent (`ward`). A death leaves the other raging for that battle, then grieving three battles (courage -1) with a score to settle with the slayer's people: one wound reroll against them until three are slain, which earns the mark 맹렬. Whoever is raised from the dead finds his comrade again. Check: `check-fellows.gd`.

Rules: `game/rulebook.gd` shows them as picture cards, chapter and part, ten cards at most. No walls of text on parchment (the user finds them uncomfortable): split a page or give it pictures instead.

Annals: a card per event with a face or a sign (`annals.add(title, line, kind, faces, sign)`, signs as in `rulebook.picture`); the dead of one battle share a card. A night at a camp also offers a fire (`fellows.night()`: binds two comrades) or, while somebody grieves, a wake.

Intent: `battle.foresee(u)` runs the same choice the computer makes (`single_out`, `at_hand`, `arts.best`, twice because he looks round again after walking) without leaving a trace, and names his victim. During the player's turn `guess()` works out one enemy a frame; the next one is drawn as a dashed line on the ground, all of them with 위협 on. Spells, dice-driven heroic actions and lords are not foreseen. `check-intent.gd` holds it to 80% (93% measured).

Advance: `battle.march()` (전진, offered by `can_march()` when nobody is in reach) walks each fighter as near as he can come without standing in `strike_zone` of any enemy; ends at the first enemy blow, at a touch, or when somebody has a target. `check-march.gd`.

Doctrines: `game/plays.gd`, ten ways to fight, each opened by who is on the field and one of some relics or the standard. Two at most, fixed for a battle in `r.job.plays`. `check-plays.gd`.

Lessons: `game/lessons.gd` opens the action buttons over the first three victories of a player (`legacy.count.win`), off with `state.lessons`. Memories: `game/memory.gd` makes the page shown first at the end of an expedition out of graves, comrades, revenge and lords. `check-lessons.gd` covers both.

Shapes of the ground: `terrain.PLANS` (river, rift, pass, crown, town, marsh), chosen per battle by `expedition.plan_of(job)` out of `SHAPES[map]`, about two battles in three, never the first or a stronghold. `lay()` puts them down before the scattered obstacles; `river` cells are blocks of -1 (see across, not walk) that swallow whoever is thrown in, `spans` the bridges. Drawn by `floor.stream()` with the packed bank and bridge sheets. Matches beside the road stay as they were. `check-plans.gd`.

Devices of the ground: `engines.gd`, laid by `sites.lay()` before the old things, kept in `r.job.sites`. Each belongs to a shape: `winch` (river, rift: one bridge falls, never the one that keeps the field joined), `rocks` (pass: three rows, friend and foe), `wall` (town: opens the way), `cairn` (crown), `wisps` (marsh). Whoever stops there sets it off, the enemy too: `sites.scheme` goes for it, and neither the enemy nor auto play uses one by chance when it would do them no good. `zone(e,evil)` is what is painted red beforehand. The devices occupy columns 8–12 of `game/sites.png`. `check-engines.gd`.

Lords: `game/lords.gd` holds the fight of each chapter's end: attacks in turn (`moves`), the answer to each (`KINDS`), a weak point and two moods at two thirds and one third of his wounds. State is `r.job.lord` plus fields on the unit (`floor`, `open`, `gap`, `soft`), so a kept battle resumes. `floor` stops a lord from losing a whole mood in one round.

Lands: `game/realms.gd` gives every map one trait: a danger told a round ahead (steam, lava, landslide, barrage, the eye) or places to hold (beacon, gold, webs, healing trees). State is `r.job.realm`. The props are `icons/realms`, laid by `dots.py realms`. Check for both: `check-lords.gd`.

Interface sounds: `python3 last-band/uisounds.py` (tap, forge, deny, page, gate, coin).

Middle-earth dress: `python3 last-band/realm.py` bakes `realm.png` (strip, corner and stud for seven peoples), `runes.png` (elder futhark) and `paper.png` (parchment). `FOLK` maps a faction to its people; the interface wears the ornament of whoever acts in battle and of the captain in the menus. `sheet_of(rect)` lays a parchment and sets `ink`, after which `write` turns the bright panel colours into ink. The motifs are generic historical ones, not emblems from the books or films.

Buttons: `knob` and `metal` hang on a spring (`touchy`): they give under the finger, jump back, and shake when disabled. `struck(p)` runs on every finished tap and starts sparks, a ring and rising runes that survive a page change. New screens pass a gate (`draw_wipe`) and their buttons step in one after another.

Drag from the acting fighter to a hex or an enemy to give an order; release over the HUD to cancel. Tap twice does the same. Hold a fighter for the detail window, hold the screen during enemy turns to fast-forward, drag empty ground to pan, pinch to zoom. A step can be taken back until an attack, item, act or captured point. Desktop: 1-6 actions, Enter confirm, Space end turn, Z take back, Esc cancel, right click cancel, wheel zoom.

`node last-band/import-legacy.cjs` refreshes hero acts, bonds and gear prices from the original game. `python3 last-band/strikes.py` and `icons.py` redraw effects and icons. For obstacles see Battlefield art.

## Verification

From the repository root, set GODOT to the 4.6.2 executable with web templates installed.

```sh
bash last-band/build.sh /tmp/warband-web
node last-band/check-web-art.cjs /tmp/warband-web
cd last-band/game
"$GODOT" --headless --script ../test.gd
"$GODOT" --headless --fixed-fps 60 --script ../check-gallery.gd
"$GODOT" --headless --script ../check-motion.gd
"$GODOT" --headless --script ../check-trials.gd
"$GODOT" --headless --script ../run-test.gd
```

The Web check decodes each lossless strip and compares every visible pixel in the 5,100 display slots with the registered art and blade overlay. Four slots in the lightweight viewer show representative frames of the two live sequences.

Serve the resulting web directory over HTTP or HTTPS. The build script pairs the pack with the project's single-threaded web runtime in lwb2. Check the logs for script errors and the final PASS lines. The continuous test uses a fixed seed, purchases within the gold and deployment budgets, and separate QA save slots.

### Mounted equipment previews
After changing the shield attachments or any affected rider's source strip, run the following from `last-band/game` with a renderer (Xvfb is fine) after the normal project import.

```sh
godot --audio-driver Dummy --disable-vsync --script ../check-rider-shields.gd
godot --audio-driver Dummy --disable-vsync --script ../render-riders.gd -- "$(realpath ..)"
```

Commit the resulting `last-band/riders/*.webp` with the attachment changes. The web roster uses these Godot captures for the cards and the ten-pose viewer. Leave `moves/` and the field pages as original textures so the game can draw the layers exactly once.

## Tactical skirmish and AI practice

Open 온라인 대전 on the title screen or use `?online=1`. Pick 선 or 악,
create a room and give the other player the six-character code. A link with
`?room=ABC234` fills in the code without claiming the seat. The host chooses
a side and the guest gets the other. Keep the host game open during play.

For solo play, choose a side, battlefield and budget, then tap AI 연습전. The opponent
starts with a legal band. Use AI 편성 보기 to change its fighters and equipment.
추천 편성 and 다시 뽑기 generate bands for the side currently on screen.
AI 편성 완료 returns to your own draft. Start with 연습전 시작. After the match,
재대결 keeps both rosters and equipment, and 다시 편성 reopens the draft.
Practice runs locally, uses no room token and does not overwrite a reconnect.

Before creating a room, the host sets a shared limit from 200 to 2,000 gold
in steps of 100 (default 600). Each side spends its own allocation on 1–8
fighters and their equipment. Variants of the same hero share a card. Use
형태 전환 to preview forms and tap the portrait to recruit or swap in place.
A swap retains compatible equipment. Use × to remove a fighter.

Tap a recruited fighter or 장비 상점 to buy one item per fighter. The six
items use campaign prices and base bonuses. Arrowheads require a shooter.
Tap a worn item for a full refund or choose another to pay the difference.
Confirming locks the band and purchases. The host checks item IDs, costs
and eligibility on both sides. Rooms created on warband-1 retain their
600-gold limit and no shop. Campaign saves and inventories stay separate.

오토 켜기 lets the local side choose movement, attacks, abilities and guard
orders automatically. The host validates them just like manual orders. 오토 끄기 stops
future orders, leaving a submitted action to finish. Rejoining restores
manual control. Both players may enable auto independently.

Either player can tap ×1 next to 오토 to cycle through ×2, ×3 and ×1.
This changes animation and auto pacing for the room and survives reconnects.
Network retries and the number of actions per turn stay the same. The upper
bars show team HP. Each block under a fighter represents one wound, with
a pale trail for damage just taken. The shield marks a guarded fighter.

The opening side is random. Select an unused ally and tap a highlighted hex
twice to move or attack. In a new room a move, hero act or spell locks
the activation to that fighter. Attack or guard to finish. An attack needs
three action points. A volley or a kill with a combat bonus can give another
attack. Guard adds one defense until the fighter next acts. Once everyone has acted a new round
begins. Eliminate the enemy or have more HP left after 20 rounds.

On the first tap, a translucent fighter previews the destination. Red marks
show which enemies can be attacked from that hex. When targeting an enemy,
the two percentages show the probability of each fighter losing at least
one HP in that exchange, including guard, charge, equipment and Fate.
A ranged shot has no retaliation. Tap the hex again or use the gold button
to commit. 취소 clears the preview. Previewing rolls no dice.

The host and AI practice player can choose 숲길, 옛 성터 or 잿빛 고개 with
the arrows below the two faction portraits. New rooms use warband-4. Both
players need an updated client. Warband-1 and warband-2 rooms retain their
open board and basic actions. Warband-3 rooms retain their terrain and
one-use actions. Start a fresh match to play with the full campaign books.
Rocks and ruins block walking and line of sight. Flyers can cross them but
must land on an open hex. Entering woods costs two movement points, or one
for rangers and flyers. Cover penalizes the shooter's hit roll by one.

Select a hero and tap 기술 to see the activation condition, cost and
highlighted recipients. Confirm to apply the entire group. The host calls
the campaign's Valor.subjects and Valor.perform, including the named act's
filters, sorting, target limit, Might or Will cost and all action steps.
This includes 217 named acts across 291 profiles. Melkor and Annatar use
the campaign fallback 영웅의 전투. If a condition or resource is missing
the button explains why. The ready filter uses unspent activations in
the alternating turn order. A loan ends when its source activates again
or dies. Marks and follow-up attacks carry over between orders.

Tap 마법 to open that caster's complete Magic.ready book. Choose a spell,
select a highlighted target for directed spells, choose 1 to 4 Will dice
within the available pool, then confirm. The preview includes resistance.
The host calls Magic.cells and Magic.cast for all 17 spells. Engaged units
cannot cast. Each attempt costs two action points and the selected Will
dice, including failures and resisted spells. An eligible fighter can use
one hero act and one spell per activation while resources allow. Neither
automatically ends the activation. A failed cast still counts in the report.
Auto can choose from the same books. No campaign progress is required.

The result lists remaining HP, actual damage dealt, kills, HP restored,
successful Fate saves and total powers used. Counters credit the fighter
who delivered the blow. The gold row has the highest score on each side,
with two points per wound dealt or healed, three per kill and one per
successful save. Ties favor draft order. The score never decides victory.
Use 전장 보기 and 전투 통계 to switch between the final board and report.

This is a separate skirmish ruleset. It uses the existing grid, opposed dice,
fight values and wound table, with automatic fate, simplified shooting and a
mounted charge bonus. The draft replaces the deployment phase.
The host validates commands and supplies the dice and snapshots through the
existing lwb-worker room API. Use with friends. This is a trust-based mode,
with no server referee. The worker expires rooms after six hours without
writes. The latest room token stays in user://versus.json for reconnects.
Do not share that file. Separate players need separate browser storage.

From last-band/game run `godot --headless --script ../check-versus.gd`.
Run `godot --headless --script ../check-practice.gd` for forecasts and solo games.
Run `godot --headless --script ../check-field.gd` for maps, powers and scoring.
For a two-client test, run a local lwb-worker with an isolated D1 database
and use `godot --headless --script ../check-online.gd -- 8787`, substituting
the local port. This test writes only to loopback and separate test saves.

Places along the road: `vistas.gd` draws the picture behind a stop, what moves in it, and the player's fielded men standing there (`band(spots)`, `fire(at)`). Ten 640x288 pictures in `game/vistas/`, painted by `python3 vistas.py [name ...]`: camp, road, wood, stones, ruin, peak, hall, shore, plain, field (spoils). `EVENTS` gives the picture of each single event in the order of `tales.gd`, `TALES` those of the longer stories; a new event needs an entry. The event scroll is on the left (`road.PAGE`), the subject of every picture on the right. `check-vistas.gd` checks the pictures and that every choice fits its row.

Opening of an act: `road.opening()`, shown once in place of the map while `state.opened` is not the current chapter and its first column is ahead. `vistas.ACTS` holds the land and the line of each of the fourteen acts. Five more pictures: tower, gate, fire, hoard, dawn. The finale stands on `dawn`, a lost expedition on `field` (`memory.gd`, `chronicle.gd`). The battle log (`camp.log_book`) reads the same `g.history` lines as before and draws them as cards with faces.

Pace of painting: `battle.repaint()` decides each frame which layers are painted again. A menu left alone is painted every third frame, in battle the HUD and the ground take turns, fighters who only breathe are painted every second frame; a touch, a change of screen, phase, fighter or chosen tile paints at once. The camera moves whole layers, so it needs no painting. Something new that must move at full rate has to count as `lively` there. `camp.once(key,make)` keeps what the camp works out about the band until the next touch. `single_out` works out each tile once, not once per enemy. `check-pace.gd`.

## Combat quality checks

* Settings keeps independent levels for battle, environment and UI, alongside music. 효과음 temporarily mutes the three effects groups. 섬광 switches off the impact silhouette, hit tint in duels and spell screen flashes. Under 자동 전투 choose 직접 조작, 일반전만 자동 (manual for elite and boss stages), or 모두 자동. These settings carry into a fresh expedition. The in-battle switch still controls the current encounter.
* Run `godot --headless --script ../check-polish.gd` from game/ with Godot 4.6.2 and an isolated QA user directory. Run check-impact.gd and check-rider-shields.gd with a display. Close-up equipment overlays, ranged releases and landing sounds need separate checks.
* Run `godot --audio-driver Dummy --script ../review-roster.gd -- /tmp/review` with a display. Each row shows idle, two movement poses, windup, strike, recovery, guard, hit, special and fall. Pass a page count after the output path for a subset. Full runs preserve reviewer notes in review.tsv by unit ID. Keep the 85 sheets outside the public site.
* Run `godot --headless --script ../measure-campaign.gd -- /tmp/normal.tsv 3 70 normal`, then `node ../compare-campaign.cjs ../../docs/review/normal-before.tsv /tmp/normal.tsv`. Use an isolated HOME because simulations use the normal save and suspend code. Omit the difficulty for all four levels. Each stage is a fresh fixture with a seeded road, party, training and field capacity. The run number rotates three parties. Compare paired results, including losses, rounds and individual missions. A single fixture per encounter cannot estimate the win rate of actual players.

### Objectives, movement and resuming

* The objective panel forecasts the round-end result at current positions. A pending move substitutes its endpoint for the current fighter. The numbers are friendly and hostile control weight within one hex. Attacks, future enemy turns and casualties are not simulated. Forecasts yield space to boss warnings, omens and realm events.
* Run `godot --headless --script ../check-tactics.gd` and `godot --headless --script ../check-suspend.gd` with an isolated HOME. The first checks gait registration, close vs ranged poses and preview rules. The second reopens nine battles and compares the round, result and survivors after autoplay. Saves from before omen state was stored use the saved battle seed for future omen placement.
* To repeat the objective sample from game/, run `godot --headless --script ../measure-campaign.gd -- /tmp/objectives.tsv 12 70 normal 1 escort,hold,survive`. Compare with `node ../compare-campaign.cjs ../../docs/review/objectives-before.tsv /tmp/objectives.tsv`. The final argument filters seeded fixtures by mission.

### Campaign preparation and recovery

* Open 작전 회의 from camp or the selected encounter. The portraits open the unit sheets. Army points in this preview use base profiles including reinforcements and the rival, excluding gear, training and temporary effects. The full heal costs gold only when tapped. Recruiting shows the projected field and reserve split before confirmation.
* In 진영 · 유대, count only the fighters marked for deployment. Two of one faction gain +1 courage, four unlock its listed trait, and at six a fighter who starts a turn within two hexes of a living ally of that faction gains one action point. The thresholds are fixed at deployment.
* Keep bonded heroes within three hexes for +1 in duels. Martial pairs grant one extra action point the first time each hero starts a turn together in a battle. Courage pairs grant +2 courage while close. Multiple partners cannot stack the same effect. Run `godot --headless --script ../check-bonds.gd` from game/ to check all 44 pairs.
* Major encounters show the boss's abilities and a counter before combat begins. Tap to skip. The two phase notices during combat report what changed without stopping play.
* On campaign deployment choose 방패벽, 쐐기진 or 분산진. 원위치 restores the positions before the first preset. Manual swaps are still available. Siege uses its own setup. Battle start commits the coordinates. The recommendation has no stat bonus.
* In Easy and Normal, a wipe with four or more fallen members allows up to four or three recoveries respectively, once per stage per tour. Dismounts and relic saves do not consume those slots. A voluntary retreat never triggers rescue. A chapter retreat with retries left can also replenish a depleted force with ordinary soldiers.
* From game/ with an isolated HOME, run `godot --headless --script ../check-council.gd`, `../check-scars.gd`, `../check-letters.gd` and `../check-suspend.gd` using the same command prefix. To replay the continuous expedition run `godot --headless --script ../measure-road.gd -- /tmp/road.tsv 6 30`. Use the maximum cleared value per seed as the high-water mark. A chapter retreat can lower the final value. The script uses shop offers, healing, expansion, perks, promotions and drills with auto combat. It does not model manual formation changes, gear shopping or player skill.

Fitting out: `camp.outfit(u)` is the gear page. Left the man, his places and his numbers with the piece in hand; right the store or the merchant; below the piece in hand. `company.KINDS` sorts all hundred pieces (무기, 활, 방어구, 마구, 장신구, 도구); a new piece needs an entry. Heroes who are beasts or monsters (Beorn as a bear, Huan) carry only 장신구; `company.bar(id,m)` says in a few words why a man cannot carry a piece, empty when he can. `equip(m,id,place)` exchanges what is in the given place. `check-gear.gd`. Grades (S, A, B, C) are set in the Ringbearer letters, hero ranks in the carved Hangul (`hud.royal`).

Dice that are seen: `dice.gd`. `dice.png` (`python3 dice.py`, with `dice.json` for the order) has a die for each of the 39 peoples: faces 1 to 6, the people's sign on the six, two in flight; a new people needs a row in `dice.py`. `cast(u,list,need,word,won,add)` throws over a fighter's head (fate, courage, spells and their resistance, the barrow, the Ring); common saves show only when they succeed. `rules.finish` tells its dice in `r.throws`, `RULES.thrown` holds the last `best_roll`. `run.fates` holds the great throws of the reckoning (Miruvor), drawn by `hud.draw_fate` before the result; a touch lets them fall at once, then goes on. A chance in an event is a real die now: `stories.need(act)` turns the probability into what must be thrown. In the online duel the dice are `quiet`. `check-dice.gd`.

Lords may have `wounds` (more than the common clamp) and `from` (the mood at which their `later` moves begin). The Witch-king fights both moods in strength: first fiercer on the fell beast, then on foot with the mace at strength 7. `bal`-style runs of 30 battles with one realistic band: won 65% before, 47% now, the lords after him 45 to 50%.

Things of renown: every piece of rarity 2 and 3 has a rule of its own, after the tabletop profile where there is one (`company.BASE`, `hoard.GEAR`: `rule` may name several, `art` lends one weapon art). `arts.LENT` holds the nine arts that only gear teaches: feint, pierce, stun, seven, quake, and once a battle (`arts.ONCE`, `u.used`) fatal, horn, light, foresee. `u.trick` and `u.thrust` last for one blow. `company.words()` puts what sets a piece apart before its plain numbers. `check-wares.gd`.

The fallen: `state.lost` keeps the family of every dead hero of an expedition (`expedition.slain()`); no market or event offers him in any form until a relic, an event or a spoil brings him home.

Hosts: `hosts.gd` says whose host a battle on the road is. `LORDS` gives every lord his own people and his guests, `ROADS` three or four hosts for each chapter; `journey.raise()` exchanges strangers for men of that people (guests at most 40%) and fills the rest from it. What one people lacks in worth it makes up in `job.mettle` (0-5, soldiers up to 40 points). `KINDS` is the way each people fights, kept in `r.job.host`: goblins keep coming while a chief lives, Mordor runs under the whip, Isengard sets powder, Gundabad names a prey, Harad looses arrows, Easterlings lock shields, Dunland throws torches, wolves hunt whoever stands alone, spiders drop unless their tile is held. Omens, the land and lords speak first. `check-hosts.gd`.

The field has no cap of twelve any more, only the points and `oaths.MANY` (40, what our side of the board holds); the vow of the few still means eight. Bearers of the One Ring or the ring of power may hire heroes and common soldiers of the dark (`recruitment.thrall()`), half of the market each.

Cries: `cries.gd`. In an expedition battle a hero with three more of his people alive may raise their cry, once, for two spirit and no action points. It stands in the list of heroic actions as `cry`; `r.job.cried` remembers it. Automatic play raises it when the lines have met. `check-cries.gd`.

Soldiers who matter: `profile.NOTABLE` (powder, drumbeat, colours, witchblood, martyr) work through `parting()` when such a man falls and `beat()` once a round; the enemy's carry an orange diamond beside their wounds. Picked hosts carry one of `hosts.BLIGHTS` (`job.blight`), told on the road and at deployment.

Roads of the heroes: `destiny.gd` replaces the hundred kills. `LIST` gives for each family what the tales ask (`need`: any one inside an entry will do) and what comes of it: another `form` from progression.json, a `gift` (name and mods, `m.fated`), or for Gandalf the `return` through death. `m.path` keeps lords beaten and battles beside others. Beorn and Grimbeorn change into the bear when half their wounds are gone (`skinchange`). `check-destiny.gd`.

The market shows nobody who stood in the last eight (`s.history`), and leans half as much to the peoples one already leads.

Hope and shadow: `shade.gd`, one scale from 0 (bright) to 10 (dark) for a whole expedition, kept in `state.shade`. `TIERS` says what each quarter does: hope lends courage and fate, from 6 a black rider comes in the third round of an ordinary battle and victories pay more, from 9 two of them and a fiercer enemy. It falls when nobody is lost and when a lord falls, rises when a hero falls, for the One Ring and for servants of the dark. `ACTS` are the bargains on its page (from the badge on the map), each once an act; what is burnt is the Ring first, then a cursed relic, then the last found. The ground of the battle darkens from 6. `check-shade.gd`.

Order of the band: `lineup.gd`, eight ways on the 부대 편성 page (joined, in the field, heroes, points, people, arm, kills, wounds), the same way again turns it round. Only the view is sorted; `state.army` keeps its order, because its first fighter commands and a suspended battle finds its people by place. The equipment page follows the chosen order. `check-lineup.gd`.

Great deeds (비기): `feats.gd`. Every hero of 100 points and more has one in `LIST`: a name, one of 13 ways to gather, one of 28 ways to let it loose, and the place in the tales it comes from. Battles begin half gathered, in the first expedition of a hero nobody has led before (`state.legacy.led`, `state.debut`) fully. It takes no Might and no action points and can be gathered again. Only in expeditions; online duels keep their own rules. `check-feats.gd`.

Horses: `mounts.gd`. A won duel or a hit may go into the mount instead of the rider; he then goes on with his foot form, falls on 1-5 and is struck on 1, and has his horse again in the next battle. The enemy weighs it (`wiser`, `CRAFT` by difficulty), the player points at it with the button over the order. Bosses and riders without a foot form stay up. `check-mounts.gd`.

Soldiers climb five steps (`veterancy` in campaign.json), each with a specialty; `climb`, `climbed` in `expedition.gd`, stripes on card and field. `check-growth.gd`.

Speed in the browser: `sheets.packed()` remembers its answer, since a look for a missing file costs an exception there; `shell.html` stops at about 900 lines and lowers that only while it helps, draws every second frame on 120 Hz screens and answers the engine's scissor query itself.


Who is for hire: `fame()` in `recruitment.gd`. `MAIN` heroes of the tales weigh 8 and return after two markets, `KNOWN` 2.5, `WIZARDS` other than Gandalf .15, the rest 1; the forms of one hero share his weight. About three in five heroes on offer are main ones. `check-fame.gd`.

Raids: `raids.gd`. At every step of the road, whichever way was chosen, the dice may bring something out of the dark (`ODDS` by level, more with the shadow, at most two a chapter, never before the first battle or a lord). `LIST` are battles outside the count of the expedition with spoils of their own: black riders up to stage 19, winged ones from 20, wargs, wights, trolls, a Balrog. `ROADS` are mishaps settled by a die. `s.raid` keeps what is going on. `BITE` comes from whole measured battles. `check-raids.gd`. In ordinary battles `omens.gd` adds a rider who leaves after three rounds, a troll, crebain and the black breath.
