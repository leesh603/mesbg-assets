#!/bin/bash
cd /home/claude/lwb2/game && timeout 250 ../../godot/godot --headless --export-release Web ../web/index.html 2>&1 | grep -E "ERROR|Parse|at: " | head -20; ls -la ../web/index.pck
