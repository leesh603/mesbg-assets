#!/bin/bash
cd /home/claude/lwb2/shots && python3 - "$@" <<'P'
import sys
from PIL import Image
a=[Image.open(f+'.png').convert('RGB') for f in sys.argv[2:]]; o=Image.new('RGB',(sum(i.width for i in a)+10*len(a),max(i.height for i in a))); x=0
for i in a: o.paste(i,(x,0)); x+=i.width+10
o.save(sys.argv[1]+'.png')
P
