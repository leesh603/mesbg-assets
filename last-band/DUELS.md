# Battle recordings

The public [viewer](https://leesh603.github.io/mesbg-assets/warband/duels/) loads a single short clip at a time. Use a unit ID as the URL fragment, for example `#witchking_fellbeast`. It is separate from the web game, which does not request these files.

## What the recordings cover

Each roster entry leads one seeded engagement against an opposing shield infantryman. Two off-camera reserves prevent the victory screen from interrupting the recovery. The harness chooses a three-cell route and a target, then advances the battle at 24 Hz. The game decides blocks, rolls, damage, counters, hit stop, knockback and recovery. The recording camera follows the size of the subject. Menus and music are off. It does not pick sprite poses. A separate run exercises stationary stone throws, since those cannot follow a move.

One engagement per fighter does not exercise every spell, weapon option, encounter geometry or loss animation. The viewer contains the normal engagements only. For individual pose and equipment comparisons, use the in-game gallery.

## Rebuild the viewer

Use Godot 4.6.2, an X display with OpenGL, Python 3, FFmpeg with libx264 and Node. Run from last-band. Use an isolated project copy to keep Movie Maker's 448 by 288 viewport and save files out of the regular build.

```sh
set -eu
node ../tools/work-session.cjs status
tmp=$(mktemp -d)
cp -a game review-duels.gd "$tmp/"
printf '[display]\nwindow/size/viewport_width=448\nwindow/size/viewport_height=288\n' > "$tmp/game/override.cfg"
export HOME="$tmp/home"
mkdir -p "$HOME"
(
  cd "$tmp/game"
  timeout 150 godot --headless --import
  for run in final throws; do
    set --
    if [ "$run" = throws ]; then set -- --throws; fi
    timeout 1700 godot --write-movie "$tmp/$run.avi" --fixed-fps 24 --disable-vsync \
      --script ../review-duels.gd -- "$tmp/$run.jsonl" "$@" > "$tmp/$run.log" 2>&1
  done
)
node check-duels.cjs "$tmp/final.jsonl" "$tmp/throws.jsonl"
python3 duel-clips.py "$tmp/final" "$tmp/web/duels"
```

To refresh individual fighters, run the recorder with their IDs after the trace path and use `duel-clips.py --replace` with the new run prefix and existing viewer directory. Use a matching AVI and JSONL. The trace records tick, phase, pose, screen x and y, facing, and phase time, followed by the opponent’s pose, x and y, then both HP values. The audit checks relative displacement on counters and the first grounded pose against the landing sound. Timings in the index are local to each clip. Serve the output under warband/duels/.

## Effects

Run `python3 battle-foley.py` with NumPy and SciPy to regenerate the 36 short effects in game/fx, then import in Godot. These are original synthesis, separate from the existing score, horns and spell effects. The material selection and active unit determine which take plays. Rotation does not use gameplay randomness.


## Crowded fights and speed checks

Run `godot --disable-vsync --audio-driver Dummy -s ../check-impact.gd` from the game directory with an X display. The test waits for actual rendered frames. It includes a forced lethal roll at each playback speed for infantry, cavalry, a troll, a flying mount and the Watcher. It also checks a sentry kill, mute, simultaneous falls, foreground cover and a ten-fighter barge. Set CROWD_CAPTURE to an absolute PNG path to save the crowded field. The tested timing is the frame where the game requests playback. Device output latency is separate.
