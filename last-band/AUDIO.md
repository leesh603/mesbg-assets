# Field sound

The release uses the rendered WAV and Ogg files in game/. No network calls or extra audio libraries are needed to play. Standard web builds take the credits from game/shell.html. The settings page also credits the recordings.

## Listening

In 설정 choose 소리 미리듣기. The 5.4 second demo starts with rain and a Rohan horn and follows the current environment and battle levels. Switch music off to isolate the effects. The short recordings in [the review directory](../docs/review/) use the Godot mixer with music off and no loudness normalization.

| Time | Cue |
| --- | --- |
| 0–2 seconds | Rain |
| 2–3 | Footsteps |
| 3–6 | Shield, armour, unarmoured hit |
| 6–9 | Bow, arrow, heavy hit, landing |
| 9–12 | Compressed timing with 3× playback selected |

[Earlier mix](../docs/review/warband-audio-old.mp3) · [Revised mix](../docs/review/warband-audio-new.mp3)

This is a scripted comparison, with the same order of calls, not a live match or a recording of a phone speaker. The timing of impacts is driven by the combat animation in play. The clips and preview do not advance a campaign.

## Weapon comparison

[Listen to the weapon comparison](../docs/review/warband-contacts.mp3). A sword, axe, pike, troll club, eagle and arrow strike the same armoured target in order. The second pass begins at 8.15 seconds with 3× combat speed. Both passes use the native game mixer. The combat clock changes the gap between hits while the samples keep their normal playback rate.

The surface layer carries the block, parry or wound. A second layer follows the equipped weapon. A shared cooldown prevents duplicate contacts from firing extra weapon sounds. The mixer protects the primary impact during crowded turns. During accelerated combat it omits the wind-up on landed blows and retains a separate sweep for misses.

To render the twelve groups of three WAVs from the credited recordings, run `python3 battle-foley.py /path/to/scratch --contacts`. Reimport in Godot. From game/ with an isolated HOME run

```
godot --headless --audio-driver Dummy --script ../review-contacts.gd -- /absolute/path/to/contacts.wav
```

## For a phone speaker (Jan 1)

`python3 warsound.py` bakes game/war_audio from the credited recordings in game/ and from filtered noise, `--report` lists how loud each is above 350 Hz, next to the clip it replaces. Blows, swings and bows gain 5 to 10 dB there, the war drums 14. Sets: blows, a killing and a mighty blow, the 28 great deeds (`SOUND` in feats.gd), falls from the saddle, promotion, round drums, a heartbeat, and eight distant sounds that come from one side every 7 to 15 seconds.
Voices are AudioStreamPlayer2D without falloff; `g.heard` is the column a sound comes from. shell.html puts a compressor before the output. The same 41 s battle recorded before and after: median on a phone -39.6 to -32.4 dB, blocks close to silence 16 % to 1 %, no clipping.

## Sources and changes

* [Rain](https://freesound.org/people/alex36917/sounds/524605/) by alex36917, edited by Porrumentzio for Blanket, [CC BY](https://creativecommons.org/licenses/by/4.0/). The revised sound uses a filtered, softened and crossfaded excerpt. [Wind](https://freesound.org/people/felix.blume/sounds/217506/) by Félix Blume, edited by Porrumentzio, [CC0](https://creativecommons.org/publicdomain/zero/1.0/), filtered and looped. [Blanket credits](https://github.com/rafaelmardojai/blanket/blob/88127f234de8471d5593dc482e2f2fddf1981045/SOUNDS_LICENSING.md).
* [Impact Sounds](https://kenney.nl/assets/impact-sounds) and [RPG Audio](https://kenney.nl/assets/rpg-audio) by Kenney, [CC0](https://creativecommons.org/publicdomain/zero/1.0/). Edited, pitched, filtered and combined into new contacts, movement, bow, equipment and interface effects.
* For an offline rebuild, put [rain.ogg and wind.ogg](https://github.com/rafaelmardojai/blanket/tree/88127f234de8471d5593dc482e2f2fddf1981045/data/resources/sounds) and the Ogg files from [RPG Audio](https://github.com/Boyquotes/kenney-rpg-audio-for-godot/tree/22eb79bb843bbcadcaa6ed119353a33265ffad11/addons/kenney%20rpg%20audio) at the top of a scratch directory. Keep the Audio/ subdirectory of [Impact Sounds 1.0](https://github.com/mge372585-png/kenney-audio-packs/blob/72299517d40a4b0f04e2bb9cfc425ad4f9203813/kenney_impact-sounds.zip) intact in that directory. Run `python3 battle-foley.py /path/to/scratch` with NumPy, SciPy and FFmpeg. Run this renderer last if regenerating legacy field or UI sounds. Reimport in Godot before testing.

## Verification

From game/ using an isolated HOME with Godot 4.6.2, run `godot --headless --script ../check-sounds.gd`, then check-skills.gd, check-polish.gd and check-letters.gd with the same command prefix. Run check-impact.gd in a rendered window. Test the exported game at phone width with the browser audio context unlocked by touch. Verify that muting effects does not stop music and that leaving settings stops the demo.

## Continuous Web playback

Use browser sample playback on Web for pooled voices, weather and battlefield beds. The single-threaded export can run out of stream data when moving between scenes or drawing a slow frame. The browser can finish a scheduled buffer without the renderer. Native builds retain Godot streams. Music still has its own playback path.

At 3× suppress competing minor cues and let the selected takes finish. Avoid timed stops on the main thread. Horn calls and end-of-combat cues have higher priority than contact. Muting still stops voices immediately.

With a local export served on loopback, a display, Chromium and Playwright, run
```
timeout 90 node last-band/check-web-audio.cjs http://127.0.0.1:8931/warband/
```
The test taps the settings preview with music off and samples the game's output on the audio thread. Four 190 ms stalls occur in four seconds. The test rejects blank audio, clipping and sustained digital silence. It cannot check physical speaker quality or device-specific routing.

## Horns

In 설정 → 소리와 연출, tap 나팔 to cycle 보통 → 꺼짐 → 작게 → 보통. The soft setting subtracts 9 dB. Master effects and battle mute also silence calls. The preview uses the western muster call at field volume.

[Six isolated calls](../docs/review/warband-horns.mp3) plays west, elf, deep, black, sun and command at source level before the game mixer. Regenerate the one-shots with `python3 last-band/horns.py` (NumPy and SciPy). Keep the eight action layers in skill-sounds.cjs free of baked horns. Test with check-horns.gd alongside check-sounds.gd.
