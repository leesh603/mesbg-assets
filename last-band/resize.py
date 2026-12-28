# Multiplies the drawn size of single fighters: python3 resize.py id=1.1 id=.95 ...
# Writes game/field/catalog.json and stature.cjs, which have to agree.
import json, re, sys
catalog = 'game/field/catalog.json'
text = open(catalog).read()
known = {row['id']: row['scale'] for row in json.loads(text)}
new = {}
for arg in sys.argv[1:]:
    name, by = arg.split('=')
    if name not in known:
        sys.exit('unknown or original fighter: ' + name)
    new[name] = round(known[name] * float(by), 2)
    at = re.search(r'"id": "%s".*?"scale": ([\d.]+)' % name, text, re.S)
    text = text[:at.start(1)] + str(new[name]) + text[at.end(1):]
    print(name, known[name], '->', new[name])
code = open('stature.cjs').read()
mark = '// Remeasure the full painted height where the weapon is carried upright.\n'
assert code.count(mark) == 1
code = code.replace(mark, 'Object.assign(scale,{%s})\n' % ','.join('%s:%s' % pair for pair in new.items()) + mark)
open(catalog, 'w').write(text)
open('stature.cjs', 'w').write(code)
