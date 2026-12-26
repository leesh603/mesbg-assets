// Read the literal unit tables without running the browser game.
const fs = require('node:fs')
const src = fs.readFileSync(__dirname+'/../src/game.js','utf8')
const literal = text => JSON.parse(text.replaceAll(':.',':0.').replace(/([{,])(\w+):/g,'$1"$2":'))
const base = literal(src.split('Ae=')[1].split(',Me=')[0])
const profiles = literal(src.split(',zt=')[1].split(',Mt=')[0].replaceAll('...Ft,',''))
const defaults = literal(src.split(',Ft=')[1].split(',zt=')[0])
const roster = {}
function add(meta, profile) {
  const {fight:f,strength:s,defence:d,attacks:a,wounds:w,might:m,fate:t} = profile
  if (![f,s,d,a,w,m,t].every(Number.isInteger)) throw Error(meta.id)
  roster[meta.id] = {name:meta.name_ko,side:meta.side,faction:meta.faction,f,s,d,a,w,m,t}
}
for(const meta of base) if(profiles[meta.id]) add(meta,{...defaults,...profiles[meta.id]})
for(const {meta,profile} of JSON.parse(src.split('window.MESBG_EXTRA_UNITS=')[1].split(';')[0])) add(meta,profile)
fs.writeFileSync(__dirname+'/game/roster.json',JSON.stringify(roster,null,2)+'\n')
console.log(Object.keys(roster).length, Object.values(roster).filter(u=>u.side==='good').length)
