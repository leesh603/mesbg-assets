#!/bin/bash
# shot.sh out.png items cols shrink height
cd /home/claude/lwb2/game && timeout 100 xvfb-run -a -s "-screen 0 2400x2100x24" ../../godot/godot --rendering-driver opengl3 --audio-driver Dummy --quit-after 400 res://shot.tscn -- "$@" 2>&1 | grep -vE "^$|Godot Engine|OpenGL|WARNING: Using|at: _init_gl" | head -${LINES_:-20}
